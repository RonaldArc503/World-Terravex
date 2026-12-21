extends RefCounted

# Only the simulation chooses targets, resolves blows and launches missiles.
# Screen space is used solely to mirror the pose and draw the pixel accents.
const Town=preload("res://simulation/settlement.gd")
const Army=Town.Army
const Combat=preload("res://simulation/skirmish.gd")
const Sound=preload("res://render/battle_audio.gd")
const APPROACH:=Combat.APPROACH
const FLASH:=3.2
var sound:=Sound.new()
var arrows:Dictionary[int,PackedVector3Array]={}
var stones:Dictionary[int,Vector3]={}
var hits:Dictionary[int,float]={}
var sparks:Dictionary[int,float]={}
var dust:Dictionary[int,float]={}
var fighters:=PackedInt32Array()
var last:=-1

static func location(p,now:float,remaining:float) -> Vector3:
	var s=p.service
	var pos:Vector3=p.previous.lerp(p.current,fposmod(now,1.))
	if s.joined<0: return pos
	var progress:=smoothstep(0.,APPROACH,now-s.joined)
	return pos.lerp(s.previous.lerp(s.position,fposmod(now,1.)),progress*smoothstep(0.,Combat.RETREAT,remaining))

func _pose(camp,p:Town.Person,right:Vector3,now:float,remaining:float,audible:bool):
	var s:=p.service
	var figure:MeshInstance3D=camp.figures[p.id]
	var mat:=figure.material_override as ShaderMaterial
	var age:=now-s.strike
	var hit:=now-s.hit
	var contact:int=Combat.CONTACT[s.style]
	var front:=smoothstep(0.,APPROACH,now-s.joined)*smoothstep(0.,Combat.RETREAT,remaining)
	var attacking:bool=age>=0. and age<Combat.RECOVER[s.style] and s.alert!=Army.DOWN
	var action:=s.style if attacking else 8
	var frame:=0
	var lean:=0.
	if s.joined>=0:
		figure.position=figure.position.lerp(s.previous.lerp(s.position,fposmod(now,1.)),front)
		mat.set_shader_parameter("reverse",s.face.dot(right)<0.)
		mat.set_shader_parameter("front",front)
		if s.alert==Army.DOWN:
			var collapse:=smoothstep(0.,5.,hit)
			mat.set_shader_parameter("fall",collapse)
			figure.visible=hit<14.
		elif attacking:
			if s.style==Combat.BOW:
				frame=0 if age<1.7 else (1 if age<4. else (2 if age<contact else 3))
				lean=-.07 if frame==2 else .045
			else:
				frame=1 if age<contact-1. else (2 if age<contact+1.5 else 3)
				var swing:=smoothstep(contact-2.,contact,age)*(1.-smoothstep(contact+.5,contact+4.,age))
				lean=swing*.2-.065
				figure.position+=s.face*(swing*(.68 if action==Combat.THRUST else .47)-.08)
				if swing>.68: dust[p.id]=swing
		if s.position.distance_squared_to(s.previous)>.001:
			dust[p.id]=fposmod((now+p.id)*.21,1.)
			figure.position.y+=absf(sin(now*.68+p.id))*.06
		if hit<FLASH:
			if s.reaction in [Combat.BLOCK,Combat.PARRY]:
				action=6 if s.reaction==Combat.BLOCK else 5
				frame=0
				sparks[p.id]=hit
			elif s.reaction==Combat.DODGE:
				action=7
				dust[p.id]=hit/FLASH
			lean=-.15*(1.-hit/FLASH)
		mat.set_shader_parameter("lean",lean*(-1. if s.face.dot(right)<0. else 1.))
		mat.set_shader_parameter("atlas",camp.art.combat(p,frame,action))
	if hit<FLASH and s.reaction in [Combat.HURT,Combat.PIERCE]:
		hits[p.id]=hit
		var strength:=1.-smoothstep(.85,FLASH,hit)
		mat.set_shader_parameter("impact",strength)
		figure.position-=s.face*.14*strength
	if not audible: return
	if last<s.hit:
		if s.reaction==Combat.PARRY: sound.cue(Sound.CLANG,p.id)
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

func sync(camp,net,right:Vector3,blend:float,listen:bool):
	for id in fighters:
		if not camp.figures.has(id): continue
		var mat:ShaderMaterial=camp.figures[id].material_override
		for name in ["front","impact","lean","fall"]: mat.set_shader_parameter(name,0.)
	fighters.clear()
	hits.clear()
	sparks.clear()
	arrows.clear()
	stones.clear()
	dust.clear()
	if camp.far or net.campaign.battle_at<0:
		last=-1
		return
	var tick:int=camp.town.tick
	var now:=tick+blend
	var audible:=listen and last>=0 and last<tick
	if audible: sound.build(camp)
	var remaining:float=net.campaign.BATTLE-(now-net.campaign.battle_at)
	var ids:Array=net.party.duplicate()
	for id in net.campaign.defenders: ids.append(id)
	for p in net.towns[net.dest].living:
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
			stones[shot[0]]=tip
			continue
		var tangent:=tip-Combat.trajectory(shot[2],shot[3],u-.03)
		arrows[shot[0]]=PackedVector3Array([tip,tip-tangent.normalized()*.92])
	last=tick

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
	if fighters.is_empty(): return
	var scale:=clampf(15./g.camera.size,.62,1.65)
	for path in arrows.values(): _arrow(g,path)
	for pos in stones.values():
		var at:Vector2=g.camera.unproject_position(pos).round()
		g.draw_rect(Rect2(at-Vector2(2,2),Vector2(5,5)),Color("452f24"))
		g.draw_rect(Rect2(at-Vector2.ONE,Vector2(3,3)),Color("ced4c7"))
	for id in dust:
		var c:Vector2=g.camera.unproject_position(g.camp.figures[id].position)
		var phase:=dust[id]
		for k in 3:
			var offset:=Vector2(k-1.,-.36)*(phase*9.+3.)*scale
			g.draw_rect(Rect2((c+offset).round(),Vector2(3,2)*scale),Color(.95,.77,.48,.54*(1.-phase)))
	for id in fighters:
		if not hits.has(id) and not sparks.has(id): continue
		var c:Vector2=g.camera.unproject_position(g.camp.figures[id].position+Vector3.UP*.94)
		var block:=sparks.has(id)
		var u:float=(sparks[id] if block else hits[id])/FLASH
		for k in 5:
			var d:=Vector2.from_angle(k*TAU/5.+.24)*scale
			var a:=c+d*(5.+u*7.)
			var b:=a+d*(10. if block else 5.)*(1.-u)
			g.draw_line(a,b,Color(.56,.86,1.,1.-u) if block else Color(1.,.35,.09,1.-u),3.)
			g.draw_line(a,b,Color(1.,.98,.68,1.-u),1.5)
