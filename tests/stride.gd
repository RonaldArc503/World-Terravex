extends SceneTree

# Exercise each new walking cost on the same real diagonal edge, away from
# work and arrival side effects. Changing age must discard a stale forecast.
const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const Motion=preload("res://simulation/native_motion.gd")
var errors:=0
var samples:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func traveler(t:Town,age:int,task:int) -> Town.Person:
	var p:=Town.Person.new()
	p.cell=t.site.store
	p.age=age
	p.task=task
	p.path=PackedVector2Array([Vector2(p.cell),Vector2(p.cell+Vector2i.ONE)])
	p.travel=.12
	p.pace=1.83
	p.energy=.9
	p.rate=1.07
	p.thirst=.11
	p.appetite=.13
	p.current=t.point(p.cell)
	return p

func _initialize():
	if not Motion.has_stride:
		push_error("Se necesita AmberMotion con predicción de trabajos")
		quit(2)
		return
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	var batch:=Motion.new(sim.map,128)
	var forecast:Array[Town.Person]=[]
	var control:Array[Town.Person]=[]
	for age in [4,12,13,22,59,60,80]:
		for task in [Town.ROAM,Town.DRINK,Town.EAT,Town.EAT_GRAIN,Town.PICK,Town.CHOP,Town.MINE,Town.BUILD,Town.REST,Town.PLOW,Town.GET_SEED,Town.FILL,Town.REAP,Town.TAKE_WOOD,Town.TAKE_STONE,Town.CRAFT]:
			var p:=traveler(t,age,task)
			p.predict(batch,t.nav,sim.map)
			forecast.append(p)
			control.append(traveler(t,age,task))
	batch.publish()
	check(batch.count==control.size() and batch.children==32 and batch.duties==84,"Cobertura por edad y tarea")
	for j in forecast.size():
		var p:=forecast[j]
		var ref:=control[j]
		for step in Motion.HORIZON:
			var status:=p.predicted_step(t.nav,sim.map)
			var expected:=ref.upkeep(.00119,t.nav,sim.map,t.steps,t.trades)
			samples+=1
			check(status==expected and p.current==ref.current and p.previous==ref.previous and p.travel==ref.travel and p.appetite==ref.appetite and p.energy==ref.energy and p.thirst==ref.thirst,"Desfase edad %d tarea %d paso %d"%[p.age,p.task,step])
			if status==Town.Person.ARRIVED or not p.future: break
	var child:=traveler(t,12,Town.ROAM)
	var birthday:=Motion.new(sim.map,1)
	child.predict(birthday,t.nav,sim.map)
	birthday.publish()
	child.age=13
	check(child.predicted_step(t.nav,sim.map)==Town.Person.ACTIVE and child.travel==.12,"Cambio de edad antes de consumir la muestra")
	print("TRAYECTOS · ",forecast.size()," combinaciones · ",samples," pasos · errores ",errors)
	quit(int(errors>0))
