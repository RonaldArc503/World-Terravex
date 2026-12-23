extends Node3D

const Basin = preload("res://world/basin.gd")
const Walkers = preload("res://simulation/walkers.gd")
const Eco=preload("res://simulation/ecosystem.gd")
const Art = preload("res://render/pixel_art.gd")
const SHADER = preload("res://render/leaves.gdshader")
var rng:=RandomNumberGenerator.new()
var art:=Art.new()
var species:Array[QuadMesh]=[]
var masks:Array[Image]=[]
var fauna:Array[MultiMesh]=[]
var slots_fauna:=PackedInt32Array()
var tree_count:=0
var batches:Dictionary[Vector3i,Grove]={}
var slots:Dictionary[Vector2i,Grove]={}
var detail:=Node3D.new()
var herbs:=Node3D.new()
var undergrowth:QuadMesh
var new_growth:=Node3D.new()
var field_tiles:Array[MultiMesh]=[]
var bounds:Dictionary[Vector2i,AABB]={}
var litter:=QuadMesh.new()
var leaves:Dictionary[Vector2i,Grove]={}
var panorama:=Node3D.new()
var crowns:Dictionary[Vector2i,Grove]={}
var crown_mesh:=QuadMesh.new()
var contact:=Image.create(192,192,false,Image.FORMAT_R8)
var contact_tex:ImageTexture
var eco:Eco
var plots:Array[Vector3]=[]

class Grove:
	var mesh:MultiMesh
	var ids:Dictionary[Vector2i,int]={}
	var plants:Array[Eco.Plant]=[]
	var art_id:int
	var stages:=PackedByteArray()
	var heights:=PackedFloat32Array()

	func write(index:int):
		var t:=plants[index]
		var h:=t.height()
		stages[index]=t.stage
		heights[index]=t.point.y
		var scale:=Vector3(.77*h,h,.77*h)
		mesh.set_instance_transform(index,Transform3D(Basis.from_scale(scale),t.point))
		mesh.set_instance_color(index,t.tint)
		mesh.set_instance_custom_data(index,Color(t.art if art_id<0 else t.fruit/5.,0.,0.,1.))

	func put(t:Eco.Plant):
		if ids.has(t.cell):
			var id:=ids[t.cell]
			plants[id]=t
			write(id)
			return
		ids[t.cell]=plants.size()
		plants.append(t)
		stages.append(0)
		heights.append(t.point.y)
		if plants.size()>mesh.instance_count:
			mesh.instance_count*=2
			for i in plants.size(): write(i)
		else:
			write(plants.size()-1)
		mesh.visible_instance_count=plants.size()

	func take(c:Vector2i):
		var i:=ids[c]
		var last:Eco.Plant=plants.pop_back()
		stages.resize(plants.size())
		heights.resize(plants.size())
		ids.erase(c)
		if i<plants.size():
			plants[i]=last
			ids[last.cell]=i
			write(i)
		mesh.visible_instance_count=plants.size()

var hidden:=false
var shade:=Image.create(768,768,false,Image.FORMAT_RGBA8)
var stamps:Array[Image]=[]
var motes:=ShaderMaterial.new()
var was_following:=false

func _make_shade():
	shade.fill(Color.WHITE)
	for r in range(1,12):
		var stamp:=Image.create(2*r,2*r,false,Image.FORMAT_RGBA8)
		for y in 2*r:
			for x in 2*r:
				var d:=Vector2(x-r,y-r).length()/r
				stamp.set_pixel(x,y,Color(0,0,0,.95*(1.-smoothstep(.08,1.,d))))
		stamps.append(stamp)

func _card(texture:Texture2D,sway:float,animal:=false) -> QuadMesh:
	var quad:=QuadMesh.new()
	var material:=ShaderMaterial.new()
	material.shader=SHADER
	material.set_shader_parameter("atlas",texture)
	material.set_shader_parameter("sway",sway)
	material.set_shader_parameter("fauna",animal)
	quad.material=material
	return quad

func _batch(quad:QuadMesh,count:int,animals:=false,shadow:=true,overview:=false,small:=false) -> MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=animals
	mm.mesh=quad
	mm.instance_count=count
	var node:=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.extra_cull_margin=1. if quad==undergrowth else 3.5
	if not shadow:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(panorama if overview else (herbs if small else detail)).add_child(node)
	return mm

func _pose(p:Vector3,h:float,aspect:float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(h*aspect,h,h*aspect)),p)

func populate(map:Basin,walkers:Walkers):
	eco=walkers.eco
	add_child(detail)
	detail.add_child(herbs)
	herbs.add_child(new_growth)
	litter.material=ShaderMaterial.new()
	litter.material.shader=preload("res://render/autumn.gdshader")
	add_child(panorama)
	panorama.hide()
	var span:=map.extent*2
	shade.resize(span*4,span*4)
	contact.resize(span,span)
	if walkers.town:
		for hut in walkers.town.huts:
			if hut.kind==0: plots.append(hut.base)
	_make_shade()
	rng.seed=map.world_seed+789
	for palette in 7:
		for variant in 2:
			species.append(_card(art.tree(palette,variant),.059))
			masks.append(art.canvas)
			var material:=species.back().material as ShaderMaterial
			if palette in [2,3,5]:
				material.set_shader_parameter("orchard",true)
				material.set_shader_parameter("fruit_color",{2:Color("c54b32"),3:Color("d69539"),5:Color("986596")}[palette])
	_make_crowns()
	_understory()
	# Preserve the sprite index used by the selection panel and fallen trees.
	species.resize(24)
	species[23]=_card(art.sprout(),.02)
	masks.append(art.canvas)
	var blocks:=0 if map.edits.ocean else ceili(span/32.)
	for cz in blocks:
		for cx in blocks:
			_sector(map,cx*32.-map.extent,cz*32.-map.extent)
	contact_tex=ImageTexture.create_from_image(contact)
	sync_plants()
	var counts:=PackedInt32Array()
	counts.resize(Walkers.SPECIES.size())
	for a in walkers.animals:
		slots_fauna.append(counts[a.kind])
		counts[a.kind]+=1
	for kind in Walkers.SPECIES.size():
		var n:=counts[kind]
		fauna.append(_batch(_card(art.wild(kind),0.,true),n,true))
		for i in n:
			fauna[kind].set_instance_color(i,Color.WHITE)
	update_fauna(walkers,0.,Vector3.RIGHT)
	_add_fireflies(map)

# Four shrubs, four herbs/flowers per row. The pixel gutter is sampled
# only inside each cell. One shared material, two shadow policies.
func _understory():
	var image:=Image.create(4*40,3*32,false,Image.FORMAT_RGBA8)
	for id in 12:
		if id<4: art.shrub([2,5,6,0][id])
		else: art.meadow(id-4)
		var card:=art.canvas.duplicate() as Image
		card.resize(38,30,Image.INTERPOLATE_NEAREST)
		image.blit_rect(card,Rect2i(0,0,38,30),Vector2i(id%4*40+1,id/4*32+1))
	undergrowth=_card(ImageTexture.create_from_image(image),.052)

# One small texture sheet for the entire forest at a distance. Forest edits
# update both representations so switching back never needs a rebuild.
func _make_crowns():
	var sheet:=Image.create(7*16,2*20,false,Image.FORMAT_RGBA8)
	for i in 14:
		var image:=masks[i].duplicate() as Image
		image.clear_mipmaps()
		image.resize(16,20,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image,Rect2i(0,0,16,20),Vector2i(i/2*16,i%2*20))
	var material:=ShaderMaterial.new()
	material.shader=preload("res://render/crowns.gdshader")
	material.set_shader_parameter("atlas",ImageTexture.create_from_image(sheet))
	crown_mesh.material=material

func set_zoom(zoom:float):
	herbs.visible=zoom<44.
	var far:=zoom>68.
	if panorama.visible==far: return
	panorama.visible=far
	detail.visible=not far

func _leaf(c:Vector2i,t:Eco.Plant):
	if posmod(hash(c),6)!=0: return
	var key:=(c+Vector2i.ONE*eco.map.extent)/32
	var group:Grove=leaves.get(key)
	if not t or t.kind<2 or t.stage!=3:
		if group and group.ids.has(c): group.take(c)
		return
	if not group:
		group=Grove.new()
		group.art_id=-1
		group.mesh=_batch(litter,24,true,false,false,true)
		group.mesh.custom_aabb=_bounds(key,32)
		leaves[key]=group
	group.put(t)

func _crown(c:Vector2i,t:Eco.Plant):
	var key:=(c+Vector2i.ONE*eco.map.extent)/64
	var group:Grove=crowns.get(key)
	if not t or t.stage<2:
		if group and group.ids.has(c): group.take(c)
		return
	if not group:
		group=Grove.new()
		group.art_id=-1
		group.mesh=_batch(crown_mesh,512,true,false,true)
		group.mesh.custom_aabb=_bounds(key,64)
		crowns[key]=group
	group.put(t)

func _bounds(key:Vector2i,side:int) -> AABB:
	# Unused MultiMesh slots are at the origin. Bound only the real sector.
	var corner:=key*side-Vector2i.ONE*eco.map.extent
	if side!=32 or eco.map.version==1 or eco.map.edits.ocean or not eco.map.edits.cells.is_empty():
		return AABB(Vector3(corner.x,-25.,corner.y),Vector3(side,85.,side))
	if not bounds.has(key):
		var lo:=INF
		var hi:=-INF
		for z in range(corner.y,corner.y+33):
			for x in range(corner.x,corner.x+33):
				var h:=eco.map.elevation[eco.map.index(x,z)]
				lo=minf(lo,h)
				hi=maxf(hi,h)
		bounds[key]=AABB(Vector3(corner.x,lo-2.,corner.y),Vector3(side,hi-lo+9.,side))
	return bounds[key]

func _add_fireflies(map:Basin):
	var quad:=QuadMesh.new()
	quad.size=Vector2(.62,.62)
	motes.shader=preload("res://render/motes.gdshader")
	motes.set_shader_parameter("open_sea",map.edits.ocean)
	quad.material=motes
	var lights:=_batch(quad,680,false,false)
	for i in 680:
		var z:=rng.randf_range(4.-map.extent,map.extent-4.)
		var side:=1. if i%2==0 else -1.
		var x:=map.shore(z,side)+side*rng.randf_range(.25,18.)
		if map.version>1 and map.channels.is_empty():
			x=rng.randf_range(4.-map.extent,map.extent-4.)
		elif map.version>1:
			var p:=map.channels[i%map.channels.size()].section(z)
			x=p.x+side*((p.y if side<0 else p.z)+rng.randf_range(.25,13.))
		var y:=map.height(x,z)+rng.randf_range(.0,1.45)
		lights.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,y,z)))

func _sector(map:Basin,x0:float,z0:float):
	var groups:Array[Array]=[[],[]]
	var ids:Array[PackedByteArray]=[PackedByteArray(),PackedByteArray()]
	for k in 1830:
		var x:=x0+rng.randf()*32.
		var z:=z0+rng.randf()*32.
		if x>map.extent or z>map.extent: continue
		var d:=map.distance_to_bank(x,z)
		if d<.13: continue
		var cell:=map.index(roundi(x),roundi(z))
		if map.version>1 and map.slope[cell]>1.05: continue
		var patch:=map.noise.get_noise_2d(x*.183,z*.178)
		var woods:=map.forest[cell] if map.version>1 else .16
		var h:=0.
		var id:=0
		var aspect:=1.35
		if k<236:
			if rng.randf()>.084+woods*.76+patch*.38+(.32 if d<3. else 0.): continue
			id=rng.randi_range(14,17)
			h=rng.randf_range(.43,1.25)
		elif d<1.89 and patch>-.22:
			id=25 if d<.88 else 24
			h=rng.randf_range(.43,.94)
			aspect=.85 if id==25 else 1.43
		elif woods>.21 and patch>-.15 and rng.randf()<.39:
			id=26 if rng.randf()<.09 else 24
			h=rng.randf_range(.38,.76)
			aspect=1.67
		else:
			if patch<-.12 and rng.randf()<.81: continue
			var flowers:=map.noise.get_noise_2d(x*.24+48.,z*.25)
			id=18
			if flowers>.313 and patch>.05:
				id=19+clampi(floori(2.+map.noise.get_noise_2d(x*.09,z*.093)*5.),0,3)
			h=rng.randf_range(.17,.39)+.18*patch
			aspect=1.52
		var p:=Vector3(x,map.land(x,z,d,signf(x-map.center(z)))-.053,z)
		for plot in plots:
			if absf(plot.x-x)<1.65 and absf(plot.z-z)<1.8:
				h=0.
				break
		if h==0.: continue
		if id<18:
			var r:=clampi(roundi(h*1.85),1,11)
			shade.blend_rect(stamps[r-1],Rect2i(0,0,2*r,2*r),Vector2i(roundi(x*4.),roundi(z*4.))+Vector2i.ONE*(map.extent*4-r))
		var group:=int(id>=18)
		groups[group].append(_pose(p,h,aspect))
		ids[group].append(id-14 if id<23 else id-15)
	for id in groups.size():
		var group:=groups[id]
		if group.is_empty(): continue
		var mm:=_batch(undergrowth,group.size(),true,id==0,false,id==1)
		mm.custom_aabb=_bounds(Vector2i(int(x0)+map.extent,int(z0)+map.extent)/32,32)
		for j in group.size():
			mm.set_instance_transform(j,group[j])
			mm.set_instance_custom_data(j,Color(ids[id][j],0.,0.))
			var t:=rng.randf_range(.8,1.03)
			mm.set_instance_color(j,Color(t*rng.randf_range(.9,1.07),t,t*rng.randf_range(.85,1.16)))

func sync_plants():
	if eco.changes.is_empty(): return
	var upload:=false
	for c in eco.changes:
		var t:Eco.Plant=eco.trees.get(c)
		var id:=-1 if not t else (23 if t.stage==0 else t.art)
		var batch:Grove=slots.get(c)
		if batch and batch.art_id==id and t.stage==3:
			var index:=batch.ids[c]
			if batch.plants[index]==t and batch.stages[index]==3 and is_equal_approx(batch.heights[index],t.point.y):
				# Only the fruit counter changed. Neither crowns nor contact shadows use it.
				batch.mesh.set_instance_custom_data(index,Color(t.fruit/5.,0.,0.,1.))
				continue
		_leaf(c,t)
		_crown(c,t)
		upload=true
		if batch and batch.art_id!=id:
			batch.take(c)
			slots.erase(c)
			batch=null
		contact.set_pixel(c.x+eco.map.extent,c.y+eco.map.extent,Color(minf(1.,t.height()*.22) if t else 0.,0.,0.))
		if not t: continue
		if not batch:
			var key:=Vector3i((c.x+eco.map.extent)/32,(c.y+eco.map.extent)/32,id)
			if not batches.has(key):
				var grove:=Grove.new()
				grove.art_id=id
				grove.mesh=_batch(species[id],8,true)
				grove.mesh.custom_aabb=_bounds(Vector2i(key.x,key.y),32)
				batches[key]=grove
			batch=batches[key]
			slots[c]=batch
		batch.put(t)
	tree_count=eco.trees.size()
	eco.changes.clear()
	if upload: contact_tex.update(contact)

func toggle_cover():
	hidden=!hidden
	crown_mesh.material.set_shader_parameter("hide_trees",hidden)
	for id in 14:
		species[id].material.set_shader_parameter("hide_trees",hidden)

func track(i:int,p:Vector3,opening:=0.):
	if i<0 and not was_following: return
	was_following=i>=0
	var target:=p if i>=0 else Vector3(0,-100,0)
	undergrowth.material.set_shader_parameter("tracked",target)
	undergrowth.material.set_shader_parameter("opening",opening)
	for id in 14:
		species[id].material.set_shader_parameter("tracked",target)
		species[id].material.set_shader_parameter("opening",opening)

func update_fauna(sim:Walkers,fraction:float,right:Vector3):
	if panorama.visible: return
	# Expand just the affected species. Godot resets the instance buffers on
	# resize, so reapply tint before the normal transform update below.
	while slots_fauna.size()<sim.animals.size():
		var mesh:=fauna[sim.animals[slots_fauna.size()].kind]
		var slot:=mesh.visible_instance_count if mesh.visible_instance_count>=0 else mesh.instance_count
		if slot>=mesh.instance_count:
			mesh.instance_count=maxi(4,slot*2)
			for j in mesh.instance_count: mesh.set_instance_color(j,Color.WHITE)
		mesh.visible_instance_count=slot+1
		slots_fauna.append(slot)
	for i in sim.positions.size():
		var p:=sim.interpolated(i,fraction)
		var k:=sim.animals[i].kind
		var idx:=slots_fauna[i]
		if sim.animals[i].action==Walkers.ABSENT:
			fauna[k].set_instance_transform(idx,Transform3D(Basis.IDENTITY,Vector3(0,-300,0)))
			continue
		var facing:=cos(sim.headings[i])*right.x+sin(sim.headings[i])*right.z
		fauna[k].set_instance_transform(idx,_pose(p,Walkers.SIZE[k],1.3333))
		fauna[k].set_instance_custom_data(idx,Color(float(facing<0),float(i%41)/41.,float(sim.positions[i].distance_squared_to(sim.previous[i])>.000025),1.))

func bind_occupancy(tex:Texture2D):
	undergrowth.material.set_shader_parameter("plots",tex)
	undergrowth.material.set_shader_parameter("land_span",float(eco.map.extent*2))

func bind_edits(surface:Texture2D,palette:Texture2D):
	var mat:=undergrowth.material as ShaderMaterial
	mat.set_shader_parameter("edit_map",surface)
	mat.set_shader_parameter("edit_stride",float(eco.map.stride))
	mat.set_shader_parameter("edit_tint",palette)
	motes.set_shader_parameter("edit_map",surface)
	motes.set_shader_parameter("edit_stride",float(eco.map.stride))
	# A planted tree can rise well beyond its old sector bounds.
	for group:Grove in batches.values():
		var box:=group.mesh.custom_aabb
		box.position.y=-25.
		box.size.y=85.
		group.mesh.custom_aabb=box

func show_edits(value:bool):
	undergrowth.material.set_shader_parameter("has_edits",value)
	motes.set_shader_parameter("has_edits",value)
	new_growth.visible=value

# Reuse three small layouts across the whole world. The height texture
# places each shoot even when the island it stands on is being sculpted.
func sow_cover(origin:Vector2i,side:int):
	if field_tiles.is_empty():
		var random:=RandomNumberGenerator.new()
		random.seed=eco.map.world_seed+197
		for variant in 3:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=undergrowth
			mm.use_colors=true
			mm.use_custom_data=true
			mm.instance_count=side*side
			mm.custom_aabb=AABB(Vector3(0.,-25.,0.),Vector3(side,85.,side))
			for j in mm.instance_count:
				var x:=random.randf()*side
				var z:=random.randf()*side
				var shrub:=random.randf()<.07
				var id:=random.randi_range(0,3) if shrub else (random.randi_range(5,8) if random.randf()<.09 else 4)
				var h:=random.randf_range(.46,1.02) if shrub else random.randf_range(.17,.43)
				var tint:=random.randf_range(.81,1.04)
				mm.set_instance_transform(j,_pose(Vector3(x,0.,z),h,1.37))
				mm.set_instance_color(j,Color(tint,tint,tint*.94))
				mm.set_instance_custom_data(j,Color(id,1.,random.randf(),0.))
			field_tiles.append(mm)
	var node:=MultiMeshInstance3D.new()
	node.multimesh=field_tiles[posmod(hash(origin),field_tiles.size())]
	node.position=Vector3(origin.x,0.,origin.y)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	new_growth.add_child(node)

func bind_scorch(texture:Texture2D):
	undergrowth.material.set_shader_parameter("burn_map",texture)
	for i in 14:
		var mat:=species[i].material as ShaderMaterial
		mat.set_shader_parameter("burn_map",texture)
		mat.set_shader_parameter("tree_span",float(eco.map.extent*2))
	crown_mesh.material.set_shader_parameter("burn_map",texture)
	crown_mesh.material.set_shader_parameter("tree_span",float(eco.map.extent*2))
