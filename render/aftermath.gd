extends Node3D

# A bounded pool of nearby textured figures and a single instanced layer
# for wood, stone, ash and pixels. Never keep a reference to a Person.
const CARD=preload("res://render/powers/remnant.gdshader")
const Powers=preload("res://simulation/cataclysms.gd")
const AMBER:=Color(1.,.41,.03,1.)
const LIGHT:=Color(.27,1.,1.,1.)
const WOOD:=Color(.27,.086,.035,0.)
const ROCK:=Color(.25,.19,.17,0.)
var tiles:=[]
var active:=[]
var blocks:MultiMesh
var count:=0
var quad:=QuadMesh.new()
var stats:={}
var peak:=0

func _ready():
	var box:=BoxMesh.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://render/powers/embers.gdshader")
	box.material=material
	blocks=MultiMesh.new()
	blocks.transform_format=MultiMesh.TRANSFORM_3D
	blocks.mesh=box
	blocks.use_colors=true
	blocks.instance_count=2304
	blocks.visible_instance_count=0
	var node:=MultiMeshInstance3D.new()
	node.multimesh=blocks
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	quad.size=Vector2.ONE
	for i in 32: _allocate()

func _allocate():
	var card:=MeshInstance3D.new()
	card.mesh=quad
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin=2.
	var mat:=ShaderMaterial.new()
	mat.shader=CARD
	card.material_override=mat
	add_child(card)
	card.hide()
	tiles.append(card)

func _piece(at:Vector3,shape:Vector3,col:Color,angle:=.0):
	if count>=blocks.instance_count: return
	blocks.set_instance_transform(count,Transform3D(Basis(Vector3(.6,.8,0),angle)*Basis.from_scale(shape),at))
	blocks.set_instance_color(count,col)
	count+=1

func _take(game,s:Array,limit:int,view:Transform3D,bounds:Vector2):
	var type:int=s[5]
	if active.size()>=limit and type!=2: return
	var pos:Vector3=s[0]
	var screen:=view*pos
	if absf(screen.x)>bounds.x or absf(screen.y)>bounds.y: return
	var cause:int=s[1]
	var id:int=s[2]
	var seed:=posmod(hash(Vector3i(roundi(pos.x*4),id,roundi(pos.z*7))),997)
	if cause==8 and (active.size()>limit/3 or seed%4!=0): return
	var h:float=s[4]
	var aspect:=.8
	var node:MeshInstance3D
	var wall:MeshInstance3D
	var span:=1.65+float(seed%19)*.024
	var dir:=pos-Vector3(s[3].x,pos.y,s[3].y)
	if dir.length_squared()<.04 or cause in [0,1,3,7,8]: dir=Vector3(cos(seed),0,sin(seed))
	dir=dir.normalized()
	if type==2:
		var slot:Vector3i=s[6]
		if slot.x<game.camps.size(): wall=game.camps[slot.x].falling_piece(slot)
		span=1.52
	elif cause==8:
		span=1.3
	else:
		if tiles.is_empty():
			if active.size()>=144: return
			_allocate()
		node=tiles.pop_back()
		var mat:=node.material_override as ShaderMaterial
		var texture:Texture2D
		if type==1:
			texture=game.forest.species[id].material.get_shader_parameter("atlas")
			aspect=.77
			span=2.7
		elif type==3:
			texture=game.forest.fauna[id].mesh.material.get_shader_parameter("atlas")
			aspect=1.33
		else:
			var p=game.sim.town.people[id]
			texture=game.camp.art.portrait(p)
			h=game.camp.height_of(p)
			if cause==7: span=1.38+float(seed%27)*.021
		if cause==4: span=.63+float(seed%13)*.027
		mat.set_shader_parameter("atlas",texture)
		mat.set_shader_parameter("cause",cause)
		mat.set_shader_parameter("foliage",type==1)
		mat.set_shader_parameter("offset",float(seed))
		node.show()
	stats[Vector2i(cause,type)]=stats.get(Vector2i(cause,type),0)+1
	active.append({"pos":pos,"cause":cause,"type":type,"id":id,"dir":dir,"height":h,"aspect":aspect,
		"span":span,"age":0.,"node":node,"wall":wall,"seed":seed,"center":s[3]})

func sync(game,dt:float):
	var eco=game.sim.eco
	var zoom:float=game.zoom
	var half:=Vector2(zoom*1.8+8.,zoom*1.8+8.)
	eco.witnesses=Rect2(Vector2(game.focus.x,game.focus.z)-half,half*2.)
	var limit:=160 if zoom<48. else (100 if zoom<85. else 42)
	if not eco.reactions.is_empty():
		var view:Transform3D=game.camera.global_transform.affine_inverse()
		var bounds:=Vector2(game.get_viewport().get_visible_rect().size.aspect(),1.)*(zoom*.5)+Vector2(5.,6.)
		for record in eco.reactions: _take(game,record,limit,view,bounds)
		eco.reactions.clear()
	if active.is_empty() and not count: return
	count=0
	peak=maxi(peak,active.size())
	var cam:Basis=game.camera.basis
	for j in range(active.size()-1,-1,-1):
		var a:Dictionary=active[j]
		a.age+=dt
		var u:float=a.age/a.span
		if u>=1.:
			if a.node:
				a.node.hide()
				tiles.append(a.node)
			if is_instance_valid(a.wall): _fall(a,1.)
			active.remove_at(j)
			continue
		if a.type==2: _collapse(a,u,zoom)
		elif a.cause==8:
			var y:=Vector3.UP*(1.93+.29*sin(u*PI))
			_piece(a.pos+y,Vector3(.077,.34,.077)*(1.-u),AMBER)
			_piece(a.pos+y-Vector3.UP*.29,Vector3.ONE*.09*(1.-u),AMBER)
		else: _figure(a,u,cam,zoom)
	blocks.visible_instance_count=count

func _fall(a:Dictionary,u:float):
	a.wall.set_instance_shader_parameter("crumbling",1.-smoothstep(.02,.49,u))
	if u<.49: return
	if a.cause in [Powers.TSAR,Powers.NUCLEAR]: a.wall.hide()
	a.wall=null

func _collapse(a:Dictionary,u:float,zoom:float):
	if is_instance_valid(a.wall): _fall(a,u)
	for k in (21 if zoom<60. else 9):
		if count>=blocks.instance_count: break
		var angle:float=a.seed+k*2.4
		var f:=float((k*23+a.seed)%31)/31.
		var dir:=Vector3(cos(angle),0,sin(angle))
		var v:=clampf(u*1.55-f*.2,0.,1.)
		var pos:Vector3=a.pos+(a.dir*1.52+dir*(.68+f*2.))*v
		pos.y+=.12+1.42*(1.-v)+4.*v*(1.-v)*(.57+2.*f)
		var timber:bool=a.id in [0,2,3,5,6] and k%3!=1
		var color:=WOOD if timber else ROCK
		if k%5==0: color=AMBER
		var size:=Vector3(.12,.18,.78) if timber else Vector3(.29,.24,.32)
		_piece(pos,size*(.73+f)*(1.-smoothstep(.74,1.,u)),color,angle+v*7.)

func _figure(a:Dictionary,u:float,cam:Basis,zoom:float):
	var card:MeshInstance3D=a.node
	var h:float=a.height
	var pos:Vector3=a.pos
	var direction:Vector3=a.dir
	var side:=1. if direction.dot(cam.x)>=0. else -1.
	var tilt:=.0
	var scale:=1.
	var fall:=smoothstep(.095,.39,u)
	var shift:=1.-pow(1.-minf(1.,u*2.5),3.)
	match a.cause:
		7:
			tilt=sin(u*PI)*.15
			for i in (19 if zoom<46. else 8):
				var s:=float((i*73+a.seed)%101)/101.
				var f:=clampf((u-s*.56)*2.2,0.,1.)
				var dust:=cam.x*((s-.5)*h*.68+f*sin(i*7.+a.seed)*2.2)
				dust+=cam.y*(h*(1.-s)+f*(1.+s*1.7))
				_piece(pos+dust,Vector3.ONE*.095*sin(PI*f),LIGHT if i%3 else AMBER)
		4:
			var origin:=Vector3(a.center.x,pos.y+3.,a.center.y)
			pos=pos.lerp(origin,u*u)+direction.cross(Vector3.UP)*sin(PI*u)*1.7
			scale=1.-u*u
			tilt=u*5.
		_:
			if a.type==1:
				tilt=side*(sin(u*52.)*.21*(1.-fall)+1.52*fall)
			else:
				tilt=side*(1.49*fall-.29*sin(u*21.)*(1.-fall))
				if a.cause in [5,6,2]:
					pos+=direction*shift*(.67+float(a.seed%17)*.093)*(1.48 if a.cause==5 else .87)
					pos.y+=4.*shift*(1.-shift)*(.48 if a.cause==2 else 1.35)
				if a.cause==3: tilt+=sin(u*120.)*.29*(1.-fall)
				if a.cause==1: _piece(pos+Vector3.UP*(h+u),Vector3.ONE*.098*(1.-u),AMBER)
			pos.y+=.14*fall
	var axis:=cam*Basis(Vector3.BACK,-tilt)
	card.transform=Transform3D(axis*Basis.from_scale(Vector3(h*a.aspect,h,1.)*maxf(.001,scale)),pos+axis.y*h*.5*scale+cam.z*.33)
	card.material_override.set_shader_parameter("phase",u)
