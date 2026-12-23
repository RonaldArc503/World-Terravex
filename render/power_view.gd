extends Node3D

const Powers=preload("res://simulation/cataclysms.gd")
const PROPS={5:preload("res://render/powers/zar.glb"),6:preload("res://render/powers/nuclear.glb"),7:preload("res://render/powers/eclipse.glb")}
var scorch:ImageTexture
var revision:=-1
var terrain_image:Image
var last_growth:=-1
var stumps:MultiMesh
var burnt:={}
var strength_cache:Dictionary[Vector2i,float]={}
var cooling:Array[Vector2i]=[]
var cooled:=0
const COOLING_BATCH:=1024
var sequences:=[]
var spare:=[]
var after:=preload("res://render/aftermath.gd").new()
var screen:=ColorRect.new()
var shake:=Vector2.ZERO
var priority:=0.
var clouds:SphereMesh
var vapour:=QuadMesh.new()
var blast:=preload("res://render/powers/pixel_blast.gd").new()
var shock:=PlaneMesh.new()
var wave_ground:ImageTexture
var wave:TorusMesh
var used:=0
var batch:MultiMesh

func _ready():
	add_child(after)
	var layer:=CanvasLayer.new()
	layer.layer=-2
	add_child(layer)
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.material=ShaderMaterial.new()
	screen.material.shader=preload("res://render/powers/pressure.gdshader")
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.hide()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://render/powers/embers.gdshader")
	vapour.material=ShaderMaterial.new()
	vapour.material.shader=preload("res://render/powers/plume.gdshader")
	vapour.size=Vector2(2.,2.)
	shock.material=ShaderMaterial.new()
	shock.material.shader=preload("res://render/powers/blast_wave.gdshader")
	clouds=SphereMesh.new()
	clouds.radius=1.
	clouds.height=2.
	clouds.radial_segments=9
	clouds.rings=5
	clouds.material=material
	var timber:=BoxMesh.new()
	timber.material=material
	stumps=_batch(self,timber,1536)
	wave=TorusMesh.new()
	wave.inner_radius=.991
	wave.outer_radius=1.
	wave.rings=80
	wave.ring_segments=6
	wave.material=material

# Recover the original front from the existing save. Lifetime contains a
# per-cell delay. In the overlap of the two duration ranges the smaller
# fronts lose 39/45 ticks per metre, the large ones at most 23.
static func _strength(ash:Dictionary,c:Vector2i,mark:Vector3i) -> float:
	var base:=Powers.soil_duration(c,mark)
	var large:=base>Powers.SHORT_LIFE
	if not large and base>=int(Powers.LONG_LIFE*(1.-Powers.GRADIENT)):
		large=true
		for offset:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var cell:=c+offset
			if not ash.has(cell): continue
			var diff:=absi(Powers.soil_duration(cell,ash[cell])-base)
			if diff>=26 and diff<=47:
				large=false
				break
	var life:=Powers.LONG_LIFE if large else Powers.SHORT_LIFE
	return clampf(1.-(1.-float(base)/life)/Powers.GRADIENT,0.,1.)

func _soil(game):
	var sim:Powers.Sim=game.sim
	if revision==sim.powers.revision and cooling.is_empty() and last_growth==sim.powers.regrowth: return
	revision=sim.powers.revision
	var half:=sim.map.extent
	if sim.eco.ash.is_empty():
		last_growth=sim.powers.regrowth
		cooling.clear()
		strength_cache.clear()
		sim.powers.new_ash.clear()
		if not scorch: return
		terrain_image.fill(Color.BLACK)
		scorch.update(terrain_image)
		burnt.clear()
		stumps.visible_instance_count=0
		return
	var cells:Array[Vector2i]=sim.powers.new_ash
	if not terrain_image:
		terrain_image=Image.create(half*2,half*2,false,Image.FORMAT_RG8)
		# A restored game has no queue of recent impacts.
		cells.assign(sim.eco.ash.keys())
		last_growth=sim.powers.regrowth
	for cell in cells: strength_cache.erase(cell)
	# New impacts always render immediately. Spread the slow cooling of old
	# ash over several frames instead of redrawing 18,605 cells in one frame.
	if last_growth!=sim.powers.regrowth and cooling.is_empty():
		last_growth=sim.powers.regrowth
		cooling.assign(strength_cache.keys())
		cooled=0
		cells.append_array(burnt.keys())
		burnt.clear()
		stumps.visible_instance_count=0
	if not cooling.is_empty():
		var end:=mini(cooled+COOLING_BATCH,cooling.size())
		cells.append_array(cooling.slice(cooled,end))
		cooled=end
		if end==cooling.size(): cooling.clear()
	for c:Vector2i in cells:
		if not sim.eco.ash.has(c):
			strength_cache.erase(c)
			terrain_image.set_pixel(c.x+half,c.y+half,Color.BLACK)
			continue
		var mark:Vector3i=sim.eco.ash[c]
		var heat:=clampf(float(mark.y-sim.tick)/float(mark.y-mark.x),0.,1.)
		if not strength_cache.has(c):
			strength_cache[c]=_strength(sim.eco.ash,c,mark)
		terrain_image.set_pixel(c.x+half,c.y+half,Color(heat,strength_cache[c],0))
		if mark.z==0 or heat<.25 or sim.map.craters.depth.has(c): continue
		var key:=posmod(hash(c),997)
		if key%(27 if not sim.map.craters.centers.is_empty() else 10)!=0 or burnt.has(c): continue
		var k:=stumps.visible_instance_count
		if k+2>stumps.instance_count: continue
		burnt[c]=true
		var base:=Vector3(c.x,sim.nav.heights[sim.nav.index(c)],c.y)
		var h:=(.56+float(key%13)*.083)*smoothstep(.25,.54,heat)
		var angle:=float(key)*.47
		var pose:=Basis(Vector3.UP,angle)*Basis(Vector3.BACK,1.42 if key%3 else .19)
		var size:=Vector3(.19,h,.22)*minf(1.,h*3.)
		var middle:=base+pose.y*h*.43+Vector3.UP*.08
		stumps.set_instance_transform(k,Transform3D(pose*Basis.from_scale(size),middle))
		var fork:=pose*Basis(Vector3.BACK,-.91)
		stumps.set_instance_transform(k+1,Transform3D(fork*Basis.from_scale(size*.53),middle+fork.y*h*.21))
		stumps.set_instance_color(k,Color(.067,.046,.032,0))
		stumps.set_instance_color(k+1,Color(.104,.076,.059,0))
		stumps.visible_instance_count=k+2
	sim.powers.new_ash.clear()
	if not scorch:
		scorch=ImageTexture.create_from_image(terrain_image)
		game.terrain.turf.set_shader_parameter("burn_map",scorch)
		game.forest.bind_scorch(scorch)
	else: scorch.update(terrain_image)

func _batch(node:Node3D,mesh:Mesh,count:int) -> MultiMesh:
	var layer:=MultiMeshInstance3D.new()
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(layer)
	var pool:=MultiMesh.new()
	pool.mesh=mesh
	pool.use_custom_data=mesh==vapour or mesh==shock
	pool.use_colors=not pool.use_custom_data
	pool.transform_format=MultiMesh.TRANSFORM_3D
	pool.instance_count=count
	pool.visible_instance_count=0
	layer.multimesh=pool
	return pool

func _spawn(game,e:Dictionary) -> Dictionary:
	var seq:Dictionary={}
	for i in spare.size():
		if spare[i].kind==e.kind:
			seq=spare.pop_at(i)
			break
	if seq.is_empty():
		var node:=Node3D.new()
		add_child(node)
		var prop:Node3D
		if PROPS.has(e.kind):
			prop=PROPS[e.kind].instantiate()
			node.add_child(prop)
			for child in prop.get_children():
				if child is MeshInstance3D: child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shadow:=MeshInstance3D.new()
		shadow.mesh=PlaneMesh.new()
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadow.material_override=ShaderMaterial.new()
		shadow.material_override.shader=preload("res://render/powers/shadow.gdshader")
		node.add_child(shadow)
		var bomb:bool=e.kind in [Powers.TSAR,Powers.NUCLEAR]
		seq={"root":node,"model":prop,"dots":_batch(node,clouds,24 if bomb else 424),
			"rings":_batch(node,shock,2 if e.kind==Powers.TSAR else 1) if bomb else _batch(node,wave,10),"shadow":shadow,"kind":e.kind}
		if bomb: seq.fog=_batch(node,vapour,blast.LIMIT)
	seq.event=e
	var c:Vector2i=e.cell
	seq.root.position=Vector3(c.x,e.get("origin_y",game.sim.map.height(c.x,c.y))+.18,c.y)
	seq.extent=game.sim.map.extent
	shock.material.set_shader_parameter("map_extent",float(seq.extent))
	# A flat ring cast at river height would disappear behind both banks.
	# Upload the seed's height field only when the large wave is first used.
	if e.kind==Powers.TSAR and not wave_ground:
		var m=game.sim.map
		var image:=Image.create_from_data(m.stride,m.stride,false,Image.FORMAT_RF,m.elevation.to_byte_array())
		wave_ground=ImageTexture.create_from_image(image)
		shock.subdivide_width=79
		shock.subdivide_depth=79
		shock.material.set_shader_parameter("terrain_height",wave_ground)
	seq.root.show()
	seq.shadow.hide()
	seq.rings.visible_instance_count=0
	seq.flight=game.camera.basis.x
	seq.zoom=clampf(game.zoom,12.,96.)
	return seq

func _pulse(game,seq:Dictionary,t:float):
	var world:bool=seq.kind==Powers.ECLIPSE
	var size:Vector2=game.get_viewport().get_visible_rect().size
	var at:Vector2=Vector2(.5,.5) if world else game.camera.unproject_position(seq.root.position)/size
	var weight:=1. if world else 1.-smoothstep(.29,1.14,at.distance_to(Vector2(.5,.5)))
	if weight<=0. or t<0.: return
	var zar:bool=seq.kind==Powers.TSAR
	var amp:float=weight*(.21 if zar else .085)*exp(-3.6*t)*minf(1.,game.zoom/28.)
	if not world and t<1.43:
		shake+=Vector2(sin(t*72.+2.),sin(t*97.+1.7))*amp
	var pulse:=weight*(1.-smoothstep(.02,.46 if world else .19,t))
	if not world: pulse=roundf(pulse*4.)*.25
	if pulse<=priority: return
	priority=pulse
	screen.show()
	var mat:=screen.material as ShaderMaterial
	mat.set_shader_parameter("flash",pulse*(.88 if world else (.29 if zar else .2)))
	mat.set_shader_parameter("tint",Vector3(.63,1.,1.) if world else Vector3(1.,.82,.42))

func sync(game,delta:float):
	var powers=game.sim.powers
	priority=0.
	screen.hide()
	shake=Vector2.ZERO
	game.camera.h_offset=0.
	game.camera.v_offset=0.
	for e in powers.events:
		if e.time<0. and e.kind in [5,6] and not sequences.any(func(s):return is_same(s.event,e)):
			game.soundscape.power_cue(e.kind,e.cell,true,Powers.WINDUP[e.kind]+e.time)
		if e.time<0. and e.time+delta>=0.: game.soundscape.power_cue(e.kind,e.cell)
	var result:String=powers.update(game.sim,delta)
	game.terrain.sync_impacts(powers,game.forest)
	if result!="": game.guide.notify(result)
	_soil(game)
	after.sync(game,delta)
	for i in range(sequences.size()-1,-1,-1):
		var old:Dictionary=sequences[i]
		if powers.events.any(func(e):return is_same(old.event,e)): continue
		sequences.remove_at(i)
		old.root.hide()
		old.event=null
		if spare.size()<6: spare.append(old)
		else: old.root.queue_free()
	for e in powers.events:
		var seq:Dictionary={}
		for s in sequences:
			if is_same(s.event,e):
				seq=s
				break
		if seq.is_empty():
			seq=_spawn(game,e)
			sequences.append(seq)
		var t:float=e.time
		var r:float=Powers.radius_of(e)
		var near:bool=seq.root.position.distance_to(game.focus)<game.zoom*1.55+r
		seq.root.visible=near or e.kind==Powers.ECLIPSE
		if not seq.root.visible: continue
		batch=seq.dots
		used=0
		match e.kind:
			Powers.VOID: _void(seq,t,r)
			Powers.ECLIPSE:
				_pulse(game,seq,t)
				_snap(game,seq,t,game.zoom*.53)
			_:
				_pulse(game,seq,Powers.blast_time(seq.kind,t))
				_blast(game,seq,t,r)
		batch.visible_instance_count=used
	game.camera.h_offset=clampf(shake.x,-.25,.25)
	game.camera.v_offset=clampf(shake.y,-.25,.25)

func _dot(at:Vector3,r:float,tint:Color,shape:=Vector3.ONE):
	if r<.008 or used>=batch.instance_count: return
	batch.set_instance_transform(used,Transform3D(Basis.from_scale(shape*r),at))
	batch.set_instance_color(used,tint)
	used+=1

func _ring(seq,index:int,at:Vector3,r:float,tint:Color,tilt:=0.):
	var pool:MultiMesh=seq.rings
	pool.set_instance_transform(index,Transform3D(Basis(Vector3.RIGHT,tilt).scaled(Vector3.ONE*maxf(.001,r)),at))
	pool.set_instance_color(index,tint)
	pool.visible_instance_count=index+1

func _drop(game,seq,t:float,zar:bool):
	var model:Node3D=seq.model
	var f:=clampf(1.+t/2.1,0.,1.)
	var fall:=f*(.22+.78*f)
	# 24 ten-centimetre steps in Blender. Both silhouettes stay smaller
	# than a two-tile shelter at any zoom.
	var size:=.73 if zar else .55
	var pitch:=.015+smoothstep(0.,1.,f)*.53
	var tail:Vector3=-seq.flight*cos(pitch)+Vector3.UP*sin(pitch)
	var normal:=tail.cross(Vector3.UP).normalized()
	model.basis=Basis(normal,tail,normal.cross(tail))*size
	var height:float=minf(seq.zoom*.49,18.)
	var path:Vector3=-seq.flight*height*.35+Vector3.UP*height
	model.position=path*(1.-fall)+Vector3.UP*(.43+.65*sin(pitch))*size
	var shadow:MeshInstance3D=seq.shadow
	shadow.show()
	var at:Vector3=seq.root.position+model.position
	var edge:float=game.sim.map.extent-.1
	var floor_y:float=game.sim.map.height(clampf(at.x,-edge,edge),clampf(at.z,-edge,edge))
	shadow.position=Vector3(model.position.x,floor_y-seq.root.position.y+.17,model.position.z)
	shadow.basis=Basis(Vector3.UP,atan2(-seq.flight.z,seq.flight.x))*Basis.from_scale(Vector3(1.9,1.,.97)*size*(1.42-.58*fall))
	shadow.material_override.set_shader_parameter("strength",.21+.57*fall)
	for i in 23:
		var v:=fposmod(i*.618+f*3.2,1.)
		var dir:=normal*cos(i*2.4)+normal.cross(tail)*sin(i*2.4)
		var dust:Vector3=model.position+tail*(.61+v*.63)*size+dir*size*(.52+.36*v)+path*v*(.053+.149*f)
		_dot(dust,size*.068*(1.-v),Color(.85,.84,.69,1.),Vector3(.74,2.2,.74))

func _blast(game,seq,t:float,r:float):
	seq.model.visible=t<0.
	seq.shadow.visible=t<0.
	if t<0.:
		seq.fog.visible_instance_count=0
		_drop(game,seq,t,seq.kind==Powers.TSAR)
		return
	blast.draw(seq,game.camera.basis,t,r,game.zoom>68. or sequences.size()>=3)

func _void(seq,t:float,r:float):
	var center:=Vector3.UP*3.2
	var grow:=smoothstep(-1.3,-.37,t)*(1.-smoothstep(1.12,2.31,t))
	var core:=r*.29*grow
	var tilt:=-.48
	var axis:=Basis(Vector3.RIGHT,tilt)
	var gold:=Color(1.,.58,.08,1)
	var ice:=Color(.48,.31,1.,1)
	seq.rings.visible_instance_count=0
	if grow>0.:
		_dot(center,core,Color(.002,.001,.009,1))
		for i in 5:
			_ring(seq,i,center,core*(1.06+.19*i),Color(1.,.98,.88,1).lerp(ice,i*.24),tilt)
		_ring(seq,5,center,core*1.018,gold,1.32)
	for i in (148 if sequences.size()>=3 else 320): # dust caught in the accretion disk
		var f:=fposmod(i*.618-t*.56,1.)
		var a:=i*2.4+8.*t-5.*f
		var dir:=axis*Vector3(cos(a),.04*sin(i*9.),sin(a))
		var tint:=gold.lerp(ice,f) if i%3 else Color(1.,.95,.86,1)
		_dot(center+dir*(core*(1.04+f*f*3.)),grow*(.05+.105*(1.-f)),tint)
	for i in 70:
		var a:=i*2.4
		var f:=maxf(0.,1.-(t+1.3)*(.52+.012*(i%31)))
		_dot(center+Vector3(cos(a+t*4.),-.21,sin(a+t*4.))*r*f,.23*f,Color(.32,.18,.14,0))

func _snap(game,seq,t:float,r:float):
	var model:Node3D=seq.model
	model.visible=t<.64
	var flick:=smoothstep(-.12,.035,t)
	seq.root.position=game.focus+game.camera.basis.z*8.
	var charge:=smoothstep(-1.85,-.05,t)
	var scale:float=(1.-smoothstep(.08,.64,t))*game.zoom*.126
	model.position=game.camera.basis.y*(charge*.14-.04)*game.zoom
	model.basis=game.camera.basis*Basis(Vector3.BACK,.15-.41*flick)*maxf(.001,scale)
	for child in model.get_children():
		if child.name in ["Dedo1","Punta1"]:
			child.rotation.z=-.84*flick
			child.position.y=(.72 if child.name=="Dedo1" else 1.08)-.55*flick
		elif child.name in ["Pulgar","Yema"]: child.position.x=(-.69 if child.name=="Pulgar" else -.54)-flick*.31
	if t<0.:
		for j in 87:
			var theta:=j*2.4+t*5.1
			var q:=fposmod(j*.718-t*.93,1.)
			var dust:Vector3=game.camera.basis*Vector3(cos(theta),sin(theta),.08)*scale*(.19+q*2.3)
			_dot(model.position+dust,scale*.038*charge,Color(.28,1.,1.,1.) if j%3 else Color(1.,.5,.08,1.))
		_dot(model.position+game.camera.basis.z*scale*.55,scale*.21*charge,Color(.22,1.,1.,1.))
		return
	var glow:=Color(.22,1.,1.,1)
	var gold:=Color(1.,.6,.08,1)
	_dot(model.position+Vector3.UP*2.,2.9*(1.-smoothstep(0.,.41,t)),Color.WHITE)
	seq.rings.visible_instance_count=0
	if t<.92: _ring(seq,0,Vector3.UP*.75,r*smoothstep(0.,.92,t),glow)
	for i in 126:
		var dist:=sqrt(float((i*73)%337)/337.)
		var f:=clampf((t-.67*dist)*(.29+(i%8)*.032),0.,1.)
		var a:=i*2.4+.38*f
		var pos:=Vector3(cos(a)*r*dist,f*(8.+i%11),sin(a)*r*dist)
		_dot(pos,.168*sin(PI*f),glow if i%3 else gold,Vector3(1.,1.65,1.))
