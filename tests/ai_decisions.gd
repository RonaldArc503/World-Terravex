extends SceneTree

# Exercise the original and the native policy on independent copies.
# Resource availability is deliberately varied after restore. These are
# inputs to a decision, not economy fixtures to be saved back to disk.
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Town=preload("res://simulation/settlement.gd")
const Decisions=preload("res://simulation/decisions.gd")
const SEED:=42
var errors:=0
var choices:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func _initialize():
	if not ClassDB.class_exists(&"AmberMotion") or not ClassDB.class_has_method(&"AmberMotion",&"orders"):
		push_error("Esta prueba requiere la política de decisiones nativa")
		quit(2)
		return
	var village:=State.Sim.new(State.Basin.new(SEED,{"size":192}),8,true)
	exercise(var_to_bytes(State.capture(village)),false)
	var saved:=Store._read("res://examples/molinos.sav",true)
	exercise(var_to_bytes(saved.snapshot.world),true)
	print("IA · ",choices," decisiones · semilla ",SEED," · errores ",errors)
	quit(int(errors>0))

func exercise(snapshot:PackedByteArray,bakery:bool):
	var a:=State.restore(bytes_to_var(snapshot))
	var b:=State.restore(bytes_to_var(snapshot))
	if not a or not b:
		check(false,"No se pudo reconstruir el escenario de decisiones")
		return
	var left:=a.town
	var right:=b.town
	for t:Town in [left,right]:
		t.rng.seed=SEED
		while t.living.size()<24:
			t.family._newcomer(t,true,21,0)
		# Use the same even ID for all switches between needs and work.
		if t.people.size()%2: t.family._newcomer(t,true,22,0)
		t.family._newcomer(t,false,27,0)
		t.wards.prepare(t,t.guard.network.get_ref())
		t.port.fish=t.port.held+1
		t.mill.bread=t.mill.held+int(bakery)
		t.grain=t.held_grain+1
		t.pantry=t.held_meals+1
		t.specialty=Town.EMPTY
		if not bakery: t.huts[0].delivered=t.huts[0].bill()
	var id:=left.people.size()-1
	check(left.rng.state==right.rng.state and left.people.size()==right.people.size(),"Estado de partida")
	var cases:=[
		["carga",Town.DELIVER],["convocado",Town.MEET],["sed",Town.DRINK],
		["pescado",Town.EAT],["cereal",Town.EAT_GRAIN],["fruta",Town.EAT],
		["reserva de viaje",Town.EAT],["descanso",Town.REST],["infancia",Town.ROAM],
		["umbrales", -1 if bakery else Town.BUILD],["recién llegado",Town.ROAM]
	]
	if bakery:
		cases.append_array([["pan",Town.EAT],["siembra",Town.SOW],["riego",Town.WATER]])
	for test in cases:
		for t:Town in [left,right]: prepare(t,t.people[id],test[0])
		compare(left,right,id,test[0],test[1])
	# Keep reservations in place when choosing jobs for the next worker.
	for index in 18:
		for t:Town in [left,right]:
			var worker:Town.Person=t.family._newcomer(t,index%2==0,30,0)
			worker.trade=index%6
			worker.energy=.9
			worker.appetite=.2
			worker.thirst=.1
		compare(left,right,left.people.size()-1,"oficio %d"%index,-1)
	check(var_to_bytes(State.capture(a))==var_to_bytes(State.capture(b)),"Estado final y reservas de la aldea")

func prepare(t:Town,p:Town.Person,label:String):
	t._release(p)
	p.age=27
	p.cargo=Town.EMPTY
	p.plot=-1
	p.hut=-1
	p.home=0
	p.booked=false
	p.thirst=.1
	p.energy=.22
	p.appetite=.54
	t.specialty=Town.EMPTY
	t._voyage_grain=0
	t.port.fish=t.port.held
	t.mill.bread=t.mill.held
	match label:
		"carga":
			p.cargo=Town.FRUIT
			p.thirst=.8
		"convocado":
			p.booked=true
			p.thirst=.8
		"sed":
			p.thirst=.590001
			t.port.fish+=1
		"pescado": t.port.fish+=1
		"pan": t.mill.bread+=1
		"fruta":
			t.specialty=Town.FRUIT
			p.meals=3
		"reserva de viaje": t._voyage_grain=1
		"descanso": p.appetite=.53
		"infancia","umbrales","recién llegado":
			p.energy=.23
			p.thirst=.59
			p.appetite=.53
			if label=="infancia": p.age=8
			if label=="recién llegado":
				p.home=-1
				t._new_seekers=5
		"siembra","riego":
			p.plot=0
			p.cargo=Town.SEED if label=="siembra" else Town.PAIL

func compare(left:Town,right:Town,id:int,label:String,expected:int):
	var p:=left.people[id]
	var q:=right.people[id]
	left._choose(p)
	Decisions.choose(right,q)
	choices+=1
	if expected>=0: check(p.task==expected,"%s · tarea esperada %d, obtenida %d"%[label,expected,p.task])
	check(State._person(p)==State._person(q) and p.plot==q.plot and p.source==q.source and p.booked==q.booked,label+" · tarea y ruta")
	check(left.rng.state==right.rng.state and left.family.rng.state==right.family.rng.state,label+" · azar")
	check(left.wards.arrivals==right.wards.arrivals and left.claims==right.claims and left._new_seekers==right._new_seekers,label+" · destinos y solicitudes")
	check(left.port.held==right.port.held and left.mill.held==right.mill.held and left.held_grain==right.held_grain and left.held_meals==right.held_meals,label+" · alimentos")
