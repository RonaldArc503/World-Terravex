extends RefCounted

# All poses are functions of the saved campaign clock. They cannot spend
# ammunition, change casualties, or advance independently during a pause.
const Town=preload("res://simulation/settlement.gd")
const APPROACH:=22.
const BEAT:=18.
const FLIGHT:=3.5
const VOLLEY:=14.
const FLASH:=2.8
var arrows:Dictionary[int,PackedVector3Array]={}
var hits:Dictionary[int,float]={}
var fighters:=PackedInt32Array()

func _hit(id:int,age:float):
	if age>=0. and age<FLASH: hits[id]=minf(age,hits.get(id,FLASH))

func _line(camp,ids:PackedInt32Array,side:int,center:Vector3,axis:Vector3,time:float,spread:float,fort:Town) -> Array[int]:
	var troops:Array[int]=[]
	var bows:Array[int]=[]
	for id in ids:
		var p:Town.Person=camp.town.people[id]
		if p.walking() or (side>0 and p.task!=Town.MEET): continue
		if p.gear&4: bows.append(id)
		else: troops.append(id)
	var depth:=Vector3(-axis.z,0,axis.x)
	var count:=troops.size()
	troops.append_array(bows)
	for j in troops.size():
		var figure:MeshInstance3D=camp.figures[troops[j]]
		var lane:=j%3
		var row:=j/3
		var x:=1.04+row*1.54
		var z:=1.86*(lane-(mini(3,count)-1)*.5)
		if j>=count:
			x=3.94 if count>0 else 1.5
			z=1.92*(j-count-(bows.size()-1)*.5)
		elif lane+3<count:
			# The reserve passes on the outside while the front rank steps back.
			var swap:=clampf((time-52.)/10.,0.,1.)
			x=lerpf(x,1.04+(1-row)*1.54,smoothstep(0.,1.,swap))
			z+=(1.-2.*row)*sin(swap*PI)*.61
		if fort and j>=count:
			x=2.46
			z=1.7*(j-count-(bows.size()-1)*.5)
		var place:=center+axis*side*(x+.045*sin(time*.48+j))+depth*z
		if fort and side>0 and j>=count:
			var gate:=fort.works.gates[fort.works.alarm]
			if gate.level==2:
				var post:Vector2i=gate.cell+fort.works.side(gate)*(2 if j==count else -2)
				place=fort.point(post)+Vector3.UP*4.19
				if j>count+1: place=fort.point(gate.cell)+Vector3.UP*3.59
		figure.position=figure.position.lerp(place,spread)
		figure.material_override.set_shader_parameter("reverse",side>0)
		figure.material_override.set_shader_parameter("front",spread)
		fighters.append(troops[j])
	return troops

func _shoot(camp,id:int,foe:int,axis:Vector3,u:float):
	var source:Vector3=camp.figures[id].position+Vector3.UP*.92+axis*.56
	var target:Vector3=camp.figures[foe].position+Vector3.UP*.89
	var lift:=Vector3.UP*clampf(source.distance_to(target)*.145,.45,1.12)
	var tip:=source.lerp(target,u)+lift*(4.*u*(1.-u))
	var tangent:=target-source+lift*(4.-8.*u)
	arrows[id]=PackedVector3Array([tip,tip-tangent.normalized()*.92])

func _attack(camp,ids:Array[int],foes:Array[int],side:int,axis:Vector3,time:float):
	var bow:=0
	for i in ids.size():
		var id:=ids[i]
		var p:Town.Person=camp.town.people[id]
		var figure:MeshInstance3D=camp.figures[id]
		var frame:=0
		if p.gear&4:
			var start:=23.+bow*7.+(4. if side>0 else 0.)
			bow+=1
			var wave:=floori((time-start)/VOLLEY)
			var launch:=start+wave*VOLLEY
			var elapsed:=time-launch
			if wave>=0 and launch<=91.:
				var target:=foes[(i+wave+2)%foes.size()]
				if elapsed<FLIGHT: _shoot(camp,id,target,-axis*side,elapsed/FLIGHT)
				_hit(target,elapsed-FLIGHT)
				frame=3 if elapsed<4. else (1 if elapsed<9. else 2)
		else:
			var target:=foes[0]
			var distance:=INF
			for foe in foes:
				var range_to:float=figure.position.distance_to(camp.figures[foe].position)
				if range_to<distance:
					distance=range_to
					target=foe
			# Only the front rank is in reach. Stagger the thrusts on each flank.
			var contact:=28.+(i%3)*3.+(6. if side>0 else 0.)
			var age:=fposmod(time-contact+6.,BEAT)-6.
			if distance<2.94 and time-age>=28. and time-age<=94. and age<5.:
				frame=1 if age< -1.5 else (2 if age<1.4 else 3)
				var reach:=smoothstep(-3.,0.,age)*(1.-smoothstep(.2,4.6,age))
				var to_enemy:Vector3=camp.figures[target].position-figure.position
				figure.position+=to_enemy.normalized()*reach*clampf(distance-1.21,0.,1.24)
				_hit(target,age)
		figure.material_override.set_shader_parameter("atlas",camp.art.combat(p,frame))

func sync(camp,net,center:Vector3,axis:Vector3,blend:float):
	for id in fighters:
		if not camp.figures.has(id): continue
		camp.figures[id].material_override.set_shader_parameter("front",0.)
		if hits.has(id): camp.figures[id].material_override.set_shader_parameter("impact",0.)
	fighters.clear()
	hits.clear()
	arrows.clear()
	if camp.far or net.campaign.battle_at<0: return
	var defense:Town=net.towns[net.dest]
	if defense.works.alarm>=0:
		var face:Vector2i=defense.works.gates[defense.works.alarm].face
		axis=Vector3(-face.x,0,-face.y)
	var time:=float(camp.town.tick-net.campaign.battle_at)+blend
	var spread:=clampf(minf(time,net.campaign.BATTLE-time)/APPROACH,0.,1.)
	var fort:Town=defense if defense.works.alarm>=0 else null
	var left:=_line(camp,PackedInt32Array(net.party),-1,center,axis,time,spread,fort)
	var right:=_line(camp,net.campaign.defenders,1,center,axis,time,spread,fort)
	if spread<1. or left.is_empty() or right.is_empty(): return
	_attack(camp,left,right,-1,axis,time)
	_attack(camp,right,left,1,axis,time)
	for id in hits:
		var figure:MeshInstance3D=camp.figures[id]
		var strength:=1.-smoothstep(.65,FLASH,hits[id])
		figure.material_override.set_shader_parameter("impact",strength)
		figure.position+=axis*(-1. if id in left else 1.)*.17*strength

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
	if arrows.is_empty() and hits.is_empty(): return
	var scale:=clampf(15./g.camera.size,.62,1.65)
	for path in arrows.values(): _arrow(g,path)
	for id in hits:
		var c:Vector2=g.camera.unproject_position(g.camp.figures[id].position+Vector3.UP*.94)
		var u:=hits[id]/FLASH
		for k in 5:
			var d:=Vector2.from_angle(k*TAU/5.+.24)*scale
			var a:=c+d*(5.+u*7.)
			var b:=a+d*6.*(1.-u)
			g.draw_line(a,b,Color(1.,.35,.09,1.-u),3.)
			g.draw_line(a,b,Color(1.,.98,.68,1.-u),1.5)
