extends RefCounted
# The renderer consumes changes, never drives the simulation. A pair of
# small, filtered colour maps allows boundaries to move between surveys.
const Land=preload("res://world/territory.gd")
var grid:Land
var colors:=PackedColorArray()
var image:Image
var layers:Array[ImageTexture]=[]
var materials:Array[ShaderMaterial]=[]
var blend:=1.
var internal:=false
var accents:=PackedColorArray()
var revision:=-1
var palette_revision:=-1
var banner_revision:=-1
var inhabited:=PackedByteArray()
var roster_revision:=-1
var focus_revision:=-1
var last_pulse:=-1.
var state:=-1
var visible:=false

func _set(key:StringName,value):
	for material in materials: material.set_shader_parameter(key,value)

func bind(game):
	grid=game.sim.routes.territory
	internal=false
	revision=-1
	palette_revision=-1
	focus_revision=-1
	last_pulse=-1.
	colors=game.sim.routes.heraldry.colors
	inhabited.clear()
	_population(game.sim.routes)
	layers.clear()
	materials.clear()
	state=-1
	visible=false
	blend=1.
	if not grid.n: return
	image=Image.create(grid.width,grid.width,false,Image.FORMAT_RGBA8)
	image.fill(Color(0,0,0,0))
	materials.append(game.terrain.turf)
	materials.append(game.forest.crown_mesh.material)
	for i in 14: materials.append(game.forest.species[i].material)
	_set(&"domain_width",float(grid.width))
	_paint()
	layers.append(ImageTexture.create_from_image(image))
	layers.append(ImageTexture.create_from_image(image))
	_bind_layers()

func _bind_layers():
	_set(&"domain_before",layers[0])
	_set(&"domain_now",layers[1])
	_set(&"domain_mix",blend)

# The territory solver drains abandoned land gradually. Hide the old title
# immediately, including a village whose parent kingdom is still inhabited.
func _population(net) -> bool:
	if roster_revision==net.roster_revision and inhabited.size()==grid.crowns.size(): return false
	roster_revision=net.roster_revision
	var changed:=inhabited.size()!=grid.crowns.size()
	inhabited.resize(grid.crowns.size())
	for i in inhabited.size():
		var active:=int(not net.towns[i].living.is_empty())
		if inhabited[i]!=active:
			inhabited[i]=active
			changed=true
	return changed

func _paint():
	for tile:Vector2i in grid.dirty:
		var corner:=tile*Land.CHUNK
		for y in range(corner.y,mini(corner.y+Land.CHUNK,grid.width)):
			for x in range(corner.x,mini(corner.x+Land.CHUNK,grid.width)):
				var k:=y*grid.width+x
				var local:=grid.owner(k)
				var id:=grid.flag(k) if local>=0 and inhabited[local] else -1
				var ink:=colors[id] if id>=0 else Color(0,0,0,0)
				if internal and id>=0 and not grid.control.has(k) and not grid.incursions.has(k):
					if local>=0 and local<accents.size(): ink=accents[local]
				if id>=0 and (grid.disputed.has(k) or grid.incursions.has(k)) and (x+y)%4<2: ink=ink.lerp(Color("ffcb6b"),.54)
				image.set_pixel(x,y,ink)
	grid.dirty.clear()

func sync(guide,delta:float):
	if layers.is_empty(): return
	var panel=guide.strategy_panel
	var net=guide.sim.routes
	var population_changed:=_population(net)
	var recolor:=population_changed
	if focus_revision!=panel.focus_revision or revision!=net.realms.revision or palette_revision!=net.realms.relations_revision or banner_revision!=net.heraldry.revision:
		focus_revision=panel.focus_revision
		recolor=panel.palette.sync(net,panel.layers.allies,panel.selected,panel.layers.enemies) or population_changed
		materials[0].set_shader_parameter("relation_mode",0 if panel.palette.focus<0 else (2 if panel.layers.enemies else 1))
		if panel.selected>=0: panel.describe(net)
		palette_revision=net.realms.relations_revision
		banner_revision=net.heraldry.revision
	var pulse:float=panel.pulse()
	if last_pulse!=pulse:
		last_pulse=pulse
		materials[0].set_shader_parameter("relation_pulse",pulse)
	colors=panel.palette.colors
	var detail:bool=guide.tags.tier<guide.tags.WORLD and not panel.palette.enabled
	var transition:bool=internal!=detail or revision!=net.realms.revision or recolor
	if transition:
		internal=detail
		revision=net.realms.revision
		if internal:
			accents.resize(grid.crowns.size())
			for id in grid.crowns.size():
				var cap:=grid.crowns[id]
				accents[id]=colors[cap]
	if recolor or transition:
		for k:int in grid.occupied:
			var tile:=Vector2i(k%grid.width,k/grid.width)/Land.CHUNK
			grid.dirty[tile]=true
		if recolor:
			_paint()
			layers[1].update(image)
			blend=1.
			_set(&"domain_mix",blend)
	var mode:int=int(guide.show_land)+int(guide.show_boundaries)*2 if net.total()>0 else 0
	if mode!=state:
		var first:=not visible
		visible=mode!=0
		state=mode
		_set(&"domain_fill",visible and guide.show_land)
		materials[0].set_shader_parameter("domain_lines",visible and guide.show_boundaries)
		if first and visible:
			if not grid.dirty.is_empty():
				_paint()
				layers[1].update(image)
			blend=1.
			_set(&"domain_mix",blend)
	if not visible: return
	if blend<1.:
		blend=minf(1.,blend+delta*3.6)
		_set(&"domain_mix",smoothstep(0.,1.,blend))
	if blend>=1. and not grid.dirty.is_empty():
		_paint()
		layers.reverse()
		layers[1].update(image)
		blend=0.
		_bind_layers()
