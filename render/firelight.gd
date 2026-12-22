extends Node3D

const Sim=preload("res://simulation/walkers.gd")
const Flame=preload("res://render/hearth.gdshader")
const Craft=preload("res://render/village_art.gd")
const POOL:=6
var lights:Array[OmniLight3D]=[]
var lamps:Dictionary[Vector2i,MeshInstance3D]={}
var stages:Dictionary[int,Vector3i]={}
var blaze:MultiMeshInstance3D
var torches:MultiMeshInstance3D
var burning:MultiMeshInstance3D
var rooftops:MultiMeshInstance3D
var torch_mesh:ArrayMesh
var revision:=-1
var damage_revision:=-1
var look:=Vector3.INF
var last_tick:=-1
var night:=false
var candidates:Array[Vector3]=[]

func _batch(size:Vector2,shader:Shader) -> MultiMeshInstance3D:
	var item:=MultiMeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=size
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	quad.material=mat
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=quad
	item.multimesh=mesh
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	return item

func _ready():
	blaze=_batch(Vector2(2.45,3.95),preload("res://render/forest_fire.gdshader"))
	rooftops=_batch(Vector2(2.45,3.95),preload("res://render/forest_fire.gdshader"))
	burning=_batch(Vector2(2.45,3.95),preload("res://render/forest_fire.gdshader"))
	torches=_batch(Vector2(.82,1.28),Flame)
	var art:=Craft.new()
	art.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	art._pole(Vector3.DOWN*.15,Vector3.UP*1.6,.063,art.WOOD[1])
	art._pole(Vector3.DOWN*.15,Vector3.UP*.24,.17,art.STONE[0],8)
	art._pole(Vector3.UP*1.44,Vector3.UP*1.66,.135,Color("38252a"),8)
	art._pole(Vector3.UP*1.46,Vector3.UP*1.5,.149,art.CORD,8)
	torch_mesh=art.st.commit()

func _lamp(t,c:Vector2i):
	if lamps.has(c) or not t.nav.walkable(c): return
	var post:=MeshInstance3D.new()
	post.mesh=torch_mesh
	post.position=t.point(c)+Vector3(.38,0.,.36)
	post.material_override=get_parent().material
	post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps[c]=post
	add_child(post)

func _streets(sim:Sim):
	for t in sim.routes.towns:
		var era:=t.tech.era()
		var state:=Vector3i(t.completed,t.mill.completed,era)
		if stages.get(t.number)==state or t.huts.is_empty(): continue
		stages[t.number]=state
		if era<1: continue
		_lamp(t,t.site.store)
		for i in t.huts.size():
			var h:=t.huts[i]
			if h.stage!=4 or h.kind==t.SHELTER: continue
			if era==3 or (era==2 and (h.kind!=t.HOUSE or i%2==0)): _lamp(t,h.door)
		for i in t.mill.completed: _lamp(t,t.mill.door(i))
	var mm:=torches.multimesh
	if mm.instance_count==lamps.size(): return
	mm.instance_count=lamps.size()
	var i:=0
	for lamp in lamps.values():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,lamp.position+Vector3.UP*2.19))
		i+=1

func _woodland(sim:Sim):
	var mm:=blaze.multimesh
	var spots:Array[Vector3]=[]
	var sizes:=PackedFloat32Array()
	for c in sim.wild.fires:
		var tree:Sim.Ecosystem.Plant=sim.eco.trees.get(c)
		if not tree: continue
		spots.append(tree.point)
		sizes.append(clampf(tree.height()*.38+.33,.4,1.79))
	mm.instance_count=spots.size()
	for i in spots.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,spots[i]))
		mm.set_instance_custom_data(i,Color(sizes[i],0.,0.))

# Reuse a single instanced mesh for the small flames on fleeing figures.
func victims(game,blend:float,fraction:float):
	var sim:Sim=game.sim
	var mm:=burning.multimesh
	var burns:=sim.wild.risk.burns
	burning.visible=not burns.is_empty() and game.zoom<45.
	if not burning.visible: return
	if mm.instance_count<burns.size(): mm.instance_count=burns.size()*2
	var shown:=0
	for id in burns:
		var pos:Vector3
		var scale:=.34
		if id<0:
			var i:=-1-id
			if sim.animals[i].action==Sim.ABSENT: continue
			pos=sim.interpolated(i,fraction)
			scale=clampf(Sim.SIZE[sim.animals[i].kind]*.27,.16,.37)
		else:
			var p:=sim.town.people[id]
			if not p.alive or p.sheltered: continue
			if game.camp.crowd.centers.has(id):
				pos=game.camp.crowd.centers[id]-Vector3.UP*game.camp.height_of(p)*.52
			elif p.service.joined>=0: pos=p.service.previous.lerp(p.service.position,blend)
			else: pos=p.previous.lerp(p.current,blend)
		if not game.camera.is_position_in_frustum(pos): continue
		mm.set_instance_transform(shown,Transform3D(Basis.IDENTITY,pos+Vector3.UP*.16))
		mm.set_instance_custom_data(shown,Color(scale,0.,0.))
		shown+=1
	mm.visible_instance_count=shown

func sync(game):
	var sim:Sim=game.sim
	var dark:float=1.-smoothstep(.035,.47,.5+.5*cos(game.hour))
	var focus:Vector3=game.focus
	var changed:bool=revision!=sim.wild.revision
	if changed:
		revision=sim.wild.revision
		_woodland(sim)
	var near:bool=game.zoom<=68.
	rooftops.visible=near
	torches.visible=near and dark>.04
	for lamp in lamps.values():
		if lamp.visible!=near: lamp.visible=near
	if not near:
		for light in lights: light.visible=false
		look=Vector3.INF
		return
	var damage:=0
	for t in sim.routes.towns: damage+=t.damage.revision
	if damage_revision!=damage or changed or last_tick!=sim.tick or night!=torches.visible or focus.distance_squared_to(look)>.36:
		damage_revision=damage
		_streets(sim)
		last_tick=sim.tick
		night=torches.visible
		look=focus
		candidates.clear()
		if night:
			for lamp in lamps.values():
				if lamp.position.distance_squared_to(focus)<900.: candidates.append(lamp.position+Vector3.UP*1.86)
			for t in sim.routes.towns:
				if t.culture.fire!=t.Site.NONE: candidates.append(t.point(t.culture.fire)+Vector3.UP*1.15)
		var plumes:Array[Vector3]=[]
		for t in sim.routes.towns:
			for k in t.damage.sites:
				if t.damage.sites[k].fire>0:
					var pt:=t.damage.point(t,k)+Vector3.UP*2.4
					if pt.distance_squared_to(focus)<900.: candidates.append(pt)
					if k.x==t.Damage.HOUSE:
						plumes.append(pt+Vector3(.52,.35,.25))
						plumes.append(pt+Vector3(-.51,.75,-.25))
		var mm:=rooftops.multimesh
		if mm.instance_count<plumes.size(): mm.instance_count=plumes.size()*2
		for j in plumes.size():
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,plumes[j]))
			mm.set_instance_custom_data(j,Color(1.16 if j%2 else 1.4,0.,0.))
		mm.visible_instance_count=plumes.size()
		for c in sim.wild.fires:
			if sim.eco.trees.has(c):
				var pt:Vector3=sim.eco.trees[c].point+Vector3.UP*1.84
				if pt.distance_squared_to(focus)<900.: candidates.append(pt)
		candidates.sort_custom(func(a:Vector3,b:Vector3): return a.distance_squared_to(focus)<b.distance_squared_to(focus))
		while lights.size()<mini(POOL,candidates.size()):
			var light:=OmniLight3D.new()
			light.light_color=Color("ff9c46")
			light.omni_range=5.75
			light.shadow_enabled=false
			add_child(light)
			lights.append(light)
	for i in lights.size():
		var light:=lights[i]
		light.visible=i<candidates.size()
		if not light.visible: continue
		light.position=candidates[i]
		light.light_energy=(1.25+dark*2.6)*(.98+.08*sin(game.visual_time*10.+light.position.x))
