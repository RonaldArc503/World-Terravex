extends Node3D

const Basin = preload("res://world/basin.gd")
const GROUND = preload("res://render/land.gdshader")
const RIVER = preload("res://render/river.gdshader")
const Eco=preload("res://simulation/ecosystem.gd")
const Patches=preload("res://render/terrain_patches.gd")
var patches:Patches
var restored_edits:=false
var basin: Basin
var eco:Eco
var deposits:Dictionary[Vector2i,Array]={}
var clusters:Dictionary[Vector2i,MeshInstance3D]={}
var rng := RandomNumberGenerator.new()
var turf := ShaderMaterial.new()
var stream := ShaderMaterial.new()
var ribbons:=ShaderMaterial.new()
var spray:=ShaderMaterial.new()
var detail:=Node3D.new()
var panorama:=Node3D.new()
var impact_count:=0
var influx:MeshInstance3D
var waves:=PackedVector4Array()
var wave_count:=0

class Surface:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	func point(v:Vector3,c:Color,uv:=Vector2.ZERO) -> int:
		points.push_back(v)
		colors.push_back(c)
		coords.push_back(uv)
		return points.size()-1
	func quad(a:int,b:int,c:int,d:int,reverse:=false):
		if reverse:
			indices.append_array(PackedInt32Array([a,d,b,b,d,c]))
		else:
			indices.append_array(PackedInt32Array([a,b,d,b,c,d]))
	# Sample the existing grid, retaining both outer rows so adjoining chunks
	# meet exactly. The river and banks use the same 1.5 metre row spacing.
	func overview(parent:Node3D,mat:Material,width:int,step_x:int,step_z:int,reverse:=false):
		var coarse:=Surface.new()
		var cols:=ceili((width-1.)/step_x)+1
		for row in range(0,points.size()/width,step_z):
			for col in cols:
				var old:=row*width+mini(col*step_x,width-1)
				var i:=coarse.point(points[old],colors[old],coords[old])
				if row>0 and col>0:
					coarse.quad(i-cols-1,i-cols,i,i-1,reverse)
		return coarse.finish(parent,mat,false)
	func to_mesh(mat:Material) -> ArrayMesh:
		var normals := PackedVector3Array()
		normals.resize(points.size())
		for i in range(0,indices.size(),3):
			var a := indices[i]
			var b := indices[i+1]
			var c := indices[i+2]
			var n := (points[c]-points[a]).cross(points[b]-points[a]).normalized()
			normals[a]+=n
			normals[b]+=n
			normals[c]+=n
		for i in normals.size():
			normals[i]=normals[i].normalized()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=colors
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TEX_UV]=coords
		data[Mesh.ARRAY_INDEX]=indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh.surface_set_material(0,mat)
		return mesh
	func finish(parent:Node3D,mat:Material,cast:=true):
		var node := MeshInstance3D.new()
		node.mesh=to_mesh(mat)
		if not cast:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		return node

func build(model:Basin,resources:Eco):
	eco=resources
	basin=model
	add_child(detail)
	add_child(panorama)
	panorama.hide()
	rng.seed=model.world_seed
	turf.shader=GROUND
	stream.shader=RIVER
	ribbons.render_priority=1
	spray.render_priority=2
	ribbons.shader=preload("res://render/cascade.gdshader")
	spray.shader=preload("res://render/spray.gdshader")
	stream.set_shader_parameter("extent",float(basin.extent))
	turf.set_shader_parameter("span",float(basin.extent*2))
	restored_edits=not basin.edits.cells.is_empty()
	if basin.edits.ocean:
		_ocean()
		_deposits()
		return
	var courses:=basin.channels.duplicate()
	if basin.version==1: courses.append(null)
	if courses.is_empty(): _inland()
	for course in courses:
		for chunk in range(-basin.extent/24,basin.extent/24):
			var start:=chunk*24.
			for side in [-1.,1.]:
				_bank(start,side,course)
			_channel(start,course)
		var drops:Array=course.falls if course else basin.falls
		for f in drops: _mist(f,course)
	if basin.version>1 and (basin.settings.mountains or basin.settings.hills): _scarps()
	_deposits()

func _deposits():
	for cell in eco.stones:
		var key:=_stone_region(eco.tile(cell))
		if not deposits.has(key): deposits[key]=[]
		deposits[key].append(cell)
	for key in deposits: _render_stones(key)

# The sea reaches the dotted world boundary. A second plane underneath it
# would project beyond the lower edge of the map at oblique camera angles.
func _ocean():
	stream.set_shader_parameter("open_sea",true)
	stream.set_shader_parameter("sea_level",Basin.LAKE_LEVEL)
	var sea:=Surface.new()
	for z in [-basin.extent,basin.extent]:
		for x in [-basin.extent,basin.extent]:
			sea.point(Vector3(x,Basin.LAKE_LEVEL,z),Color(0.,1.,0.),Vector2(x*.09,0.))
	sea.quad(0,1,3,2)
	sea.finish(self,stream,false)

func brush(mask:Texture2D):
	for mat:ShaderMaterial in [turf,stream]:
		mat.set_shader_parameter("brush_enabled",mask!=null)
		mat.set_shader_parameter("brush_map",mask)

func sync_edits(forest):
	if not patches:
		if basin.edits.cells.is_empty():
			basin.edits.dirty.clear()
			return
		patches=Patches.new()
		add_child(patches)
		var block:=Surface.new()
		var distant:=Surface.new()
		rng.seed=basin.world_seed+747
		_slab(block,Vector3(0.,-1.45,0.),1.,.84,2.04,distant)
		patches.build(basin,[turf,stream,ribbons,spray],forest,block.to_mesh(turf),distant.to_mesh(turf),restored_edits)
		patches.set_overview(panorama.visible)
	for c:Vector2i in basin.edits.dirty:
		if eco.stones.has(c): eco.stone_changes[eco.tile(c)]=true
	patches.sync(basin,turf,stream,forest)

func edits_ready() -> bool:
	return basin.edits.dirty.is_empty() and (not patches or patches.pending.is_empty())

func _inland():
	# Continuous ground at one vertex per simulation cell. A water plane
	# meets the carved lake bed at the same level at both zooms.
	var side:=basin.stride
	for start in range(-basin.extent,basin.extent,24):
		var ground:=Surface.new()
		var coast:=false
		for z in range(start,start+25):
			for x in range(-basin.extent,basin.extent+1):
				var k:=basin.index(x,z)
				var cliff:=smoothstep(.98,2.42,basin.slope[k])
				var tint:=clampf(.77-basin.moisture_map[k]*.63+.23*basin.noise.get_noise_2d(x*.14,z*.14)+.15*cliff,.07,.94)
				var d:=basin.original_bank(x,z) if basin.edits.cells.has(Vector2i(x,z)) else basin.margin[k]
				if d<3.: coast=true
				var i:=ground.point(Vector3(x,basin.elevation[k],z),Color(tint,cliff,1),Vector2(0,-clampf(1.-d*.59,0.,1.)))
				if x> -basin.extent and z>start: ground.quad(i-side-1,i-side,i,i-1)
		if coast: ground.finish(self,turf)
		else:
			ground.finish(detail,turf)
			ground.overview(panorama,turf,side,2,2)
	for lake in basin.ponds:
		var surface:=Surface.new()
		var span:=Vector2(lake.z,lake.w)*1.34
		for z in range(-1,2,2):
			for x in range(-1,2,2):
				surface.point(Vector3(lake.x+x*span.x,Basin.LAKE_LEVEL,lake.y+z*span.y),Color(0,1,0),Vector2(x*.88,0))
		surface.quad(0,1,3,2)
		surface.finish(self,stream,false)

func set_zoom(zoom:float):
	var far:=zoom>68.
	if panorama.visible==far: return
	detail.visible=not far
	panorama.visible=far
	turf.set_shader_parameter("overview",far)
	if patches: patches.set_overview(far)

# Displace both levels of detail, rock faces and the river bed together.
# Only the newly inundated bank needs additional water geometry.
func sync_impacts(powers,forest):
	var cuts=basin.craters
	if impact_count!=cuts.centers.size():
		impact_count=cuts.centers.size()
		var field:=Image.create(basin.stride,basin.stride,false,Image.FORMAT_RGBAF)
		var corner:=Vector2i.ONE*basin.extent
		for c:Vector2i in cuts.depth:
			var wet:bool=cuts.flood.has(c)
			var pixel:=c+corner
			field.set_pixelv(pixel,Color(cuts.depth[c],float(wet),cuts.flood.get(c,0.),1.))
		var imprint:=ImageTexture.create_from_image(field)
		for mat:ShaderMaterial in [turf,stream,forest.undergrowth.material]:
			mat.set_shader_parameter("crater_map",imprint)
			mat.set_shader_parameter("cratered",true)
		_flood_mesh()
	if influx: stream.set_shader_parameter("flood_clock",cuts.clock)
	var count:=0
	for event in powers.events:
		if event.kind!=powers.TSAR or event.time<0.: continue
		var reach:int=powers.radius_of(event)
		if reach==powers.LEGACY_TSAR_RADIUS: continue
		if waves.is_empty(): waves.resize(4)
		var radius:float=powers.front(event.kind,event.time,reach)*reach
		waves[count]=Vector4(event.cell.x,event.cell.y,radius,event.time)
		count+=1
		if count==4: break
	if count>0: stream.set_shader_parameter("surges",waves)
	if count!=wave_count:
		wave_count=count
		stream.set_shader_parameter("surge_count",count)

func _flood_mesh():
	if influx: influx.queue_free()
	if basin.craters.flood.is_empty(): return
	var pool:=Surface.new()
	var tiles:={}
	var samples:Dictionary[Vector2i,Vector2]={}
	for c:Vector2i in basin.craters.flood:
		# Extend to the next dry sample. The depth buffer clips the actual
		# shoreline on sloped ground, even at the most distant zoom.
		for dir in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.UP,-Vector2i.ONE]:
			var tile:Vector2i=c+dir
			if tiles.has(tile): continue
			tiles[tile]=true
			var i:=pool.points.size()
			for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
				var v:Vector2i=tile+offset
				if not samples.has(v):
					var level:=basin.water_at(v.x,v.y)
					var calm:=1. if basin.channels.is_empty() else lerpf(.65,1.,basin.channels[basin.lane(v.x)].pool(v.y))
					samples[v]=Vector2(level,calm)
				var data:=samples[v]
				pool.point(Vector3(v.x,data.x,v.y),Color(0.,data.y,1.),Vector2(v.x*.09,0.))
			pool.quad(i,i+1,i+2,i+3)
	influx=pool.finish(self,stream,false)

func _stone_region(key:Vector2i) -> Vector2i:
	return Vector2i(floori(key.x*.5),floori(key.y*.5))

func draw_stones(key:Vector2i):
	var region:=_stone_region(key)
	if patches:
		# Sculpting can uncover new deposits in a previously empty sea.
		var cells:=[]
		var corner:=region*Eco.SECTOR*2
		for z in Eco.SECTOR*2:
			for x in Eco.SECTOR*2:
				var c:=corner+Vector2i(x,z)
				if eco.stones.has(c): cells.append(c)
		deposits[region]=cells
	_render_stones(region)

func _render_stones(key:Vector2i):
	if clusters.has(key):
		clusters[key].queue_free()
		clusters.erase(key)
	var mesh:=Surface.new()
	for c:Vector2i in deposits.get(key,[]):
		if not eco.stones.has(c): continue
		rng.seed=basin.world_seed+eco.trails.index(c)
		var size:=eco.stones[c]
		var h:=basin.height(c.x,c.y) if basin.version==1 else basin.base_land(c.x,c.y,basin.margin[basin.index(c.x,c.y)],0.)
		if basin.edits.cells.has(c): h=basin.edits.cells[c].x
		var p:=Vector3(c.x,h-size*.44,c.y)
		_rock(mesh,p,size,size*.85,size*rng.randf_range(.85,1.35),1.)
	if not mesh.points.is_empty():
		clusters[key]=mesh.finish(detail,turf)
		clusters[key].set_instance_shader_parameter("relief",true)

func _bank(start:float,s:float,course:Basin.Course):
	var ground := Surface.new()
	var wall := Surface.new()
	var count:=86
	var edge:=0.
	if course:
		edge=course.left if s<0. else course.right
		count=12+ceili(absf(course.origin-edge)/1.25)
	for iz in 65:
		var z := start+iz*Basin.STEP
		var x0:=basin.shore(z,s)
		if course:
			var section:=course.section(z)
			x0=section.x+(-section.y if s<0. else section.z)
		for ix in count:
			var d := ix*.5+maxf(0,ix-38)*1.22
			if course:
				var width:=absf(edge-x0)
				var first:=minf(5.,width*.68)
				d=ix*first*.1 if ix<=10 else lerpf(first,width,float(ix-10)/(count-11))
			var x := x0+s*d
			var y := basin.base_land(x,z,d,s)
			var tint:=basin.moisture(x,z)
			var cliff:=0.
			if course:
				var id:=basin.index(roundi(x),roundi(z))
				cliff=smoothstep(.98,2.42,basin.slope[id])
				tint=clampf(.77-tint*.63+.23*basin.noise.get_noise_2d(x*.14,z*.14)+.15*cliff,.07,.94)
			# The first generator has curved outer banks. Reuse its existing UVs
			# to store the distance to the actual final vertex of that row.
			var uv:=Vector2(0,-maxf(0.,1.-d*.62)) if course else Vector2((count-1)*.5+(count-1-38)*1.22-d,1.)
			var i := ground.point(Vector3(x,y,z),Color(tint,cliff,1),uv)
			if ix>0 and iz>0:
				ground.quad(i-count-1,i-count,i,i-1,s<0)
			if ix==0:
				var bottom := basin.original_water(x,z)-1.32
				var j := wall.point(Vector3(x,y,z),Color(0,1,1.22))
				wall.point(Vector3(x,bottom,z),Color(0,1,.34))
				if iz>0:
					wall.quad(j-2,j-1,j+1,j,s<0)
	ground.finish(detail,turf)
	ground.overview(panorama,turf,count,2,4,s<0)
	wall.overview(panorama,turf,2,1,4,s<0)
	var zz:=start
	while zz < start+24.0:
		var x := basin.shore(zz,s)
		if course:
			var p:=course.section(zz)
			x=p.x+(-p.y if s<0. else p.z)
		var h:=basin.base_land(x+s*.08,zz,.08,s) if course else basin.height(x+s*.08,zz)
		var w:=basin.original_water(x,zz)
		var drop:=0.
		for f in (course.falls if course else basin.falls):
			drop=maxf(drop,1.-smoothstep(2.,10.,absf(f-zz)))
		var crest:=smoothstep(-.025,.33,basin.noise.get_noise_2d(x*.074+17.,zz*.073))
		var exposure:=maxf(drop,maxf(crest,smoothstep(.36,1.18,h-w)))
		if exposure<.21 and rng.randf()<.86:
			zz+=rng.randf_range(.52,1.1)
			continue
		var width:=rng.randf_range(.56,1.28)*(.62+.45*exposure)
		var rise:=maxf(h-w,.04+exposure*rng.randf_range(.32,.95))
		_slab(wall,Vector3(x+s*.24,w-.74,zz),width*.75,width,rise+.78)
		if rng.randf()<.35:
			_rock(wall,Vector3(x-s*width*.68,w-.28,zz+.3),width*.54,width*.45,rng.randf_range(.24,.69),.81)
		zz+=width*rng.randf_range(1.02,1.49)
	wall.finish(detail,turf)

# Outcrops stay inside steep patches. The simulation's elevation, banks and
# blocked cells are authoritative, including in restored worlds.
func _scarps():
	for z0 in range(-basin.extent,basin.extent,32):
		for x0 in range(-basin.extent,basin.extent,32):
			var mesh:=Surface.new()
			var distant:=Surface.new()
			for z in range(z0+1,mini(basin.extent-1,z0+32),2):
				for x in range(x0+1,mini(basin.extent-1,x0+32),2):
					var j:=basin.index(x,z)
					var slope:=basin.slope[j]
					if slope<1.31 or basin.margin[j]<2. or basin.plateau[j]: continue
					var rise:=minf(5.,slope*1.77)
					var foot:=Vector3(x,basin.elevation[j]-rise,z)
					var h:=rise+minf(.98,slope*.35)*rng.randf_range(.22,1.1)
					_slab(mesh,foot,rng.randf_range(1.13,1.76),rng.randf_range(1.04,1.67),h,distant)
			if mesh.points.size():
				mesh.finish(detail,turf)
				distant.finish(panorama,turf,false)

# Asymmetric strata, recessed base, separate face normals and a chamfered cap.
func _slab(mesh:Surface,base:Vector3,rx:float,rz:float,h:float,distant:Surface=null):
	var rot:=rng.randf_range(-.49,.49)
	var lean:=Vector3(rng.randf_range(-.27,.24),0,rng.randf_range(-.28,.28))
	var tilt:=Vector3(rng.randf_range(-.24,.24),0,rng.randf_range(-.25,.25))
	var ring:=PackedVector3Array()
	var tint:=rng.randf_range(.85,1.16)
	var edge:=minf(.34*h,.29*rx)
	for i in 7:
		var a:=rot+i*TAU/7.
		var v:=Vector3(cos(a)*rx,0,sin(a)*rz)*rng.randf_range(.86,1.13)
		var top:=base+Vector3.UP*(h+edge*rng.randf_range(-.43,.58)+v.dot(tilt))+lean
		ring.append(base+v*1.09)
		ring.append(top+v-Vector3.UP*edge*rng.randf_range(.64,1.25))
		ring.append(top+v*rng.randf_range(.66,.86))
	# Share the same outline at overview scale, dropping the bevel and
	# welding adjacent faces. This also avoids an abrupt change of silhouette.
	if distant:
		var top:=distant.point(base+Vector3.UP*h+lean,Color(0,1,tint*1.16))
		for k in 7:
			distant.point(ring[k*3],Color(0,1,tint*.5))
			distant.point(ring[k*3+1],Color(0,1,tint))
		for k in 7:
			var i:=top+1+k*2
			var j:=top+1+((k+1)%7)*2
			distant.quad(i,j,j+1,i+1)
			distant.indices.append_array(PackedInt32Array([i+1,j+1,top]))
	for k in 7:
		var a:=k*3
		var b:=(k+1)%7*3
		var shade:=tint*rng.randf_range(.85,1.06)
		var i:=mesh.point(ring[a],Color(0,1,shade*.5))
		mesh.point(ring[b],Color(0,1,shade*.5))
		mesh.point(ring[b+1],Color(0,1,shade))
		mesh.point(ring[a+1],Color(0,1,shade))
		mesh.quad(i,i+1,i+2,i+3)
		var rim:=Color(0,1,tint*1.22)
		i=mesh.point(ring[a+1],rim)
		mesh.point(ring[b+1],rim)
		mesh.point(ring[b+2],rim)
		mesh.point(ring[a+2],rim)
		mesh.quad(i,i+1,i+2,i+3)
		i=mesh.point(ring[a+2],rim)
		mesh.point(ring[b+2],rim)
		mesh.point(base+Vector3.UP*h+lean,rim)
		mesh.indices.append_array(PackedInt32Array([i,i+1,i+2]))

# Irregular rock faces with separate normals, a sunlit bevel and fractured top.
func _rock(mesh:Surface,base:Vector3,rx:float,rz:float,h:float,tint:float):
	var rot:=rng.randf()*TAU
	var ring:=PackedVector3Array()
	var top:=PackedVector3Array()
	var peak:=base+Vector3(0,h,0)
	for k in 7:
		var angle:=rot+TAU*k/7.
		var v:=Vector3(rx*cos(angle),0,rz*sin(angle))*rng.randf_range(.85,1.16)
		ring.append(v)
		top.append(peak+v*rng.randf_range(.66,.94)-Vector3.UP*rx*rng.randf_range(.05,.32))
	for k in 7:
		var nxt:=(k+1)%7
		var c:=Color(0,1,tint*rng.randf_range(.81,1.19))
		var i:=mesh.point(base+ring[k],Color(0,1,c.b*.42))
		mesh.point(base+ring[nxt],Color(0,1,c.b*.42))
		mesh.point(top[nxt],c)
		mesh.point(top[k],c)
		mesh.quad(i,i+1,i+2,i+3)
		c.b*=1.28
		i=mesh.point(top[k],c)
		mesh.point(top[nxt],c)
		mesh.point(peak,c)
		mesh.indices.append_array(PackedInt32Array([i,i+1,i+2]))

func _channel(start:float,course:Basin.Course):
	var river:=Surface.new()
	var bed:=Surface.new()
	var drops:Array=course.falls if course else basin.falls
	# Every second cross-section meets a bank row exactly. Retain the
	# original sampling of the simulation profile, especially at drops.
	for iz in 129:
		var z:=start+iz*Basin.STEP*.5
		var p:=course.section(z) if course else Vector4(basin.center(z),basin.radius(z,-1.),basin.radius(z,1.),basin.water(z))
		var w:=p.w
		var lake:=course.pool(z) if course else 0.
		var fall:=smoothstep(.18,1.75,(basin.original_water(p.x,z-.1)-basin.original_water(p.x,z+.1))*5.)
		var splash:=0.
		for f in drops:
			splash=maxf(splash,1.-smoothstep(.14,1.24,absf(z-f-.97)))
		for ix in 17:
			var t:=(ix-8)/8.
			var x:=p.x+t*((p.y if t<0. else p.z)+.18)
			var depth:=.85 if not course else .54+(p.y+p.z)*.046+.22*sin(z*.3)+1.45*lake
			var i:=river.point(Vector3(x,w,z),Color(splash,lake,0),Vector2(t,fall))
			bed.point(Vector3(x,w-.32-depth*(1.-absf(t)),z),Color(0,1,rng.randf_range(.67,.87)))
			if ix>0 and iz>0:
				river.quad(i-18,i-17,i,i-1)
				bed.quad(i-18,i-17,i,i-1)
	bed.finish(detail,turf,false).set_instance_shader_parameter("river_bed",true)
	river.finish(detail,stream,false)
	bed.overview(panorama,turf,17,2,8).set_instance_shader_parameter("river_bed",true)
	river.overview(panorama,stream,17,2,8)

func _mist(f:float,course:Basin.Course):
	# Each drop has a fixed phase. Restoring the clock restores the entire spray.
	var rng:=RandomNumberGenerator.new()
	rng.seed=basin.world_seed+int(f*1000.)
	var width:=minf(basin.radius(f,1.),basin.radius(f,-1.))*.86
	if course:
		var p:=course.section(f)
		width=minf(p.y,p.z)*.86
	_fall(f,course,rng)
	var drop:=QuadMesh.new()
	drop.material=spray
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=drop
	batch.instance_count=77
	for i in batch.instance_count:
		var point:=Vector3(rng.randf_range(-width,width),rng.randf_range(-.08,.08),rng.randf_range(-.38,.38))
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),float(i<12)))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.position=Vector3(basin.center(f+.85),basin.water(f+.85)+.05,f+.85)
	if course:
		var p:=course.section(f+.85)
		node.position=Vector3(p.x,p.w+.05,f+.85)
	node.custom_aabb=AABB(Vector3(-width-1.,-2,-2),Vector3(2.*width+2.,5,6))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.add_child(node)

# Each stream leaves the lip at a slightly different speed, follows the
# channel bend and meets the lower pool on a parabolic trajectory.
func _fall(f:float,course:Basin.Course,random:RandomNumberGenerator):
	var mesh:=Surface.new()
	var y0:=course.section(f-.72).w if course else basin.water(f-.72)
	var y1:=course.section(f+.73).w if course else basin.water(f+.73)
	var u:=-.94
	while u<.9:
		var reach:=random.randf_range(1.42,1.87)
		var width:=random.randf_range(.065,.223)
		var phase:=random.randf()
		for j in 13:
			var t:=j/12.
			var z:=f-.69+t*reach
			var p:=course.section(z) if course else Vector4(basin.center(z),basin.radius(z,-1.),basin.radius(z,1.),basin.water(z))
			for side in 2:
				var k:=minf(.966,u+side*width*(1.+t*.23))
				var x:=p.x+k*(p.y if k<0 else p.z)
				var y:=lerpf(y0+.026,y1-.02,t*t)
				var i:=mesh.point(Vector3(x,y,z),Color(phase,0,0),Vector2(side,t))
				if j and side: mesh.quad(i-3,i-2,i,i-1)
		u+=width+random.randf_range(.012,.075)
	mesh.finish(detail,ribbons,false)
