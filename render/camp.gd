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
var ground_cover:=preload("res://render/village_ground.gd").new()
var card_mesh:=QuadMesh.new()
var indexed:=0
var crowd:=preload("res://render/civilian_batch.gd").new()
var damage_revision:=-1
var deserted:=false
var rubble:MultiMesh
var erased_lots:={}
var livery:=Color.TRANSPARENT
var battle:=preload("res://render/battle.gd").new()
var bridge:MeshInstance3D
var bridge_revision:=-1
var dock:MeshInstance3D
var mooring:=Vector2.INF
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
	if town: attach_town(town,primary!=null)

func attach_town(model:Town,secondary:=false):
	town=model
	if town.people.is_empty(): return
	var tap:=town.site.water
	var extent:=town.eco.map.extent
	if not secondary:
		paths.resize(extent*2,extent*2)
		path_tex.set_image(paths)
	ground_cover.meadow(paths,town.site.store,11)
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
	# A billboard never uses the building shader or its banner overrides.
	# Bind the final material before this instance enters the scene.
	var person:=MeshInstance3D.new()
	person.position=p.current
	person.mesh=card_mesh
	var mat:=ShaderMaterial.new()
	mat.shader=CARD
	mat.set_shader_parameter("sway",0.)
	mat.set_shader_parameter("atlas",art.portrait(p))
	person.material_override=mat
	person.extra_cull_margin=2.
	figures[p.id]=person
	person.visible=not far
	add_child(person)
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
	damage_revision=-1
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
	if far and vessel: vessel.hide()

func _structures() -> Array:
	return [meshes,plots,workshops,towers,[yard],[bridge],walls,wells,[hearth],[statue],[dock]]

func falling_piece(slot:Vector3i) -> MeshInstance3D:
	var groups:=_structures()
	if slot.y>=groups.size() or slot.z>=groups[slot.y].size(): return null
	return groups[slot.y][slot.z]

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
		ground_cover.meadow(paths,c,7)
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
	var work:=town.crossing.seaway
	var current_revision:=town.crossing.revision+(work.revision if work else 0)
	if work and bridge_revision!=current_revision:
		if not bridge:
			bridge=_object(Vector3.ZERO)
			_clear_brush(work.line[0])
			_clear_brush(work.line[-1])
		if not work.broken:
			bridge.mesh=Bridge.new().build_seaway(town,settlements)
			bridge.visible=true
		bridge_revision=current_revision
		damage_revision=-1
	if town.crossing.span!=Vector2i.ZERO and (not bridge or bridge_revision!=current_revision):
		if not bridge: bridge=_object(Vector3.ZERO)
		bridge.mesh=Bridge.new().build(town)
		bridge_revision=current_revision
		for x in range(town.crossing.span.x,town.crossing.span.y+1):
			_clear_brush(Vector2i(x,town.crossing.row))
	if culture.dock!=Town.Site.NONE:
		var c:=culture.dock
		var offshore:=town.port.Coast.is_sea(town.eco.map)
		var anchor:=town.port.berth(town)
		var start:=town.point(c)
		if not dock or mooring!=anchor or dock.position!=start:
			if not dock: dock=_object(start)
			dock.position=start
			mooring=anchor
			damage_revision=-1
			if anchor!=Vector2(Town.Site.NONE):
				dock.mesh=civic.pier(town)
				if offshore:
					var direction:=anchor-Vector2(c)
					dock.rotation.y=-direction.angle()
					_clear_brush(c)
				else:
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
	var pixel:=paths.get_pixelv(at)
	pixel.g=1.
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
		color.b=1.
		paths.set_pixelv(pos,color)
	painted=true

func gates(_net,blend:float):
	for i in grilles.size():
		var lowered:bool=not deserted and town.works.alarm==i and not town.damage.leveled(Town.Damage.GATE,i) and not town.works.gates[i].damaged and town.nav.barred.has(town.works.gates[i].cell)
		grilles[i].visible=lowered
		if lowered:
			var start:=town.works.closed_at
			var lift:=1.-smoothstep(0.,12.,float(town.tick-start)+blend)
			grilles[i].position.y=walls[i].position.y+2.28*lift

var paths_dirty:=false
var screen_camera:Camera3D
const Sectors=preload("res://render/resident_sectors.gd")
var sectors:=Sectors.Snapshot.new()

func sync(blend:float,right:Vector3,defense:=PackedInt32Array(),only_losses:=false):
	if not town or town.people.is_empty(): return
	# A landing awaiting its first settlers is not an abandoned village.
	# The primary camp also hosts all residents, so never hide its root.
	var was_deserted:=deserted
	deserted=town.settled() and town.living.is_empty()
	if deserted!=was_deserted:
		last_tick=-1
		damage_revision=-1
	basket.visible=not far and not deserted and not town.eco.ash.has(town.site.store)
	if spring: spring.visible=not far and not deserted and not town.eco.ash.has(town.site.water)
	if town.number==0:
		var population:=Vector2i(town.people.size(),0)
		for t in settlements: population.y+=t.living.size()
		if population!=last_population:
			if population.y>=384: crowd.enabled=true
			_population()
			last_population=population
		if only_losses: crowd.remove_dead(town.people)
		elif crowd.enabled: crowd.begin(town.tick,town.people.size())
	if vessel and livery!=town.culture.livery: vessel.reflag(town)
	if deserted and vessel: vessel.hide()
	if not deserted and town.port.built>0 and (not far or town.port.Coast.is_sea(town.eco.map)):
		if not vessel:
			vessel=Boat.new()
			add_child(vessel)
			vessel.build(town,material)
		vessel.visible=town.port.underway() or (not town.damage.leveled(Town.Damage.DOCK) and town.port.berth(town)!=Vector2(Town.Site.NONE))
		if vessel.visible: vessel.update(town,blend,settlements)
	var read_columns:=false
	if not far:
		var era:=town.tech.era()
		var standing:={}
		# Orthographic bounds include sprite height, standing offsets and cast shadows.
		var sides:=Vector2.ZERO
		var view:=Transform3D.IDENTITY
		if screen_camera:
			view=screen_camera.global_transform.affine_inverse()
			sides=Vector2(get_viewport().get_visible_rect().size.aspect(),1.)*(screen_camera.size*.5)+Vector2(6.,6.)
		# During build() the shared formation and camera are not bound yet.
		# Let the first real frame choose the batch before allocating quads.
		var residents:Array[Town.Person]=[]
		var projected:=false
		if not only_losses and (screen_camera or not crowd.enabled):
			residents=town.living
			if screen_camera and crowd.enabled and residents.size()>=Sectors.MIN_RESIDENTS:
				var individual:Array[Town.Person]=[]
				var batch:=crowd.native_enabled and not battle.formation.active
				if batch and crowd.has_columns and town.state and not town.state_dirty and town.state.count==residents.size():
					read_columns=crowd.project(self,residents,figures,view,sides,right,era,individual,true)
					projected=read_columns
				if not projected:
					if sectors.tick!=town.tick or sectors.count!=residents.size():
						sectors=Sectors.Snapshot.new()
						sectors.build(town)
					residents=sectors.select(town,view,sides,figures)
					if batch and residents.size()>=Sectors.MIN_RESIDENTS:
						projected=crowd.project(self,residents,figures,view,sides,right,era,individual)
				if projected: residents=individual
		for p:Town.Person in residents:
			var figure:MeshInstance3D=figures.get(p.id) if not figures.is_empty() else null
			if battle.formation.active and battle.formation.supports(p):
				if figure and figure.visible: figure.visible=false
				continue
			var position3:=p.previous.lerp(p.current,blend)
			if screen_camera and p.service.joined<0 and p.task!=Town.SAIL and town.tick-p.service.hit>=6:
				var pt:Vector3=view*position3
				if absf(pt.x)>sides.x or absf(pt.y)>sides.y:
					if figure and figure.visible: figure.visible=false
					continue
			if not figure and ((p.service.unit and not p.ordinary_duty()) or p.service.alert or p.service.joined>=0 or town.tick-p.service.hit<6 or p.task in [Town.SAIL,Town.MEET,Town.MARCH,Town.WITHDRAW,Town.TRAIN]):
				figure=_figure(p)
			var reenter:=figure and not figure.visible and not p.sheltered

			if not p.sheltered and p.task!=Town.SAIL and not p.walking() and p.service.joined<0 and p.task not in [Town.MARCH,Town.WITHDRAW]:
				if p.task==Town.BAKE: position3+=Vector3(-.57,0.,.63)
				elif p.task==Town.GRIND: position3+=Vector3(0.,0.,.22)
				var seat:int=crowd.native_seats[p.id] if projected else standing.get(p.cell,0)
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
	if last_tick==town.tick and livery==town.culture.livery and damage_revision==town.damage.revision: return
	last_tick=town.tick
	if livery!=town.culture.livery:
		livery=town.culture.livery
		for obj in meshes+walls+towers+workshops+[yard,dock,statue,hearth]:
			if obj: obj.set_instance_shader_parameter("banner",livery)
	_landmarks()
	_defenses()
	if not deserted and ground_cover.update(town,paths): painted=true
	var drawing_water:=read_columns and crowd.water_in_use
	if not read_columns:
		for person:Town.Person in town.living:
			if (person.task==Town.DRINK or person.task==Town.FILL) and person.cell==town.site.water and not person.walking():
				drawing_water=true
				break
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
		var groups:=_structures()
		var cleared:={}
		for kind in groups.size():
			for index in groups[kind].size():
				var obj:MeshInstance3D=groups[kind][index]
				if not obj: continue
				var key:=Vector2i(kind,index)
				var d=town.damage.sites.get(key)
				var gone:=town.damage.leveled(kind,index)
				if kind==Town.Damage.BRIDGE and town.crossing.seaway and town.crossing.seaway.broken: gone=true
				if kind==Town.Damage.DOCK and mooring==Vector2(Town.Site.NONE): gone=true
				var detail:=kind in [Town.Damage.BARRACKS,Town.Damage.WELL,Town.Damage.HEARTH]
				if gone: cleared[key]=true
				if not gone or not obj.get_instance_shader_parameter("crumbling"):
					obj.visible=not gone and not (far and detail) and (not deserted or kind==Town.Damage.BRIDGE)
				obj.set_instance_shader_parameter("decay",1.-float(d.hp)*.01 if d else 0.)
				if gone!=erased_lots.has(key): _lot(key,gone)
				elif not gone and deserted!=was_deserted: _lot_surface(key,deserted)
		if erased_lots!=cleared:
			erased_lots=cleared
			_debris()
		if hearth:
			for child in hearth.get_children(): child.visible=town.damage.available(Town.Damage.HEARTH)
		if sails: sails.visible=not deserted and not far and town.damage.available(Town.Damage.MILL)
	if not far and last_food!=town.pantry:
		last_food=town.pantry
		basket.mesh=builder.basket(last_food)
	if painted or not town.dirty_steps.is_empty():
		painted=false
		for c in town.dirty_steps:
			var at:=c+Vector2i.ONE*town.eco.map.extent
			var pixel:=paths.get_pixelv(at)
			pixel.r=town.steps[c]/12.
			paths.set_pixelv(at,pixel)
		town.dirty_steps.clear()
		paths_dirty=true

# Abandonment removes the occupied footprint without incrementing the ruins
# mask. Only real damage contributes rubble, even after resettlement.
func _lot_surface(key:Vector2i,clear:bool):
	match key.x:
		Town.Damage.HOUSE:
			var h:=town.huts[key.y]
			_footprint(h.origin,h.kind,clear)
		Town.Damage.CROP: _footprint(town.fields[key.y].origin,Town.Plan.FIELD,clear)
		Town.Damage.MILL: _footprint(town.mill.sites[key.y],Town.Plan.MILL+key.y,clear)

func _lot(key:Vector2i,clear:bool):
	_lot_surface(key,clear or deserted)
	# Alpha counts overlapping cleared lots. A neighbouring repair must
	# not uncover the old tracks of a block that is still in ruins.
	var origin:=town.damage.point(town,key)
	var center:=Vector2i(roundi(origin.x),roundi(origin.z))+Vector2i.ONE*town.eco.map.extent
	var bounds:=Rect2i(Vector2i.ZERO,paths.get_size())
	for y in range(-6,7):
		for x in range(-6,7):
			var at:=center+Vector2i(x,y)
			if x*x+y*y>36 or not bounds.has_point(at): continue
			var pixel:=paths.get_pixelv(at)
			pixel.a8+=1 if clear else -1
			paths.set_pixelv(at,pixel)
	painted=true

func _footprint(anchor:Vector2i,kind:int,clear:=false):
	var size:Vector2i=Town.Plan.SIZES[kind]
	var offset:=Vector2i.ONE*town.eco.map.extent
	if not clear: ground_cover.meadow(paths,anchor+size/2,8)
	for z in size.y:
		for x in size.x:
			var cell:=anchor+Vector2i(x,z)
			var p:=cell+offset
			var color:=Color(0.,1.,0.)
			if clear: color=Color.BLACK
			color.a=paths.get_pixelv(p).a
			paths.set_pixelv(p,color)
			town.dirty_steps.erase(cell)
	painted=true

# A handful of charred fragments on actual dry ground, never a flat tile
# at each address. Rebuild the batch only when a lot changes state.
func _debris():
	if not rubble:
		var node:=MultiMeshInstance3D.new()
		rubble=MultiMesh.new()
		rubble.transform_format=MultiMesh.TRANSFORM_3D
		rubble.use_colors=true
		rubble.mesh=BoxMesh.new()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://render/powers/embers.gdshader")
		rubble.mesh.material=mat
		rubble.instance_count=96
		node.multimesh=rubble
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	var count:=0
	for k:Vector2i in erased_lots:
		if k.x in [Town.Damage.CROP,Town.Damage.BRIDGE,Town.Damage.DOCK]: continue
		var origin:=town.damage.point(town,k)
		var cell:=Vector2i(roundi(origin.x),roundi(origin.z))
		if town.eco.map.craters.depth.has(cell): continue
		var code:=posmod(hash(cell),997)
		var sparse:bool=town.damage.sites.get(k,{}).get("scattered",false)
		if code%(13 if sparse else 5) or count+3>rubble.instance_count: continue
		for i in 2+code%2:
			var angle:=code*.47+i*2.4
			var p:=origin+Vector3(cos(angle),0.,sin(angle))*(.35+.11*((code+i*3)%9))
			p.y=town.eco.map.height(p.x,p.z)+.038
			var wood:=i==0 and k.x in [Town.Damage.HOUSE,Town.Damage.MILL,Town.Damage.GATE]
			var size:=Vector3(.13,.11,.71) if wood else Vector3(.27,.16,.24)
			var pose:=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,.18+i*.31)
			rubble.set_instance_transform(count,Transform3D(pose*Basis.from_scale(size),p))
			rubble.set_instance_color(count,Color(.055,.034,.023,0.) if wood else Color(.139,.112,.094,0.))
			count+=1
	rubble.visible_instance_count=count
