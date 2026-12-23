extends RefCounted

# Only the simulation chooses targets, resolves blows and launches missiles.
# Screen space is used solely to mirror the pose and draw the pixel accents.
const Town=preload("res://simulation/settlement.gd")
const Army=Town.Army
const Combat=preload("res://simulation/skirmish.gd")
const Rig=preload("res://render/rig.gd")
const Sound=preload("res://render/battle_audio.gd")
const APPROACH:=Combat.APPROACH
const FLASH:=3.2
var sound:=Sound.new()
var arrows:Dictionary[int,PackedVector3Array]={}
var stones:Dictionary[int,PackedVector3Array]={}
var hits:Dictionary[int,float]={}
var sparks:Dictionary[int,float]={}
var dust:Dictionary[int,float]={}
var fighters:=PackedInt32Array()
var last:=-1
var formation:=preload("res://render/formation.gd").new()
var individual:=PackedInt32Array()

func point(camp,id:int) -> Vector3:
	if formation.positions.has(id): return formation.positions[id]
	if not camp.figures.has(id): return camp.town.people[id].current
	return camp.figures[id].position

# New columns already walked to the engagement. Only the old staged battle
# and archers climbing to the parapet need a separate approach animation.
static func _weight(p:Town.Person,now:float,remaining:float) -> float:
	var s:=p.service
	if is_inf(remaining) and s.position.y<p.current.y+2.: return 1.
	return smoothstep(0.,APPROACH,now-s.joined)*smoothstep(0.,Combat.RETREAT,remaining)

static func location(p:Town.Person,now:float,remaining:float) -> Vector3:
	var s:=p.service
	var pos:Vector3=p.previous.lerp(p.current,fposmod(now,1.))
	if s.joined<0: return pos
	return pos.lerp(s.previous.lerp(s.position,fposmod(now,1.)),_weight(p,now,remaining))

func _pose(camp,p:Town.Person,right:Vector3,now:float,remaining:float,audible:bool):
	var s:=p.service
	var grouped:=formation.active and formation.grouped[p.id]!=0
	var mat:ShaderMaterial
	var figure:MeshInstance3D
	var pos:=Vector3.ZERO
	if not grouped:
		individual.append(p.id)
		figure=camp.figures[p.id]
		mat=figure.material_override
		pos=figure.position
	var flip:=s.face.dot(right)<0.
	var collapse:=0.
	var strength:=0.
	var sample:=0
	var age:=now-s.strike
	var hit:=now-s.hit
	var contact:int=Combat.CONTACT[s.style]
	var front:=1. if is_inf(remaining) and s.position.y<p.current.y+2. else _weight(p,now,remaining)
	var attacking:bool=age>=0. and age<Combat.RECOVER[s.style] and s.alert!=Army.DOWN
	var action:=s.style if attacking else 8
	var frame:=0
	var lean:=0.
	if s.joined>=0:
		var at:=s.previous.lerp(s.position,fposmod(now,1.))
		if grouped and front<1.: pos=p.previous.lerp(p.current,fposmod(now,1.))
		pos=at if front==1. else pos.lerp(at,front)
		if s.alert==Army.DOWN:
			if grouped and hit>=14.: return
			collapse=smoothstep(0.,5.,hit)
			if not grouped: figure.visible=hit<14.
		elif attacking:
			if s.style==Combat.BOW:
				frame=0 if age<1.7 else (1 if age<4. else (2 if age<contact else 3))
				lean=-.07 if frame==2 else .045
			else:
				frame=1 if age<contact-1. else (2 if age<contact+1.5 else 3)
				var swing:=smoothstep(contact-2.,contact,age)*(1.-smoothstep(contact+.5,contact+4.,age))
				lean=swing*.2-.065
				pos+=s.face*(swing*(.68 if action==Combat.THRUST else .47)-.08)
				if swing>.68: dust[p.id]=swing
		if s.position.distance_squared_to(s.previous)>.001:
			dust[p.id]=fposmod((now+p.id)*.21,1.)
			pos.y+=absf(sin(now*.68+p.id))*.06
		if hit<FLASH:
			if s.reaction==Combat.BLOCK or s.reaction==Combat.PARRY:
				action=6 if s.reaction==Combat.BLOCK else 5
				frame=0
				sparks[p.id]=hit
			elif s.reaction==Combat.DODGE:
				action=7
				dust[p.id]=hit/FLASH
			lean=-.15*(1.-hit/FLASH)
		if action>=5 and action<=7: sample=clampi(roundi(5.+hit),0,9)
		elif attacking:
			# Frame five is the physical contact/release, frame nine the return to guard.
			sample=clampi(floori(5.*age/contact) if age<contact else 5+floori(5.*(age-contact)/(Combat.RECOVER[s.style]-contact)),0,9)
			if action==Combat.CUT and (s.strike+p.id)%2==0: action=9
			if action<3 and s.strike>s.hit and s.strike-s.hit<7: action=10
		elif dust.has(p.id): sample=1+(int(now+p.id)%4)
		if hit<FLASH and action==8: action=7; sample=clampi(roundi(5.+hit),0,9)
		lean+=float(Rig.CLIPS[action][sample][0])*.026
		if flip: lean=-lean
		if not grouped:
			mat.set_shader_parameter("reverse",flip)
			mat.set_shader_parameter("front",front)
			mat.set_shader_parameter("fall",collapse)
			mat.set_shader_parameter("lean",lean)
			mat.set_shader_parameter("atlas",camp.art.combat(p,sample,action))
	if hit<FLASH and (s.reaction==Combat.HURT or s.reaction==Combat.PIERCE):
		hits[p.id]=hit
		strength=1.-smoothstep(.85,FLASH,hit)
		pos-=s.face*.14*strength
	if grouped:
		formation.draw(p,pos,flip,front,action,sample,lean,collapse,strength)
	else:
		mat.set_shader_parameter("impact",strength)
		figure.position=pos
	if not audible: return
	if last<s.hit:
		if s.reaction==Combat.PARRY:
			if not (p.gear&8): sound.cue(Sound.CLANG,p.id)
		elif s.reaction==Combat.BLOCK: sound.cue(Sound.WOOD,p.id)
		elif s.reaction!=Combat.DODGE:
			sound.cue(Sound.THUD,p.id)
			if p.gear&2: sound.cue(Sound.MAIL,p.id)
			if s.health<60: sound.cue(Sound.CRY,p.id)
	if attacking:
		if s.style==Combat.BOW:
			if last<s.strike+2 and age>=2.: sound.cue(Sound.DRAW,p.id)
			if last<s.strike+contact and age>=contact: sound.cue(Sound.LOOSE,p.id)
			if last<s.strike+contact+1 and age>=contact+1: sound.cue(Sound.WHIZZ,p.id)
		elif last<s.strike+contact-1 and age>=contact-1: sound.cue(Sound.SWISH,p.id)
	if dust.has(p.id) and (int(now)+p.id)%6==0: sound.cue(Sound.STEP,p.id)

func sync(camp,net,right:Vector3,blend:float,listen:bool,focus:=Vector3.ZERO,radius:=INF):
	for id in individual:
		if not camp.figures.has(id): continue
		var mat:ShaderMaterial=camp.figures[id].material_override
		for name in ["front","impact","lean","fall"]: mat.set_shader_parameter(name,0.)
	individual.clear()
	fighters.clear()
	hits.clear()
	sparks.clear()
	arrows.clear()
	stones.clear()
	dust.clear()
	if camp.far or (net.campaign.battle_at<0 and net.strategy.fronts.is_empty()):
		formation.finish()
		last=-1
		return
	var tick:int=camp.town.tick
	var now:=tick+blend
	var audible:=listen and last>=0 and last<tick
	if audible: sound.build(camp)
	if net.campaign.battle_at>=0:
		_front(camp,net,right,now,audible and focus.distance_to(Combat.arena(net.towns[net.dest]))<radius)
	for f in net.strategy.fronts:
		if f.battle_at<0: continue
		var center:=Combat.arena(net.towns[f.dest])
		var near:bool=audible and focus.distance_to(center)<radius
		if near and f.phase==net.strategy.SIEGE and tick/20!=last/20: sound.cue(Sound.BREACH,f.dest)
		_front(camp,net.strategy.Theatre.new(net,f),right,now,near)
	formation.finish()
	last=tick

func _front(camp,net,right:Vector3,now:float,audible:bool):
	var remaining:float=net.campaign.BATTLE-(now-net.campaign.battle_at)
	if net.campaign is Dictionary: remaining=INF
	var ids:Array=net.party.duplicate()
	for id in net.campaign.defenders: ids.append(id)
	if not net.campaign is Dictionary or is_same(net.network.strategy.siege(net.dest),net.campaign):
		for p:Town.Person in net.towns[net.dest].living:
			if not p.service.unit and (p.service.joined>=0 or now-p.service.hit<FLASH): ids.append(p.id)
	for id in ids:
		var p:Town.Person=camp.town.people[id]
		if p.service.joined<0 and now-p.service.hit>=FLASH: continue
		fighters.append(id)
		_pose(camp,p,right,now,remaining,audible)
	for shot in net.campaign.shots:
		var u:=clampf((now-shot[4])/shot[5],0.,shot[6])
		var tip:=Combat.trajectory(shot[2],shot[3],u)
		if shot[7]==Combat.STONE:
			var trail:=Combat.trajectory(shot[2],shot[3],maxf(0.,u-.20))
			stones[shot[0]]=PackedVector3Array([tip,trail])
			continue
		var tangent:=tip-Combat.trajectory(shot[2],shot[3],u-.03)
		arrows[shot[0]]=PackedVector3Array([tip,tip-tangent.normalized()*.92])

# A plain wooden shaft with a short metal point. Keep it legible when zooming out.
func _arrow(g,path:PackedVector3Array):
	var tip:Vector2=g.camera.unproject_position(path[0])
	var tail:Vector2=g.camera.unproject_position(path[1])
	var d:=(tip-tail).normalized()
	var length:=clampf(tip.distance_to(tail),13.,48.)
	tail=tip-d*length
	var width:=clampf(length*.055,1.,2.)
	var base:=tip-d*width*3.
	var side:=d.orthogonal()*width*1.4
	g.draw_line(tail,base,Color("382116"),width+2.)
	g.draw_line(tail,base,Color("ffcb79"),width)
	g.draw_colored_polygon(PackedVector2Array([tip,base+side,base-side]),Color("30242a"))
	g.draw_colored_polygon(PackedVector2Array([tip-d,base+side*.6,base-side*.6]),Color("f1f4ed"))

func draw(g):
	_ruins(g)
	if fighters.is_empty(): return
	var scale:=clampf(15./g.camera.size,.62,1.65)
	for path in arrows.values(): _arrow(g,path)
	for path in stones.values():
		var at:Vector2=g.camera.unproject_position(path[0]).round()
		var tail:Vector2=g.camera.unproject_position(path[1]).round()
		var span:=(tail-at).limit_length(16.*scale)
		if span.length_squared()>9.:
			g.draw_line(at+span,at,Color("fff1bd88"),2.)
			g.draw_line(at+span*.55,at,Color("fff6d3db"),3.)
		var radius:=clampf(roundf(2.*scale),2.,3.)
		g.draw_circle(at,radius+1.,Color("35292d"))
		g.draw_circle(at,radius,Color("8c9293"))
		g.draw_rect(Rect2(at-Vector2(radius,radius-1.),Vector2(3,2)),Color("fff7da"))
	if not dust.is_empty():
		var points:=PackedVector2Array()
		var inks:=PackedColorArray()
		points.resize(dust.size()*6)
		inks.resize(dust.size()*3)
		var idx:=0
		var camera:Camera3D=g.camera
		var span:=Vector2(3.*scale,0.)
		for id in dust:
			var c:=camera.unproject_position(point(g.camp,id))
			var phase:=dust[id]
			var color:=Color(.95,.77,.48,.54*(1.-phase))
			for k in 3:
				var offset:=Vector2(k-1.,-.36)*(phase*9.+3.)*scale
				var start:=(c+offset).round()+Vector2(0,scale)
				points[2*idx]=start
				points[2*idx+1]=start+span
				inks[idx]=color
				idx+=1
		g.draw_multiline_colors(points,inks,2.*scale)
	for id in fighters:
		if not hits.has(id) and not sparks.has(id): continue
		var c:Vector2=g.camera.unproject_position(point(g.camp,id)+Vector3.UP*.94)
		var block:=sparks.has(id)
		var u:float=(sparks[id] if block else hits[id])/FLASH
		for k in 5:
			var d:=Vector2.from_angle(k*TAU/5.+.24)*scale
			var a:=c+d*(5.+u*7.)
			var b:=a+d*(10. if block else 5.)*(1.-u)
			g.draw_line(a,b,Color(.56,.86,1.,1.-u) if block else Color(1.,.35,.09,1.-u),3.)
			g.draw_line(a,b,Color(1.,.98,.68,1.-u),1.5)


var fire_tick:=-1
var particles:=0

func _ruins(g):
	particles=0
	if g.camp.far or not g.sim.town: return
	var tick:int=g.sim.town.tick
	for t in g.sim.routes.towns:
		for k:Vector2i in t.damage.sites:
			var d:Dictionary=t.damage.sites[k]
			if d.get("leveled",false) and not d.repair: continue
			var pos:Vector3=t.damage.point(t,k)
			if not g.camera.is_position_in_frustum(pos): continue
			var base:Vector2=g.camera.unproject_position(pos).round()
			var scale:=clampf(24./g.camera.size,.65,2.)
			var seed_id:=k.x*13+k.y
			for i in 8:
				var rubble:=Vector2((i*17+seed_id)%31-15,(i*7)%11-4)
				if d.hp<55 and not d.get("leveled",false): g.draw_rect(Rect2((base+rubble*scale).round(),Vector2(4,3)*scale),Color("56433b") if i%2 else Color("8e7556"))
			if d.fire>0:
				if fire_tick!=tick and tick%8==0 and g.speed>0 and not g.get_parent().paused: sound.cue(Sound.FIRE,seed_id)
				if k.x==t.Damage.HOUSE: continue # Roof flames use the forest shader.
				for i in 19:
					var u:=fposmod(i*.618+tick*.047,1.)
					var puff:=u>.51
					var w:=scale*(3.+u*7. if puff else 7.-u*6.)
					var delta:=Vector2((i*17+seed_id)%27-14+u*u*17.,-u*56.)
					var c:=Color(.22,.17,.14,(1.-u)*.92) if puff else (Color("f56326") if i%3 else Color("ffda66"))
					g.draw_rect(Rect2((base+delta*scale).round(),Vector2(w,w if puff else w*1.75).round()),c)
					particles+=1
			elif d.repair or g.camera.size<22.:
				var text:String=t.damage.state(d)+" "+str(d.hp)+"%"
				var x:Vector2=base-Vector2(52,26)
				g.draw_rect(Rect2(x,Vector2(108,15)),g.BASE)
				g._text(x+Vector2(4,11),text,g.LEAF if d.repair else Color("ffab79"),10)
	fire_tick=tick
