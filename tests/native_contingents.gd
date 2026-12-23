extends "res://tests/army.gd"

const Stress=preload("res://simulation/legion_benchmark.gd")
const Grid=Combat.Neighbours
var reference_us:=0
var native_us:=0

func _same(group:Array,reference:Grid,actual:Grid) -> bool:
	for i in group.size():
		var p:Town.Person=group[i]
		var row:=actual.first+i
		var j:=4*row
		var target:Town.Person=reference.targets.get(p.id)
		var morale:=Vector4i(actual.orders[j+1],actual.orders[j+2],0,actual.orders[j+3])
		if actual.orders[j]!=(target.id if target else -1) or morale!=reference.morale_at.get(p.id,Vector4i.ZERO) or actual.pushes[row]!=reference.forces.get(p.id,Vector3.ZERO):
			push_error("Diferencia en soldado %d, objetivo %d/%d, moral %s/%s, empuje %s/%s" % [
				p.id,actual.orders[j],target.id if target else -1,morale,reference.morale_at.get(p.id),actual.pushes[row],reference.forces.get(p.id)])
			return false
	return true

func _plans(a:Town,b:Town,left:Array,right:Array,ticks:int) -> bool:
	for time in ticks:
		var field:=time<ticks/2
		var start:=Time.get_ticks_usec()
		var l:=Grid.new(left,a.people.size())
		var r:=Grid.new(right,b.people.size())
		var job:=WorkerThreadPool.add_task(r.plan.bind(b,right,l,time,field),true,"Defensa")
		l.plan(a,left,r,time,field)
		WorkerThreadPool.wait_for_task_completion(job)
		reference_us+=Time.get_ticks_usec()-start
		start=Time.get_ticks_usec()
		var nl:=Grid.new([])
		var nr:=Grid.new([])
		if not Combat._plan_native(a,b,left,right,nl,nr,time,field): return false
		native_us+=Time.get_ticks_usec()-start
		if not _same(left,l,nl) or not _same(right,r,nr): return false
	return true

func _initialize():
	check(Combat.has_contingents,"AmberMotion.contingents disponible")
	if errors:
		quit(1)
		return
	var sim:=load_war("estrategia")
	var control:=load_war("estrategia")
	var fixture:=Stress.new()
	fixture.deploy(sim.routes,1000)
	Stress.new().deploy(control.routes,1000)
	var front:Dictionary=sim.routes.strategy.fronts[0]
	var a:Town=sim.routes.towns[front.origin]
	var b:Town=sim.routes.towns[front.dest]
	var left:Array[Town.Person]=[]
	var right:Array[Town.Person]=[]
	for i in fixture.totals.size():
		var p:=a.people[fixture.totals[i]]
		if i%2==0: left.append(p)
		else: right.append(p)
	check(_plans(a,b,left,right,24),"Planes completos de 1000 soldados, ambos bandos y modos de batalla")
	print("PLANES 1000 · µs promedio con preparación · GDScript ",reference_us/24," · C++ ",native_us/24)
	for step in 80:
		Combat.has_contingents=false
		control.advance()
		Combat.has_contingents=true
		sim.advance()
		if step%20==19:
			check(var_to_bytes(State.capture(control))==var_to_bytes(State.capture(sim)),"Combate idéntico en paso "+str(step+1))
			if errors: break
	var injured:=0
	for p in sim.town.people:
		if p.service.joined>=0 and p.service.health<100: injured+=1
	check(sim.routes.strategy.native_contingents>0 and control.routes.strategy.native_contingents==0,"Planificación nativa activa únicamente en el grupo de prueba")
	check(injured>0,"Heridas reales durante la campaña")
	# Isolate edge cases on the disposable snapshot, after full-world parity.
	left.resize(111)
	right.resize(63)
	for group:Array in [left,right]:
		for i in group.size():
			var p:Town.Person=group[i]
			var s:=p.service
			s.position=Vector3((i%5)*.21-1.,(i%3)*.17,i/5)
			s.rank=i%5
			s.health=0 if i%13==0 else 100
			s.alert=Army.DOWN if i%13==0 else (Army.RALLY if i%11==0 else Army.RESIST)
			s.strike=a.tick if i%7==0 else -100
			s.unit=i%9
			s.target=-1
	# Same position, first-seen remote ties, retained targets, extended bow range.
	left[2].service.position=left[1].service.position
	left[3].service.position=Vector3(-40.,0.,0.)
	right[1].service.position=Vector3(-50.,0.,0.)
	right[2].service.position=Vector3(-30.,0.,0.)
	left[4].service.position=left[3].service.position
	left[4].service.target=right[2].id
	left[5].service.position=Vector3(-22.,0.,0.)
	left[5].gear=4
	check(_plans(a,b,left,right,24),"Empates, bajas, rangos, arqueros, repliegues y posiciones coincidentes")
	check(_plans(a,b,[],right,6) and _plans(a,b,left,[],6),"Bando vacío en ambos sentidos")
	print("CONTINGENTES · filas ",sim.routes.strategy.native_contingents," · heridos ",injured," · errores ",errors)
	quit(int(errors>0))
