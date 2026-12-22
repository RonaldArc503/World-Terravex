extends Node3D

const Town=preload("res://simulation/settlement.gd")
const HutArt=preload("res://render/hut_art.gd")
const PeopleArt=preload("res://render/people_art.gd")
const VillageArt=preload("res://render/village_art.gd")
const CivicArt=preload("res://render/civic_art.gd")
const Bridge=preload("res://render/bridge.gd")
const Flame=preload("res://render/hearth.gdshader")
var village:=VillageArt.new()
var civic:=CivicArt.new()
var works:=preload("res://render/watch_art.gd").new()
var mill_art:=preload("res://render/mill_art.gd").new()
var workshops:Array[MeshInstance3D]=[]
var sails:MeshInstance3D
var mill_state:=-1
var wells:Array[MeshInstance3D]=[]
var towers:Array[MeshInstance3D]=[]
var yard:MeshInstance3D
var mason:=preload("res://render/rampart_art.gd").new()
var walls:Array[MeshInstance3D]=[]
var grilles:Array[MeshInstance3D]=[]
var stages:Array[int]=[]
var road_count:=0
var paving_state:=Vector3i(-1,-1,-1)
var card_mesh:=QuadMesh.new()
var indexed:=0
var crowd:=preload("res://render/civilian_batch.gd").new()
var damage_revision:=-1
var livery:=Color.TRANSPARENT
var battle:=preload("res://render/battle.gd").new()
var bridge:MeshInstance3D
var dock:MeshInstance3D
const Boat=preload("res://render/river_boat.gd")
var vessel:Boat
var hearth:MeshInstance3D
var statue:MeshInstance3D
var far:=false
# Retain one set of detailed meshes while the player surveys the kingdom.
# Only buildings that changed during the survey need to be built again.
var detail_meshes:Dictionary[MeshInstance3D,Mesh]={}
var detail_huts:Array[Vector3i]=[]
var silhouettes:Dictionary[Vector3i,ArrayMesh]={}
var detail_gates:Array[int]=[]
var detail_mill:=-1
var plots:Array[MeshInstance3D]=[]
var growth:Array[int]=[]
var prepared_plots:Dictionary[int,ArrayMesh]={}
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
var spring:MeshInstance3D
var basket:MeshInstance3D
var signatures:Array[Vector3i]=[]
var material:=ShaderMaterial.new()
var last_food:=-1
var paths:=Image.create(192,192,false,Image.FORMAT_RGBA8)
var path_tex:ImageTexture
var last_tick:=-1
var river:ShaderMaterial
var pool:Vector2

func _object(position3:Vector3) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.position=position3
	node.set_instance_shader_parameter("banner",town.culture.livery)
	node.material_override=material
	add_child(node)
	return node

func build(model:Town,ground:ShaderMaterial,stream:ShaderMaterial,all:Array[Town],primary=null):
	town=model
	settlements=all
	river=stream
	if primary:
		far=primary.far
		paths=primary.paths
		path_tex=primary.path_tex
		material=primary.material
		figures=primary.figures
		crowd=primary.crowd
		art=primary.art
		battle=primary.battle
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
	if town.inland():
		spring=_object(town.point(tap))
		spring.mesh=works.spring()
		spring.visible=not far
		_clear_brush(tap)
		pool=Vector2(-500,-500)
	else: pool=Vector2(town.eco.map.shoreline(tap.x,tap.y,.61),tap.y)
	basket=_object(town.point(town.site.store)+Vector3(.27,0,.18))
	basket.visible=not far
	paths_dirty=true
	if town.number==0 and DisplayServer.get_name()!="headless": battle.sound.build(self)
	sync(0.,Vector3.RIGHT)
	# The initial layout has no campaign roster. Apply equipment on the
	# first full sync even when the player loads a paused battle.
	last_tick=-1

func _population():
	for id in figures.keys():
		if not town.people[id].alive:
			figures[id].queue_free()
			figures.erase(id)
	# IDs are append-only. Newly arrived residents share the same quad.
	for i in range(indexed,town.people.size()):
		var p:=town.people[i]
		if p.alive and not crowd.enabled: _figure(p)
	indexed=town.people.size()

func _figure(p:Town.Person) -> MeshInstance3D:
	var person:=_object(p.current)
	person.mesh=card_mesh
	var mat:=ShaderMaterial.new()
	mat.shader=CARD
	mat.set_shader_parameter("sway",0.)
	mat.set_shader_parameter("atlas",art.portrait(p))
	person.material_override=mat
	person.extra_cull_margin=2.
	figures[p.id]=person
	person.visible=not far
	return person

static func height_of(p:Town.Person) -> float:
	var height:=1.55+.05*(p.id%3)
	if p.age<3: height=.87
	elif p.age<18: height=.87+p.age*.036
	elif p.age>=60: height-=.11
	if p.task==Town.SAIL: height*=.72
	return height

func set_far(value:bool):
	if value==far: return
	far=value
	last_tick=-1
	if town==null: return
	if far:
		detail_huts=signatures.duplicate()
		detail_gates=stages.duplicate()
		detail_mill=mill_state
		for obj in meshes+walls+grilles+workshops: detail_meshes[obj]=obj.mesh
		if sails: detail_meshes[sails]=sails.mesh
	elif not detail_meshes.is_empty():
		for obj in detail_meshes: obj.mesh=detail_meshes[obj]
		for i in detail_huts.size(): signatures[i]=detail_huts[i]
		for i in detail_gates.size(): stages[i]=detail_gates[i]
		mill_state=detail_mill
		detail_meshes.clear()
	if town.number==0 and far:
		for figure in figures.values(): figure.visible=false
	for plot in plots: plot.get_child(0).visible=not far
	if basket: basket.visible=not far
	if spring: spring.visible=not far
	if hearth: hearth.visible=not far
	if vessel: vessel.visible=not far
	if yard: yard.visible=not far
	for well in wells: well.visible=not far

func _signature(i:int) -> Vector3i:
	var hut:=town.huts[i]
	var state:=Vector3i(floori(hut.progress()*16.)+town.culture.style*20+128*town.tech.era(),hut.delivered.x,hut.delivered.y)
	if i==town.granary: state.y=mini(6,ceili(town.grain/7.))
	elif i==town.depot:
		state.y=mini(16,ceili(town.stock.x*.5))
		state.z=mini(12,town.stock.y)
	return state

func _house(i:int) -> ArrayMesh:
	var hut:=town.huts[i]
	if hut.kind==Town.SHELTER: return builder.build(hut,town.eco.map,i,town.culture,town.tech.era())
	return village.structure(hut,i,town)

# Update the retained meshes before crossing the zoom threshold. On a camera
# jump the normal signature check still rebuilds any outstanding changes.
func prepare_detail(deadline:int):
	if not far or detail_meshes.is_empty(): return
	for i in detail_huts.size():
		var state:=_signature(i)
		if state==detail_huts[i]: continue
		detail_meshes[meshes[i]]=_house(i)
		detail_huts[i]=state
		if Time.get_ticks_usec()>=deadline: return
	for i in plots.size():
		_prepare_crop(i,town.fields[i])
		if Time.get_ticks_usec()>=deadline: return

func _prepare_crop(i:int,f:Town.Field) -> int:
	var level:=floori(f.progress()*7.) if f.stage==Town.Field.GROWING else 0
	var next:=f.stage*10+level
	if next!=growth[i]:
		# Stalks are hidden in the panorama. Keep its soil unchanged too.
		if growth[i]<0 or growth[i]/10!=f.stage: prepared_plots[i]=village.plot(f)
		village.stalks(f,crops[i])
		growth[i]=next
	return level

func _workshops():
	var m:=town.mill
	var state:=m.sites.size()+8*m.completed+64*int(far)
	if state==mill_state: return
	mill_state=state
	for i in m.sites.size():
		if i==workshops.size():
			workshops.append(_object(m.base(town,i)))
			_footprint(m.sites[i],Town.Plan.MILL+i)
		workshops[i].mesh=mill_art.structure_mesh(i,i<m.completed,not far)
	if m.completed>0:
		if not sails: sails=_object(workshops[0].position+mill_art.HUB)
		sails.mesh=mill_art.sails(not far)

# Give older, densely built streets more daylight without relocating a home,
# invalidating a path, or changing the household's stored coordinates.
func _compact(hut:Town.Hut) -> bool:
	var lot:=Rect2i(hut.origin,Town.Plan.SIZES[hut.kind]).grow(2)
	for other in town.huts:
		if other!=hut and lot.intersects(Rect2i(other.origin,Town.Plan.SIZES[other.kind])): return true
	for c in town.wards.wells+town.wards.towers+[town.culture.fire,town.culture.statue]:
		if lot.has_point(c): return true
	return town.wards.yard!=Town.Site.NONE and lot.intersects(Rect2i(town.wards.yard-Vector2i(2,1),Vector2i(5,3)))

func _tight_corner(c:Vector2i) -> bool:
	for h in town.huts:
		if Rect2i(h.origin,Town.Plan.SIZES[h.kind]).grow(2).has_point(c): return true
	return false

func _landmarks():
	var d:=town.wards
	while wells.size()<d.wells.size():
		var c:=d.wells[wells.size()]
		var well:=_object(town.point(c))
		well.mesh=works.well()
		if _tight_corner(c): well.scale=Vector3.ONE*.78
		well.visible=not far
		wells.append(well)
		_clear_brush(c)
	while towers.size()<d.towers.size():
		var c:=d.towers[towers.size()]
		var tower:=_object(town.point(c))
		tower.mesh=works.tower(town)
		if _tight_corner(c): tower.scale=Vector3(.76,.88,.76)
		towers.append(tower)
		_clear_brush(c)
	if not yard and d.yard!=Town.Site.NONE:
		yard=_object(town.point(d.yard))
		yard.mesh=works.yard(town)
		yard.visible=not far
		for x in range(-2,3):
			for z in range(-1,2): _clear_brush(d.yard+Vector2i(x,z))
	var culture:=town.culture
	if not bridge and town.crossing.span!=Vector2i.ZERO:
		bridge=_object(Vector3.ZERO)
		bridge.mesh=Bridge.new().build(town)
		for x in range(town.crossing.span.x,town.crossing.span.y+1):
			_clear_brush(Vector2i(x,town.crossing.row))
	if not dock and culture.dock!=Town.Site.NONE:
		dock=_object(town.point(culture.dock))
		dock.mesh=civic.pier(town)
		var c:=culture.dock
		var land:=town.eco.map.shoreline(c.x,c.y)
		for i in ceili(absf(land-c.x))+1:
			_clear_brush(c+Vector2i(i*signi(roundi(land)-c.x),0))
	if not statue and culture.statue!=Town.Site.NONE:
		statue=_object(town.point(culture.statue))
		statue.mesh=civic.idol(town)
		_clear_brush(culture.statue)
	if not hearth and culture.fire!=Town.Site.NONE:
		hearth=_object(town.point(culture.fire))
		hearth.mesh=civic.hearth()
		_clear_brush(culture.fire)
		var embers:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2(1.25,1.62)
		embers.mesh=quad
		embers.position=Vector3.UP*.95
		embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var blaze:=ShaderMaterial.new()
		blaze.shader=Flame
		embers.material_override=blaze
		hearth.add_child(embers)
		var glow:=OmniLight3D.new()
		glow.light_color=Color("ff9137")
		glow.light_energy=2.
		glow.omni_range=3.9
		glow.position=Vector3.UP*.76
		hearth.add_child(glow)
		hearth.visible=not far

func _clear_brush(c:Vector2i):
	var at:=c+Vector2i.ONE*town.eco.map.extent
	paths.set_pixelv(at,Color(paths.get_pixelv(at).r,1.,paths.get_pixelv(at).b))
	painted=true

# Stone follows real walkable entrances. The path texture is shared by
# every village. The blue channel already contains the intercity roads.
func _paving():
	var era:=town.tech.era()
	if era<2: return
	var state:=Vector3i(era,town.completed,town.mill.completed)
	if state==paving_state: return
	paving_state=state
	var doors:Array[Vector2i]=[]
	for h in town.huts:
		if h.stage==4 and (era==3 or h.kind not in [Town.SHELTER,Town.HOUSE]): doors.append(h.door)
	for i in town.mill.completed: doors.append(town.mill.door(i))
	for door in doors:
		for step in town.nav.expedition(town.site.store,door):
			var c:=Vector2i(step)
			if c.distance_squared_to(town.site.store)>1600: continue
			var at:=c+Vector2i.ONE*town.eco.map.extent
			var pixel:=paths.get_pixelv(at)
			pixel.b=maxf(pixel.b,.78 if era==2 else 1.)
			paths.set_pixelv(at,pixel)
	painted=true

func _defenses():
	var w:=town.works
	for i in w.gates.size():
		var gate:=w.gates[i]
		if i==walls.size():
			var obj:=_object(town.point(gate.cell))
			obj.rotation.y=atan2(gate.face.x,gate.face.y)
			walls.append(obj)
			var shutter:=_object(obj.position)
			shutter.rotation.y=obj.rotation.y
			grilles.append(shutter)
			stages.append(-1)
		var portal:=w.portal(i)
		var state:=int(gate.level)+int(far)*4+int(gate.damaged)*8+int(portal)*16+w.length(gate)*32
		if stages[i]==state: continue
		if stages[i]/32!=state/32:
			for c in w.wall(gate): _clear_brush(c)
		stages[i]=state
		walls[i].mesh=mason.build_wall(town,gate,far,portal)
		grilles[i].mesh=mason.grille(far)
		grilles[i].visible=false
	if town.number!=0 or road_count==town.nav.paved.size(): return
	road_count=town.nav.paved.size()
	for c in town.nav.paved:
		var pos:=c+Vector2i.ONE*town.eco.map.extent
		var color:=paths.get_pixelv(pos)
		color.g=1.
		color.b=1.
		paths.set_pixelv(pos,color)
	painted=true

func gates(_net,blend:float):
	for i in grilles.size():
		var lowered:bool=town.works.alarm==i and not town.works.gates[i].damaged and town.nav.barred.has(town.works.gates[i].cell)
		grilles[i].visible=lowered
		if lowered:
			var start:=town.works.closed_at
			var lift:=1.-smoothstep(0.,12.,float(town.tick-start)+blend)
			grilles[i].position.y=walls[i].position.y+2.28*lift

var paths_dirty:=false
var screen_camera:Camera3D

func sync(blend:float,right:Vector3,defense:=PackedInt32Array()):
	if not town or town.people.is_empty(): return
	if town.number==0:
		var population:=Vector2i(town.people.size(),0)
		for t in settlements: population.y+=t.living.size()
		if population!=last_population:
			if population.y>=384: crowd.enabled=true
			_population()
			last_population=population
		if crowd.enabled: crowd.begin(town.tick)
	if not far:
		if town.port.built>0:
			if not vessel:
				vessel=Boat.new()
				add_child(vessel)
				vessel.build(town,material)
			vessel.update(town,blend,settlements)
		var era:=town.tech.era()
		var standing:={}
		# Orthographic bounds include sprite height, standing offsets and cast shadows.
		var sides:=Vector2.ZERO
		var view:=Transform3D.IDENTITY
		if screen_camera:
			view=screen_camera.global_transform.affine_inverse()
			sides=Vector2(get_viewport().get_visible_rect().size.aspect(),1.)*(screen_camera.size*.5)+Vector2(6.,6.)
		for p in town.living:
			var figure:MeshInstance3D=figures.get(p.id)
			if not figure and (p.service.unit or p.service.alert or p.service.joined>=0 or town.tick-p.service.hit<6 or p.task in [Town.SAIL,Town.MEET,Town.MARCH,Town.WITHDRAW,Town.TRAIN]):
				figure=_figure(p)
			if battle.formation.active and battle.formation.supports(p):
				if figure and figure.visible: figure.visible=false
				continue
			var reenter:=figure and not figure.visible and not p.sheltered
			var position3:=p.previous.lerp(p.current,blend)
			if screen_camera and p.service.joined<0 and p.task!=Town.SAIL:
				var pt:Vector3=view*position3
				if absf(pt.x)>sides.x or absf(pt.y)>sides.y:
					if figure and figure.visible: figure.visible=false
					continue

			if not p.sheltered and p.task!=Town.SAIL and not p.walking() and p.service.joined<0 and p.task not in [Town.MARCH,Town.WITHDRAW]:
				if p.task==Town.BAKE: position3+=Vector3(-.57,0.,.63)
				elif p.task==Town.GRIND: position3+=Vector3(0.,0.,.22)
				var seat:int=standing.get(p.cell,0)
				standing[p.cell]=seat+1
				if seat>0:
					var angle:=seat*2.39996
					var radius:=minf(1.28,.45+.16*sqrt(seat))
					position3+=Vector3(cos(angle),0,sin(angle))*radius
			var flip:=p.direction.dot(Vector2(right.x,right.z))<0.
			if not figure:
				if not p.sheltered: crowd.draw(self,p,position3,flip,era,height_of(p))
				continue
			figure.visible=not p.sheltered
			figure.position=vessel.seat(town,p.id) if p.task==Town.SAIL and vessel else position3
			var mat:=figure.material_override as ShaderMaterial
			if p.service.joined<0 and (reenter or town.tick-p.service.hit<=5):
				mat.set_shader_parameter("impact",clampf(1.-(town.tick-p.service.hit)*.2,0.,1.))
			if mat.get_shader_parameter("reverse")!=flip: mat.set_shader_parameter("reverse",flip)
			if last_tick!=town.tick or figure.scale==Vector3.ONE or (screen_camera and reenter):
				figure.scale=Vector3.ONE*height_of(p)
				var tool:=town.trades.specialty(town,p.task)
				var tier:=era if tool>=0 and town.trades.knows(p,tool) else 0
				var resting:=p.current.distance_squared_to(p.previous)<.000025 and p.service.joined<0 and not p.sheltered
				mat.set_shader_parameter("breath",fposmod(p.id*2.4,TAU) if resting else -1.)
				var sprite:=art.sprite(p,town.tick,p.task==Town.MEET and p.id in defense,tier,era)
				if mat.get_shader_parameter("atlas")!=sprite: mat.set_shader_parameter("atlas",sprite)
	_workshops()
	if sails and not far and town.damage.available(Town.Damage.MILL): sails.rotation.z=fposmod((town.tick+blend)*.063,TAU)
	if last_tick==town.tick and livery==town.culture.livery: return
	last_tick=town.tick
	if livery!=town.culture.livery:
		livery=town.culture.livery
		for obj in meshes+walls+towers+workshops+[yard,dock,statue]:
			if obj: obj.set_instance_shader_parameter("banner",livery)
		if vessel: vessel.reflag(town)
	_landmarks()
	_defenses()
	_paving()
	var drawing_water:=false
	for person in town.living:
		if (person.task==Town.DRINK or person.task==Town.FILL) and person.cell==town.site.water and not person.walking(): drawing_water=true
	if drawing_water or town.number==0: river.set_shader_parameter("drinking_spot",pool if drawing_water else Vector2(-500,-500))
	for i in town.huts.size():
		var hut:=town.huts[i]
		if i==meshes.size():
			meshes.append(_object(hut.base))
			if _compact(hut): meshes[i].scale=Vector3(.84,.91,.84)
			signatures.append(Vector3i(-1,-1,-1))
			_footprint(hut.origin,hut.kind)
		var signature:=Vector3i(80+town.culture.style,hut.stage,hut.kind) if far else _signature(i)
		if signature!=signatures[i]:
			if far:
				if not silhouettes.has(signature): silhouettes[signature]=village.silhouette(hut,town)
				meshes[i].mesh=silhouettes[signature]
			else: meshes[i].mesh=_house(i)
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
			node.visible=not far
			crops.append(node.multimesh)
			growth.append(-1)
			_footprint(f.origin,Town.Plan.FIELD)
		if far:
			if not plots[i].mesh: plots[i].mesh=village.plot(f)
			continue
		var level:=_prepare_crop(i,f)
		if prepared_plots.has(i):
			plots[i].mesh=prepared_plots[i]
			prepared_plots.erase(i)
		if f.stage==Town.Field.RIPE or level>0:
			var show_rows:=9
			if f.worker>=0:
				var worker:=town.people[f.worker]
				if worker.task==Town.REAP: show_rows=ceili(worker.remaining*9./38.)
			crops[i].visible_instance_count=show_rows*15 if town.damage.available(Town.Damage.CROP,i) else 0
	if damage_revision!=town.damage.revision:
		damage_revision=town.damage.revision
		var groups:=[meshes,plots,workshops,towers,[yard],[bridge],walls]
		for kind in groups.size():
			for index in groups[kind].size():
				var obj=groups[kind][index]
				if not obj: continue
				var d=town.damage.sites.get(Vector2i(kind,index))
				obj.set_instance_shader_parameter("decay",1.-float(d.hp)*.01 if d else 0.)
		if sails: sails.visible=not far and town.damage.available(Town.Damage.MILL)
	if not far and last_food!=town.pantry:
		last_food=town.pantry
		basket.mesh=builder.basket(last_food)
	if painted or not town.dirty_steps.is_empty():
		painted=false
		for c in town.dirty_steps:
			var at:=c+Vector2i.ONE*town.eco.map.extent
			paths.set_pixelv(at,Color(town.steps[c]/12.,paths.get_pixelv(at).g,paths.get_pixelv(at).b))
		town.dirty_steps.clear()
		paths_dirty=true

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
