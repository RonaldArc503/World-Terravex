extends Node3D

const Sim=preload("res://simulation/walkers.gd")
const Flame=preload("res://render/hearth.gdshader")
const Craft=preload("res://render/village_art.gd")
const Bridge=preload("res://render/bridge.gd")
const POOL:=6
var lights:Array[OmniLight3D]=[]
var lamps:Dictionary[Vector2i,MeshInstance3D]={}
var stages:Dictionary[int,Vector4i]={}
var lamps_dirty:=false
var ash_revision:=-1
var blaze:MultiMeshInstance3D
var torches:MultiMeshInstance3D
var burning:MultiMeshInstance3D
var rooftops:MultiMeshInstance3D
var bridge_fire:MultiMeshInstance3D
var bridge_sources:Array[Vector3]=[]
var bridge_revision:=-1
var torch_mesh:ArrayMesh
var revision:=-1
var damage_revision:=-1
var roster_revision:=-1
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
	bridge_fire=_batch(Vector2(4.,6.5),preload("res://render/bridge_fire.gdshader"))
	# Draw the smoke above the translucent sea, waterfalls and spray.
	bridge_fire.multimesh.mesh.surface_get_material(0).render_priority=3
	bridge_fire.extra_cull_margin=4.
	torches=_batch(Vector2(.82,1.28),Flame)
	var art:=Craft.new()
	art.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	art._pole(Vector3.DOWN*.15,Vector3.UP*1.6,.063,art.WOOD[1])
	art._pole(Vector3.DOWN*.15,Vector3.UP*.24,.17,art.STONE[0],8)
	art._pole(Vector3.UP*1.44,Vector3.UP*1.66,.135,Color("38252a"),8)
	art._pole(Vector3.UP*1.46,Vector3.UP*1.5,.149,art.CORD,8)
	torch_mesh=art.st.commit()

func _lamp(t,c:Vector2i,standing:bool):
	if not standing:
		if lamps.has(c):
			lamps[c].queue_free()
			lamps.erase(c)
			lamps_dirty=true
		return
	if lamps.has(c) or not t.nav.walkable(c): return
	var post:=MeshInstance3D.new()
	post.mesh=torch_mesh
	post.position=t.point(c)+Vector3(.38,0.,.36)
	post.material_override=get_parent().material
	post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps[c]=post
	lamps_dirty=true
	add_child(post)

func _streets(sim:Sim):
	for t in sim.routes.towns:
		var era:=t.tech.era()
		var active:=not t.living.is_empty()
		var plaza:=active and not t.eco.ash.has(t.site.store)
		var state:=Vector4i(t.completed,t.mill.completed,era,t.damage.revision*4+int(active)*2+int(plaza))
		if stages.get(t.number)==state or t.huts.is_empty(): continue
		stages[t.number]=state
		if era<1: continue
		_lamp(t,t.site.store,plaza)
		for i in t.huts.size():
			var h:=t.huts[i]
			if h.stage!=4 or h.kind==t.SHELTER: continue
			if era==3 or (era==2 and (h.kind!=t.HOUSE or i%2==0)): _lamp(t,h.door,active and not t.damage.leveled(t.Damage.HOUSE,i))
		for i in t.mill.completed: _lamp(t,t.mill.door(i),active and not t.damage.leveled(t.Damage.MILL,i))
	var mm:=torches.multimesh
	if not lamps_dirty: return
	lamps_dirty=false
	mm.instance_count=lamps.size()
	var i:=0
	for lamp in lamps.values():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,lamp.position+Vector3.UP*2.19))
		i+=1

func _woodland(sim:Sim,clock:float):
	var mm:=blaze.multimesh
	var spots:Array[Vector3]=[]
	var sizes:=PackedFloat32Array()
	var ends:Dictionary[int,float]={}
	for c in sim.wild.fires:
		if sim.wild.ground.has(c):
			ends[spots.size()]=clock+(sim.wild.ground[c]-sim.tick)*Sim.STEP
			spots.append(Vector3(c.x,sim.map.height(c.x,c.y),c.y))
			sizes.append(.67)
			continue
		var tree:Sim.Ecosystem.Plant=sim.eco.trees.get(c)
		if not tree: continue
		spots.append(tree.point)
		sizes.append(clampf(tree.height()*.38+.33,.4,1.79))
	if mm.instance_count<spots.size(): mm.instance_count=maxi(8,spots.size()*2)
	mm.visible_instance_count=spots.size()
	for i in spots.size():
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,spots[i]))
		mm.set_instance_custom_data(i,Color(sizes[i],ends.get(i,0.),0.))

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

func _breaches(sim:Sim) -> bool:
	var stamp:=0
	for t in sim.routes.towns:
		var work:=t.crossing
		if work.gaps.is_empty(): continue
		stamp=hash(Vector4i(stamp,t.number,work.revision,work.seaway.revision if work.seaway else -1))
	if stamp==bridge_revision: return false
	bridge_revision=stamp
	bridge_sources.clear()
	for t in sim.routes.towns:
		var work:=t.crossing
		for i:int in work.gaps:
			if work.gaps[i]<=0: continue
			for j:int in [i-1,i+1]:
				# Only charred ends of surviving boards can burn. A string
				# of missing sections should leave clear water in the middle.
				if j<0 or j>work.length() or not work.solid(j): continue
				var board:=Bridge.surface_point(t,j)
				var edge:=board.lerp(Bridge.surface_point(t,i),.09)
				bridge_sources.append(edge+Vector3.UP*.84)
	var mm:=bridge_fire.multimesh
	if mm.instance_count<bridge_sources.size(): mm.instance_count=bridge_sources.size()*2
	for i in bridge_sources.size():
		var base:=bridge_sources[i]-Vector3.UP*.99
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,base))
		mm.set_instance_custom_data(i,Color(posmod(hash(base),1000)*.017,0.,0.))
	mm.visible_instance_count=bridge_sources.size()
	return true

func sync(game):
	var sim:Sim=game.sim
	var dark:float=1.-smoothstep(.035,.47,.5+.5*cos(game.hour))
	var focus:Vector3=game.focus
	var changed:bool=revision!=sim.wild.revision
	if changed:
		revision=sim.wild.revision
		_woodland(sim,game.visual_time)
	if _breaches(sim): changed=true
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
	if damage_revision!=damage or roster_revision!=sim.routes.roster_revision or ash_revision!=sim.powers.revision or changed or last_tick!=sim.tick or night!=torches.visible or focus.distance_squared_to(look)>.36:
		roster_revision=sim.routes.roster_revision
		ash_revision=sim.powers.revision
		damage_revision=damage
		_streets(sim)
		last_tick=sim.tick
		night=torches.visible
		look=focus
		candidates.clear()
		for edge in bridge_sources:
			if edge.distance_squared_to(focus)<1600.: candidates.append(edge)
		if night:
			for lamp in lamps.values():
				if lamp.position.distance_squared_to(focus)<900.: candidates.append(lamp.position+Vector3.UP*1.86)
			for t in sim.routes.towns:
				if not t.living.is_empty() and t.culture.fire!=t.Site.NONE and t.damage.available(t.Damage.HEARTH): candidates.append(t.point(t.culture.fire)+Vector3.UP*1.15)
		var plumes:Array[Vector3]=[]
		for t in sim.routes.towns:
			if t.living.is_empty(): continue
			for k in t.damage.sites:
				if t.damage.sites[k].fire>0:
					var pt:=t.damage.point(t,k)+Vector3.UP*2.4
					if pt.distance_squared_to(focus)<900.: candidates.append(pt)
					if k.x==t.Damage.HOUSE:
						plumes.append(pt+Vector3(.52,.35,.25))
						plumes.append(pt+Vector3(-.51,.75,-.25))
					else: plumes.append(pt-Vector3.UP*1.84)
		var mm:=rooftops.multimesh
		if mm.instance_count<plumes.size(): mm.instance_count=plumes.size()*2
		for j in plumes.size():
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,plumes[j]))
			mm.set_instance_custom_data(j,Color(1.16 if j%2 else 1.4,0.,0.))
		mm.visible_instance_count=plumes.size()
		for c in sim.wild.fires:
			if sim.wild.ground.has(c):
				var source:=Vector3(c.x,sim.map.height(c.x,c.y)+.9,c.y)
				if source.distance_squared_to(focus)<900.: candidates.append(source)
			elif sim.eco.trees.has(c):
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
		light.light_energy=(.88+dark*2.23)*(.98+.08*sin(game.visual_time*10.+light.position.x))
		if bridge_sources.has(light.position): light.light_energy*=2.35
