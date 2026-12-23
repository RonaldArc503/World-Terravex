extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func _initialize():
	if not Town.Motion.has_population:
		push_error("Esta prueba requiere censo y suministros nativos")
		quit(2)
		return
	var a:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var b:=State.restore(State.capture(a))
	var reference:=exercise(a.town,false)
	var native_result:=exercise(b.town,true)
	check(reference==native_result,"Censo y reservas distintos %s / %s" % [reference,native_result])
	test_calendar()
	test_retirement()
	print("Gestión de aldeanos · errores ",errors)
	quit(int(errors>0))

func exercise(t:Town,enabled:bool) -> Array:
	Town.Motion.available=enabled
	while t.living.size()<Town.Motion.MIN_RESIDENTS: t.new_resident(0)
	var dest:=t.site.store
	var residents:=t.living
	for i in 3:
		var p:=residents[i]
		p.path=PackedVector2Array([Vector2(p.cell),Vector2(dest)])
		p.objective=dest
		p.waypoint=2 if i==2 else 1
	for row in [[0,Town.PICK,-1,2],[1,Town.CHOP,0,3],[2,Town.TAKE_WOOD,0,2],
			[3,Town.MINE,1,4],[4,Town.TAKE_STONE,1,2]]:
		var p:=residents[row[0]]
		p.task=row[1]
		p.hut=row[2]
		p.reserved=row[3]
	for i in [5,6]:
		var p:=residents[i]
		p.task=Town.DELIVER if i==5 else Town.MEET
		p.hut=-1
		p.cargo=Town.FRUIT
		p.load_count=3
		p.remaining=1
	residents[7].task=Town.TRAIN
	residents[8].task=Town.GET_SEED
	residents[9].task=Town.REAP
	residents[0].service.health=52
	residents[0].service.morale=75
	t.tick=0
	t.wards.prepare(t,t.guard.network.get_ref())
	t.tick+=1
	t._updating=true
	t._indexed=t._prepared_tick==t.tick
	if not t._indexed: t._carriers.clear()
	t._supply_base=0
	check(t.wards.native_censuses==int(enabled) and t._indexed==enabled,"Ruta de censo")
	var carriers:=PackedInt32Array()
	for p in t._logistics(): carriers.append(p.id)
	var occupied:=t.nav.occupied[t.nav.index(dest)]
	var count:=t.wards._busy(t,dest)-occupied
	var totals:=[t.incoming(Town.FRUIT,-1),t.incoming(Town.WOOD,0),t.incoming(Town.STONE,1)]
	check(t.native_supplies==int(enabled),"Reutilización de suministros")
	var worker:=residents[25]
	check(t._plan(worker,Town.CHOP,dest,6),"Reserva de destino")
	worker.hut=0
	worker.reserved=4
	var booked:=t.wards._busy(t,dest)-occupied
	totals.append(t.incoming(Town.WOOD,0))
	t._release(worker)
	totals.append(t.incoming(Town.WOOD,0))
	t._work(residents[5])
	totals.append(t.incoming(Town.FRUIT,-1))
	check(count==2 and booked==3,"Llegadas y reserva durante el turno")
	check(totals==[5,5,6,9,5,2] and t.native_supplies==4*int(enabled),"Reservas y entregas %s" % [totals])
	return [carriers,t.wards.practice,residents[0].service.health,residents[0].service.morale,count,booked,totals]

# Cover chunk boundaries, including a foreign destination in the middle
# chunk. It must not discard that chunk's later birthdays or births.
func test_calendar():
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	while t.living.size()<3000: t.new_resident(0)
	for p in t.living:
		p.birthday=60
		p.age=25
		p.lifespan=84
	for i in [0,1399,1400,1500,2800,2999]: t.living[i].birthday=1
	t.living[1532].due=1
	t.living[2401].due=30
	var outsider:=t.living[1401]
	for foreign in [false,true]:
		if foreign:
			outsider.objective=t.nav.area.end+Vector2i.ONE
			outsider.path=PackedVector2Array([Vector2(outsider.objective)])
			outsider.waypoint=0
		var calendar:=Town.Family.Calendar.new(t.living,1,t.nav.area)
		t.wards.prepare(t,t.guard.network.get_ref(),calendar)
		var events:=PackedInt32Array()
		for p in calendar.finish(): events.append(p.id)
		check(events==PackedInt32Array([0,1399,1400,1500,1532,2800,2999]),"Orden de cumpleaños y nacimientos")
		if foreign: check(t._prepared_tick==-1 and t.wards.arrivals.get(outsider.objective)==1,"Destino fuera del distrito")
		else: check(t._prepared_tick==t.tick+1 and t._pending_births==2,"Conteo de gestaciones en paralelo")

# Test the family save boundary without waiting for a founder to age 46 years.
func test_retirement():
	var a:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var p:=a.town.living[0]
	p.age=83
	p.lifespan=84
	p.birthday=a.town.family.clock+1
	var b:=State.restore(bytes_to_var(var_to_bytes(State.capture(a))))
	check(b!=null,"Restaurar la víspera del cumpleaños")
	if not b: return
	for i in 180:
		Town.Motion.available=false
		a.advance()
		Town.Motion.available=true
		b.advance()
	check(a.town.family.deaths==1 and not p.alive and b.town.family.deaths==1,"Fallecimiento al cumplir 84 años")
	check(var_to_bytes(State.capture(a))==var_to_bytes(State.capture(b)),"Continuidad 180 pasos tras el cumpleaños")
