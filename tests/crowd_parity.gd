extends "res://tests/toolbar_scene.gd"

# Run with a rendering driver after tests/kingdom_fixture.gd. Both paths
# share the same world and sprite cache, but not their pose/position history.
const Batch=preload("res://render/civilian_batch.gd")
const Sectors=preload("res://render/resident_sectors.gd")
const FIXTURE="res://build/lab/kingdom_load/islas4000.bin"
const EPS:=.00003
var reference:=Batch.new()
var accelerated:=Batch.new()
var snapshots:=[[],[]]
var frames:=0
var instances:=0
var moving:=0
var resting:=0

func _publish(batch:Batch,native:bool,blend:float):
	Batch.native_enabled=native
	var sectors:Array=snapshots[int(native)]
	batch.interpolate(blend)
	for i in game.camps.size():
		var camp:Scene.Camp=game.camps[i]
		camp.crowd=batch
		camp.screen_camera=game.camera
		camp.set_far(game.zoom>68.)
		if sectors.size()<=i: sectors.append(Sectors.Snapshot.new())
		camp.sectors=sectors[i]
		if i==0: camp.battle.formation.begin(camp,game.sim.routes)
		camp.sync(blend,game.camera.basis.x,game.sim.routes.campaign.defenders)
		sectors[i]=camp.sectors
	batch.finish()

func _same_buffer(a:PackedFloat32Array,b:PackedFloat32Array,n:int,label:String):
	if a.size()<n*16 or b.size()<n*16:
		check(false,label+" · faltan datos de instancias")
		return
	for i in n*16:
		if not is_finite(a[i]) or not is_finite(b[i]) or absf(a[i]-b[i])>EPS:
			check(false,"%s · instancia %d, canal %d · %.8f / %.8f"%[label,i/16,i%16,a[i],b[i]])
			return

func _compare(label:String):
	var seen:={}
	for texture:Texture2D in reference.groups:
		var a:=reference.groups[texture]
		var n:=a.batch.visible_instance_count
		if n<=0: continue
		if not accelerated.groups.has(texture):
			check(false,label+" · falta una pose visible")
			return
		var b:=accelerated.groups[texture]
		var mat:=b.node.material_override as ShaderMaterial
		check(mat.get_shader_parameter("atlas")==texture,label+" · textura de la pose")
		if n!=b.batch.visible_instance_count or a.ids.slice(0,n)!=b.ids.slice(0,n):
			check(false,label+" · cambió la lista de habitantes por pose")
			return
		_same_buffer(a.data,b.data,n,label+" · transformaciones y canales")
		_same_buffer(a.batch.buffer,b.batch.buffer,n,label+" · MultiMesh")
		for j in n:
			var id:=a.ids[j]
			if seen.has(id) or not reference.centers.has(id) or not accelerated.centers.has(id):
				check(false,label+" · selección ausente o duplicada para "+str(id))
				return
			seen[id]=true
			if absf(a.data[j*16+12])==1.: moving+=1
			else: resting+=1
	var count:=0
	for group:Batch.Group in accelerated.groups.values(): count+=maxi(0,group.batch.visible_instance_count)
	check(count==seen.size() and count==reference.centers.size() and count==accelerated.centers.size(),label+" · cantidad de instancias activas")
	# Also test picking between full view publications, while the shader
	# interpolates from its baked position to the end of the segment.
	reference.interpolate(.625)
	accelerated.interpolate(.625)
	for id:int in seen:
		var p:=game.sim.town.people[id]
		if (reference.observed[id]!=accelerated.observed[id]
			or reference.centers[id].distance_to(accelerated.centers[id])>EPS
			or reference.endpoints[id].distance_to(accelerated.endpoints[id])>EPS
			or reference.segments[id].distance_to(accelerated.segments[id])>EPS
			or reference.center(p).distance_to(accelerated.center(p))>EPS):
			check(false,label+" · posición o selección interpolada de "+str(id))
			return
	instances+=count
	frames+=1
	print(label," · ",count," visibles · paso ",game.sim.tick)

func _sample(label:String,steps:int,focus:Vector3,zoom:float,yaw:float,blend:float):
	for i in steps: game.sim.advance()
	game.focus=focus
	game.zoom=zoom
	game.target_zoom=zoom
	game.yaw=yaw
	game._view(0.)
	_publish(reference,false,blend)
	_publish(accelerated,true,blend)
	_compare(label)

func _run():
	var f:=FileAccess.open(FIXTURE,FileAccess.READ)
	if not f:
		push_error("Primero ejecuta tests/kingdom_fixture.gd")
		quit(2)
		return
	var sim:=States.restore(f.get_var())
	f.close()
	if not sim or sim.routes.towns.size()!=2 or sim.routes.total()!=8000:
		push_error("El escenario requiere dos reinos con 8.000 humanos en total")
		quit(2)
		return
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/kingdom_load/parity-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.paused=true
	game.set_process(false)
	for i in 5: await frame(.016)
	game._generate(sim,States.capture_view(game))
	game.saves.enabled=false
	game._free_camera()
	game.paused=true
	game.camp_view=true
	reference.enabled=true
	accelerated.enabled=true
	var first:=sim.town.point(sim.town.site.store)
	var other:Town=sim.routes.towns[1]
	var second:=other.point(other.site.store)
	_sample("Plaza",0,first,51.,.34,0.)
	var initial:=reference.centers.size()
	_sample("Acercamiento en pausa",0,first+Vector3(12,0,5),19.,.72,.4)
	check(initial>reference.centers.size() and not reference.centers.is_empty(),"El encuadre cambió la selección")
	_sample("Giro",1,first,46.,1.2,1.)
	_sample("Dos pasos",2,first,46.,1.2,0.)
	_sample("Tres pasos",3,first,46.,1.2,0.)
	_sample("Vista lejana",0,first,75.,.34,1.)
	check(reference.centers.is_empty(),"Se ocultó la multitud a distancia")
	_sample("Segunda isla",1,second,51.,.34,.4)
	_sample("Regreso",3,first,51.,.34,0.)
	# In a disposable view put multiple ages and jobs at the exact same
	# mill door, including one individually rendered guard and a sleeper.
	# Both paths must assign identical standing offsets to the neighbours.
	var roles:=[Town.IDLE,Town.GRIND,Town.TRAIN,Town.BAKE,Town.DRINK,Town.REST,Town.EAT,Town.BUILD,Town.PICK]
	var ages:=[2,12,21,66,59,18,14,40,13]
	for i in roles.size():
		var p:=sim.town.living[i]
		p.cell=sim.town.site.store
		p.current=first
		p.previous=first
		p.task=roles[i]
		p.age=ages[i]
		p.path=PackedVector2Array()
		p.waypoint=0
		p.sheltered=p.task==Town.REST
		p.service.hit=-100
		p.service.joined=-1
		p.service.alert=Town.Army.CALM
		p.service.unit=0
	# Age and profession changes enter at tick boundaries. A second
	# projection of the previous tick intentionally reuses its old pose.
	for t in sim.routes.towns: t.tick+=1
	snapshots=[[],[]]
	_sample("Oficios y edades",0,first,31.,.3,.4)
	check(not accelerated.centers.has(sim.town.living[5].id),"El vecino que descansa queda dentro de casa")
	check(game.camp.figures.has(sim.town.living[2].id),"El guardia conserva su figura")
	# Use different ticks to invalidate per-tick pose caches. Put everyone
	# on a meal or drink order, alternating walks, queues and consumption.
	for i in range(32,sim.town.living.size()):
		var p:=sim.town.living[i]
		if p.service.unit or p.service.alert or p.service.joined>=0: continue
		p.age=23
		p.trade=-1
		p.cargo=Town.EMPTY
		p.task=[Town.DRINK,Town.EAT,Town.EAT_GRAIN][i%3]
		p.waypoint=0
		p.path=PackedVector2Array([Vector2(p.cell)]) if i%5 else PackedVector2Array()
		if i%5<=1: p.previous=p.current
	for t in sim.routes.towns: t.tick+=1
	_sample("Necesidades en grupo",0,first,51.,.34,.4)
	# The first garrison can recruit most adults in one tick. Mix heraldry,
	# equipment and unarmed patrols without spawning a node per recruit.
	var before_guard:=game.camp.figures.size()
	for t in sim.routes.towns:
		for i in range(32,3032):
			var p:=t.living[i]
			p.service.unit=Town.Army.GUARD
			p.service.army=i%2
			p.age=26
			p.trade=-1
			p.cargo=Town.EMPTY
			p.gear=2 if i%17==0 else 0
			p.task=[Town.DRINK,Town.EAT,Town.ROAM,Town.REST,Town.IDLE][i%5]
		t.tick+=1
	_sample("Seis mil guardias",0,first,51.,.34,.45)
	check(game.camp.figures.size()==before_guard,"La patrulla utiliza lotes")
	_sample("Alejar tras reclutar",0,first,90.,.34,1.)
	_sample("Volver a la guardia",0,first,51.,.34,.69)
	var hit:=sim.town.living[110]
	hit.cell=sim.town.site.store
	hit.previous=first
	hit.current=first
	hit.service.hit=sim.town.tick
	for t in sim.routes.towns: t.tick+=1
	_sample("Impacto en patrulla",0,first,51.,.34,.5)
	check(game.camp.figures.has(hit.id) and not accelerated.centers.has(hit.id),"Un impacto conserva la figura individual")
	# Simulate a removed sprite in a separate list, without changing the
	# world's actual population or advancing the clock during a pause.
	if not reference.centers.is_empty():
		var people:=sim.town.people.duplicate()
		var id:int=reference.centers.keys()[0]
		people[id]=Town.Person.new()
		people[id].alive=false
		Batch.native_enabled=false
		reference.remove_dead(people)
		Batch.native_enabled=true
		accelerated.remove_dead(people)
		_compare("Baja en pausa")
		check(not accelerated.centers.has(id),"La baja ya no se puede seleccionar")
	check(moving>0 and resting>0,"Poses de marcha y reposo")
	check(accelerated.native_frames>0 and reference.native_frames==0,"Se ejecutaron ambas rutas de presentación")
	check(accelerated.column_frames>0 and reference.column_frames==0,"Proyección desde las columnas nativas")
	print("COLUMNAS · ",accelerated.column_frames," lotes")
	print("MULTITUD · ",frames," vistas · ",instances," instancias · ",accelerated.native_frames," vistas nativas · errores ",errors)
	await finish_test()
