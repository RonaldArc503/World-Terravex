extends Node3D

const Town=preload("res://simulation/settlement.gd")
const HutArt=preload("res://render/hut_art.gd")
const PeopleArt=preload("res://render/people_art.gd")
const VillageArt=preload("res://render/village_art.gd")
var village:=VillageArt.new()
var plots:Array[MeshInstance3D]=[]
var growth:Array[int]=[]
var crops:Array[MultiMesh]=[]
var painted:=false
const MASTER=preload("res://render/timber.gdshader")
const CARD=preload("res://render/leaves.gdshader")
var town:Town
var settlements:Array[Town]=[]
var art:=PeopleArt.new()
var builder:=HutArt.new()
var meshes:Array[MeshInstance3D]=[]
var figures:Dictionary[int,MeshInstance3D]={}
var last_population:=Vector2i(-1,-1)
var basket:MeshInstance3D
var signatures:Array[Vector3i]=[]
var material:=ShaderMaterial.new()
var last_food:=-1
var paths:=Image.create(192,192,false,Image.FORMAT_RG8)
var path_tex:ImageTexture
var last_tick:=-1
var river:ShaderMaterial
var pool:Vector2

func _object(position3:Vector3) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.position=position3
	node.material_override=material
	add_child(node)
	return node

func build(model:Town,ground:ShaderMaterial,stream:ShaderMaterial,all:Array[Town],primary=null):
	town=model
	settlements=all
	river=stream
	if primary:
		paths=primary.paths
		path_tex=primary.path_tex
		material=primary.material
		figures=primary.figures
		art=primary.art
	else:
		material.shader=MASTER
		path_tex=ImageTexture.create_from_image(paths)
		ground.set_shader_parameter("footpaths",path_tex)
	if not town or town.people.is_empty(): return
	var tap:=town.site.water
	var extent:=town.eco.map.extent
	if not primary:
		paths.resize(extent*2,extent*2)
		path_tex.set_image(paths)
	pool=Vector2(town.eco.map.shoreline(tap.x,tap.y,.61),tap.y)
	basket=_object(town.point(town.site.store)+Vector3(.27,0,.18))
	path_tex.update(paths)
	sync(0.,Vector3.RIGHT)

func _population():
	for id in figures.keys():
		if not town.people[id].alive:
			figures[id].queue_free()
			figures.erase(id)
	for p in town.people:
		if not p.alive or figures.has(p.id): continue
		var person:=_object(p.current)
		person.mesh=QuadMesh.new()
		var mat:=ShaderMaterial.new()
		mat.shader=CARD
		mat.set_shader_parameter("sway",0.)
		mat.set_shader_parameter("atlas",art.portrait(p))
		person.material_override=mat
		person.extra_cull_margin=2.
		figures[p.id]=person

func sync(blend:float,right:Vector3,defense:=PackedInt32Array()):
	if not town or town.people.is_empty(): return
	if town.number==0:
		var population:=Vector2i(town.people.size(),0)
		for t in settlements: population.y+=t.living.size()
		if population!=last_population:
			_population()
			last_population=population
	for p in town.living:
		var figure:=figures[p.id]
		figure.visible=not p.sheltered
		figure.position=p.previous.lerp(p.current,blend)
		var mat:=figure.material_override as ShaderMaterial
		mat.set_shader_parameter("reverse",p.direction.dot(Vector2(right.x,right.z))<0.)
		if last_tick!=town.tick or figure.scale==Vector3.ONE:
			var height:=1.55+.05*(p.id%3)
			if p.age<3: height=.87
			elif p.age<18: height=.87+p.age*.036
			elif p.age>=60: height-=.11
			figure.scale=Vector3.ONE*height
			mat.set_shader_parameter("atlas",art.sprite(p,town.tick,p.task==Town.MEET and p.id in defense))
	if last_tick==town.tick: return
	last_tick=town.tick
	var drawing_water:=false
	for person in town.living:
		if person.task in [Town.DRINK,Town.FILL] and not person.walking(): drawing_water=true
	if drawing_water or town.number==0: river.set_shader_parameter("drinking_spot",pool if drawing_water else Vector2(-500,-500))
	for i in town.huts.size():
		var hut:=town.huts[i]
		if i==meshes.size():
			meshes.append(_object(hut.base))
			signatures.append(Vector3i(-1,-1,-1))
			_footprint(hut.origin,hut.kind)
		var signature:=Vector3i(floori(hut.progress()*16.),hut.delivered.x,hut.delivered.y)
		if i==town.granary: signature.y=ceili(town.grain/7.)
		if i==town.depot:
			signature.y=town.stock.x
			signature.z=town.stock.y
		if signature!=signatures[i]:
			if hut.kind==Town.SHELTER: meshes[i].mesh=builder.build(hut,town.eco.map,i)
			else: meshes[i].mesh=village.structure(hut,i,town)
			signatures[i]=signature
	for i in town.fields.size():
		var f:=town.fields[i]
		if i==plots.size():
			plots.append(_object(f.base))
			var node:=MultiMeshInstance3D.new()
			node.material_override=material
			node.multimesh=MultiMesh.new()
			node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			plots[i].add_child(node)
			crops.append(node.multimesh)
			growth.append(-1)
			_footprint(f.origin,Town.Plan.FIELD)
		var level:=floori(f.progress()*7.) if f.stage==Town.Field.GROWING else 0
		var next:=f.stage*10+level
		if next!=growth[i]:
			if growth[i]<0 or growth[i]/10!=f.stage: plots[i].mesh=village.plot(f)
			village.stalks(f,crops[i])
			growth[i]=next
		if f.stage==Town.Field.RIPE or level>0:
			var show_rows:=9
			if f.worker>=0:
				var worker:=town.people[f.worker]
				if worker.task==Town.REAP: show_rows=ceili(worker.remaining*9./38.)
			crops[i].visible_instance_count=show_rows*15
	if last_food!=town.pantry:
		last_food=town.pantry
		basket.mesh=builder.basket(last_food)
	if painted or not town.dirty_steps.is_empty():
		painted=false
		for c in town.dirty_steps:
			paths.set_pixel(c.x+town.eco.map.extent,c.y+town.eco.map.extent,Color(town.steps[c]/12.,0.,0.))
		town.dirty_steps.clear()
		path_tex.update(paths)

func _footprint(anchor:Vector2i,kind:int):
	var size:Vector2i=Town.Plan.SIZES[kind]
	var offset:=Vector2i.ONE*town.eco.map.extent
	for z in size.y:
		for x in size.x:
			var cell:=anchor+Vector2i(x,z)
			var p:=cell+offset
			paths.set_pixel(p.x,p.y,Color(1.,1.,0.) if kind!=Town.Plan.FIELD else Color(.3,1.,0.))
			town.dirty_steps.erase(cell)
	painted=true
