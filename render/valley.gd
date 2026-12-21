extends Node3D

const Basin = preload("res://world/basin.gd")
const GROUND = preload("res://render/land.gdshader")
const RIVER = preload("res://render/river.gdshader")
const Eco=preload("res://simulation/ecosystem.gd")
var basin: Basin
var eco:Eco
var deposits:Dictionary[Vector2i,Array]={}
var clusters:Dictionary[Vector2i,MeshInstance3D]={}
var rng := RandomNumberGenerator.new()
var turf := ShaderMaterial.new()
var stream := ShaderMaterial.new()
var detail:=Node3D.new()
var panorama:=Node3D.new()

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
		coarse.finish(parent,mat,false)
	func finish(parent:Node3D,mat:Material,cast:=true):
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
		var node := MeshInstance3D.new()
		node.mesh=mesh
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
	stream.set_shader_parameter("extent",float(basin.extent))
	turf.set_shader_parameter("span",float(basin.extent*2))
	var courses:=basin.channels.duplicate()
	if basin.version==1: courses.append(null)
	for course in courses:
		for chunk in range(-basin.extent/24,basin.extent/24):
			var start:=chunk*24.
			for side in [-1.,1.]:
				_bank(start,side,course)
			_channel(start,course)
		var drops:Array=course.falls if course else basin.falls
		for f in drops: _mist(f,course)
	for cell in eco.stones:
		var key:=eco.tile(cell)
		if not deposits.has(key): deposits[key]=[]
		deposits[key].append(cell)
	for key in deposits: draw_stones(key)

func set_zoom(zoom:float):
	var far:=zoom>68.
	if panorama.visible==far: return
	detail.visible=not far
	panorama.visible=far
	turf.set_shader_parameter("overview",far)

func draw_stones(key:Vector2i):
	if clusters.has(key):
		clusters[key].queue_free()
		clusters.erase(key)
	var mesh:=Surface.new()
	for c:Vector2i in deposits[key]:
		if not eco.stones.has(c): continue
		rng.seed=basin.world_seed+eco.trails.index(c)
		var size:=eco.stones[c]
		var p:=Vector3(c.x,basin.height(c.x,c.y)-size*.44,c.y)
		_rock(mesh,p,size,size*.85,size*rng.randf_range(.85,1.35),1.)
	if not mesh.points.is_empty():
		clusters[key]=mesh.finish(detail,turf)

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
			var y := basin.land(x,z,d,s)
			var tint:=basin.moisture(x,z)
			var cliff:=0.
			if course:
				var id:=basin.index(roundi(x),roundi(z))
				cliff=smoothstep(.98,2.42,basin.slope[id])
				tint=clampf(.77-tint*.63+.23*basin.noise.get_noise_2d(x*.14,z*.14)+.15*cliff,.07,.94)
			# The first generator has curved outer banks. Reuse its existing UVs
			# to store the distance to the actual final vertex of that row.
			var uv:=Vector2.ZERO if course else Vector2((count-1)*.5+(count-1-38)*1.22-d,1.)
			var i := ground.point(Vector3(x,y,z),Color(tint,cliff,1),uv)
			if ix>0 and iz>0:
				ground.quad(i-count-1,i-count,i,i-1,s<0)
			if ix==0:
				var bottom := basin.water_at(x,z)-1.32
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
		var h := basin.height(x+s*.08,zz)
		var w := basin.water_at(x,zz)
		if course and h-w<.45 and rng.randf()<.87:
			zz+=rng.randf_range(.85,2.)
			continue
		var width := rng.randf_range(.47,1.18)
		if course and h-w<.45: width*=.47
		_rock(wall,Vector3(x+s*.14,w-.65,zz),width*.69,width,h-w+.63,rng.randf_range(.7,1.28))
		if rng.randf()<.36:
			_rock(wall,Vector3(x-s*width*.72,w-.34,zz),width*.47,width*.54,rng.randf_range(.4,.91),.85)
		zz+=width*1.18
	wall.finish(detail,turf)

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
	for iz in 193:
		var z:=start+iz*.125
		var p:=course.section(z) if course else Vector4(basin.center(z),basin.radius(z,-1.),basin.radius(z,1.),basin.water(z))
		var w:=p.w
		var lake:=course.pool(z) if course else 0.
		var fall:=smoothstep(.18,1.75,(basin.water_at(p.x,z-.1)-basin.water_at(p.x,z+.1))*5.)
		var splash:=0.
		for f in drops:
			splash=maxf(splash,1.-smoothstep(.18,1.48,absf(z-f-.78)))
		for ix in 25:
			var t:=(ix-12)/12.
			var x:=p.x+t*((p.y if t<0. else p.z)+.18)
			var depth:=.85 if not course else .54+(p.y+p.z)*.046+.22*sin(z*.3)+1.45*lake
			var i:=river.point(Vector3(x,w,z),Color(splash,lake,0),Vector2(t,fall))
			bed.point(Vector3(x,w-.32-depth*(1.-absf(t)),z),Color(0,1,rng.randf_range(.45,1.13)))
			if ix>0 and iz>0:
				river.quad(i-26,i-25,i,i-1)
				bed.quad(i-26,i-25,i,i-1)
	bed.finish(detail,turf,false)
	river.finish(detail,stream,false)
	bed.overview(panorama,turf,25,4,12)
	river.overview(panorama,stream,25,4,12)

func _mist(f:float,course:Basin.Course):
	# Each drop has a fixed phase. Restoring the clock restores the entire spray.
	var rng:=RandomNumberGenerator.new()
	rng.seed=basin.world_seed+int(f*1000.)
	var width:=minf(basin.radius(f,1.),basin.radius(f,-1.))*.86
	if course:
		var p:=course.section(f)
		width=minf(p.y,p.z)*.86
	var drop:=BoxMesh.new()
	drop.size=Vector3(.075,.095,.075)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://render/spray.gdshader")
	drop.material=mat
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=drop
	batch.instance_count=145
	for i in batch.instance_count:
		var point:=Vector3(rng.randf_range(-width,width),rng.randf_range(-.08,.08),rng.randf_range(-.38,.38))
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.position=Vector3(basin.center(f+.85),basin.water(f+.85)+.05,f+.85)
	if course:
		var p:=course.section(f+.85)
		node.position=Vector3(p.x,p.w+.05,f+.85)
	node.custom_aabb=AABB(Vector3(-width-1.,-2,-2),Vector3(2.*width+2.,5,6))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.add_child(node)
