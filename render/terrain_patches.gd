extends Node3D

# Two immutable grids are shared by all touched sectors. Only the affected
# height samples and their one-cell apron change across strokes.
const Basin=preload("res://world/basin.gd")
const SIDE:=24
const LIMIT:=1024
const BUDGET_US:=3300
const AROUND:=[Vector2i(-1,-1),Vector2i.UP,Vector2i(1,-1),Vector2i.LEFT,Vector2i.RIGHT,Vector2i(-1,1),Vector2i.DOWN,Vector2i.ONE]
var surface:Image
var palette:Image
var field:ImageTexture
var ink:ImageTexture
var blocks:Dictionary[Vector2i,bool]={}
var ground:=PlaneMesh.new()
var coarse:=PlaneMesh.new()
var overview:=false
var surfaces:Array[MeshInstance3D]=[]
var pending:Array[Vector2i]=[]
var queued:Dictionary[Vector2i,bool]={}
var cursor:=0
var stride:=0
var corner:=Vector2i.ZERO
var first:=true
var reveal:=false
var materials:Array[ShaderMaterial]=[]
var slab:Mesh
var outline:Mesh
var ridges:Dictionary[Vector2i,MultiMesh]={}
var crags:Dictionary[Vector2i,Dictionary]={}
var changed:Dictionary[Vector2i,bool]={}

func build(map:Basin,mats:Array,forest,rock:Mesh,distant:Mesh,restored:bool):
	first=restored
	slab=rock
	outline=distant
	materials.assign(mats)
	stride=map.stride
	corner=Vector2i.ONE*map.extent
	surface=Image.create(stride,stride,false,Image.FORMAT_RGBAH)
	# R is the bed before crater offset, GB premultiplied water level
	# and fraction. A is coverage. -1 is an uninitialised outer sample.
	if map.edits.ocean: surface.fill(Color(Basin.LAKE_LEVEL-5.,Basin.LAKE_LEVEL,1.,0.))
	else: surface.fill(Color(-18.,0.,0.,-1.))
	palette=Image.create(stride,stride,false,Image.FORMAT_RG8)
	field=ImageTexture.create_from_image(surface)
	ink=ImageTexture.create_from_image(palette)
	ground.size=Vector2.ONE*SIDE
	ground.subdivide_width=SIDE*2-1
	ground.subdivide_depth=SIDE*2-1
	coarse.size=ground.size
	coarse.subdivide_width=SIDE-1
	coarse.subdivide_depth=SIDE-1
	for mat in materials:
		mat.set_shader_parameter("edit_map",field)
		mat.set_shader_parameter("edit_stride",float(stride))
	materials[0].set_shader_parameter("edit_tint",ink)
	forest.bind_edits(field,ink)
	pending.assign(map.edits.cells.keys())
	for c in pending: queued[c]=true

func set_overview(far:bool):
	overview=far
	for node in surfaces: node.mesh=coarse if far else ground
	for key in ridges: ridges[key].mesh=outline if far else slab

func _enable(value:bool,forest):
	if value==reveal: return
	reveal=value
	visible=value
	for mat in materials: mat.set_shader_parameter("has_edits",value)
	forest.show_edits(value)

func _sector(c:Vector2i,turf:ShaderMaterial,stream:ShaderMaterial,forest):
	var key:=c/SIDE
	if blocks.has(key): return
	if key.x<0 or key.y<0 or key.x>=stride/SIDE or key.y>=stride/SIDE: return
	blocks[key]=true
	var origin:=key*SIDE-corner
	for mat:ShaderMaterial in [turf,stream]:
		var node:=MeshInstance3D.new()
		node.mesh=coarse if overview else ground
		node.material_override=mat
		node.position=Vector3(origin.x+SIDE*.5,0.,origin.y+SIDE*.5)
		node.custom_aabb=AABB(Vector3(-SIDE*.5,-35.,-SIDE*.5),Vector3(SIDE,95.,SIDE))
		node.set_instance_shader_parameter("edit_piece",true)
		if mat==stream: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		surfaces.append(node)
	forest.sow_cover(origin,SIDE)

func _touch(px:Vector2i,turf:ShaderMaterial,stream:ShaderMaterial,forest):
	var start:=px/SIDE
	if not blocks.has(start): _sector(px,turf,stream,forest)
	# Share the border texels and the adjacent triangles at sector seams.
	var x:=px.x%SIDE
	var y:=px.y%SIDE
	var dx:=-1 if x<=1 else int(x>=SIDE-1)
	var dy:=-1 if y<=1 else int(y>=SIDE-1)
	if dx!=0: _sector(px+Vector2i(dx*SIDE,0),turf,stream,forest)
	if dy!=0: _sector(px+Vector2i(0,dy*SIDE),turf,stream,forest)
	if dx*dy!=0: _sector(px+Vector2i(dx,dy)*SIDE,turf,stream,forest)

func _native(map:Basin,c:Vector2i,px:Vector2i):
	var i:=map.index(c.x,c.y)
	var d:=map.original_bank(c.x,c.y)
	var wet:=d<0. or map.craters.flood.has(c)
	var level:=map.original_water(c.x,c.y)
	var bed:=map.base_land(c.x,c.y,d,0.)
	if wet and not map.channels.is_empty() and d<0.:
		bed=level-maxf(.34,minf(2.8,.28-.26*d))
	surface.set_pixelv(px,Color(bed,level if wet else 0.,float(wet),0.))
	var slope:=smoothstep(.98,2.42,map.slope[i])
	var dry:=.77-map.moisture_map[i]*.63+.23*map.noise.get_noise_2d(c.x*.14,c.y*.14)+.15*slope
	palette.set_pixelv(px,Color(clampf(dry,.07,.94),slope,0.))

# The same bevelled rock used at natural escarpments catches light along
# the ridges of steep brush strokes. Keep only outcrops on exposed slopes.
func _crag(c:Vector2i,cliff:float,h:float):
	var key:=(c+corner)/SIDE
	var roll:=posmod(hash(c),1024)
	if cliff<.52 or roll>=532:
		if crags.has(key) and crags[key].erase(c): changed[key]=true
		return
	if not crags.has(key): crags[key]={}
	var width:=.54+.46*float(roll%17)/16.
	var rise:=.68+.14*float(roll%10)
	var scale:=Vector3(width,rise,width*.94)
	var shape:=Basis(Vector3.UP,roll*.73).scaled_local(scale)
	crags[key][c]=Transform3D(shape,Vector3(c.x,h-.32,c.y))
	changed[key]=true

func _ridges():
	for key in changed:
		var spots:=crags[key]
		if not ridges.has(key):
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=outline if overview else slab
			ridges[key]=batch
			var node:=MultiMeshInstance3D.new()
			node.multimesh=batch
			node.set_instance_shader_parameter("relief",true)
			add_child(node)
		var mm:=ridges[key]
		if mm.instance_count<spots.size(): mm.instance_count=mini(SIDE*SIDE,maxi(16,spots.size()*2))
		var k:=0
		for point in spots:
			mm.set_instance_transform(k,spots[point])
			k+=1
		mm.visible_instance_count=k
	changed.clear()

func _write(map:Basin,c:Vector2i,turf:ShaderMaterial,stream:ShaderMaterial,forest):
	var px:=c+corner
	if not map.edits.cells.has(c):
		_native(map,c,px)
		_crag(c,0.,0.)
		return
	var value:Vector4=map.edits.cells[c]
	var wet:=value.y>map.edits.DRY
	surface.set_pixelv(px,Color(value.x,value.y if wet else 0.,float(wet),1.))
	var i:=map.index(c.x,c.y)
	var grain:=map.noise.get_noise_2d(c.x*.14,c.y*.14)
	var cliff:=smoothstep(1.04,2.9,map.slope[i])
	if value.z==map.edits.MOUNTAIN: cliff=maxf(cliff,.71+.35*grain)
	if wet: cliff=0.
	_crag(c,cliff if value.z==map.edits.MOUNTAIN else 0.,value.x)
	var dry:=clampf(.73-map.moisture_map[i]*.63+.25*grain+.16*cliff,.04,.91)
	palette.set_pixelv(px,Color(dry,cliff,0.))
	_touch(px,turf,stream,forest)
	if map.edits.ocean: return
	for dir:Vector2i in AROUND:
		var pixel:=px+dir
		if pixel.x<0 or pixel.y<0 or pixel.x>=stride or pixel.y>=stride: continue
		if surface.get_pixelv(pixel).a<0.:
			_native(map,c+dir,pixel)

func sync(map:Basin,turf:ShaderMaterial,stream:ShaderMaterial,forest):
	var edits=map.edits
	if edits.dirty.is_empty() and pending.is_empty(): return
	for c:Vector2i in edits.dirty:
		if queued.has(c): continue
		queued[c]=true
		pending.append(c)
	edits.dirty.clear()
	# A restored game should be complete before handing control to the player.
	var limit:=pending.size() if first else mini(cursor+LIMIT,pending.size())
	var deadline:=Time.get_ticks_usec()+BUDGET_US
	while cursor<limit:
		var c:=pending[cursor]
		cursor+=1
		queued.erase(c)
		_write(map,c,turf,stream,forest)
		if not first and cursor%64==0 and Time.get_ticks_usec()>deadline: break
	first=false
	if cursor==pending.size():
		pending.clear()
		cursor=0
	elif cursor>4096 and cursor*2>pending.size():
		pending=pending.slice(cursor)
		cursor=0
	if not changed.is_empty(): _ridges()
	field.update(surface)
	ink.update(palette)
	_enable(not edits.cells.is_empty(),forest)
