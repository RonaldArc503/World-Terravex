extends Node3D

const Art=preload("res://render/boat_art.gd")
const Town=Art.Town
var hull:MeshInstance3D
var rig:MeshInstance3D
var wake:MeshInstance3D
var oars:MeshInstance3D
var net:MeshInstance3D
var goods:MeshInstance3D
var catch_baskets:MeshInstance3D
var step:=-1

func _part(mesh:Mesh,mat:Material) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	add_child(node)
	node.material_override=mat
	node.mesh=mesh
	return node

func build(t:Town,mat:Material):
	hull=_part(null,mat)
	rig=_part(Art.new().rig(t),mat)
	wake=_part(Art.new().wake(),mat)
	oars=_part(Art.new().oars(),mat)
	net=_part(Art.new().net(),mat)
	goods=_part(Art.new().cargo(true),mat)
	catch_baskets=_part(Art.new().cargo(false),mat)

func reflag(t:Town):
	rig.mesh=Art.new().rig(t)
	step=-1

func update(t:Town,blend:float,towns:Array[Town]):
	var h:=t.port
	var stage:=mini(3,h.built*4/h.LABOR)
	if step!=stage:
		hull.mesh=Art.new().hull(t,stage)
		step=stage
	var fraction:=h.fraction(blend)
	position=h.sample(t,fraction)
	var forward:=Vector3.BACK
	if h.underway():
		forward=h.sample(t,fraction+.045)-h.sample(t,fraction-.045)
		if h.phase==h.BACK: forward=-forward
	var clock:=(t.tick+blend)*.1
	rotation=Vector3(.017*sin(clock*2.4),atan2(forward.x,forward.z),.037*sin(clock*2.))
	position.y+=.022*sin(clock*3.1)
	var bridge:=false
	for local in towns:
		var span:=local.crossing.span
		if span!=Vector2i.ZERO and absf(position.z-local.crossing.row)<3.2 and position.x>=span.x-1 and position.x<=span.y+1:
			bridge=true
			break
	rig.visible=h.underway() and h.phase!=h.NET and not bridge
	wake.visible=h.phase in [h.OUT,h.BACK]
	oars.visible=wake.visible
	oars.position=Vector3(0,.53,-.41+.21*sin(clock*4.))
	oars.rotation.x=-.29+.44*cos(clock*4.)
	net.visible=h.phase==h.NET
	goods.visible=h.job==h.BARTER and h.underway()
	catch_baskets.visible=h.catch_size>0

func seat(t:Town,id:int) -> Vector3:
	var slot:=t.port.crew.find(id)
	if slot==0: return transform*Vector3(0,.39,-1.08)
	return transform*Vector3(.36 if slot%2 else -.36,.39,((slot-1)/2)*.72-.39)
