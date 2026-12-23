extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Rules=preload("res://simulation/civic_rules.gd")
const Town=State.Town
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

# Six founders, six permanent beds, exactly one potential couple. This
# disposable household is independent of the archival save exercised below.
func household() -> State.Sim:
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	t.completed=2
	for i in 2:
		t.huts[i].stage=4
		t.huts[i].kind=Town.SHELTER
	t.grain=20
	for p in t.living:
		p.age=22 if p.id<2 else 65
		p.appetite=0.
	t.family._pair(t,t.people[0],t.people[1])
	t.family.house(t)
	return sim

func deliver(t:Town) -> bool:
	var mom:=t.people[0]
	if not mom.due: return false
	t.family.clock=mom.due
	return t.family._birth(t,mom)

func birth_and_beds():
	var sim:=household()
	var t:=sim.town
	var mom:=t.people[0]
	var dad:=t.people[1]
	check(Rules.MIN_SATIETY==.5 and Rules.BIRTH_COST>0.,"Umbral de saciedad del 50 % y coste positivo")
	check(t.family.beds(t,false)==t.living.size(),"Los refugios están llenos")
	for p:Town.Person in [mom,dad]:
		p.age=17
		t.family._decide(t)
		check(mom.due==0,"No hay embarazo con un progenitor menor de 18 años")
		p.age=22
		p.appetite=1.-Rules.MIN_SATIETY+.001
		t.family._decide(t)
		check(mom.due==0,"Menos del 50 % de saciedad en el progenitor "+str(p.id))
		p.appetite=0.
	mom.appetite=1.-Rules.MIN_SATIETY
	dad.appetite=mom.appetite
	t.family._decide(t)
	check(mom.due==t.family.clock+Town.Family.TERM,"Con el 50 % exacto se admite el primer hijo sin cama libre")
	var before:=mom.appetite
	var other_before:=dad.appetite
	check(deliver(t),"Nace el primer hijo")
	if not t.family.births: return
	var child:=t.living.back() as Town.Person
	check(child.age==0 and child.mother==mom.id and child.father==dad.id and child.id in mom.children and child.id in dad.children,"Filiación del recién nacido")
	check(is_equal_approx(mom.appetite,minf(1.,before+Rules.BIRTH_COST)) and dad.appetite>other_before,"El parto consume saciedad de ambos progenitores")
	t.family.clock+=3*Town.Family.YEAR
	mom.appetite=0.
	dad.appetite=0.
	t.family.house(t)
	t.family._decide(t)
	check(mom.due==0 and t.family.beds(t,false)<t.living.size(),"Una cama temporal compartida no habilita el segundo hijo")
	t.huts[0].kind=Town.HOUSE
	t.family.house(t)
	t.family._decide(t)
	check(mom.due>0 and t.family.beds(t,false)==t.living.size()+1,"Una cama permanente libre permite el segundo embarazo")

func limits():
	var young:=Rules.child_limit(22)
	var older:=22
	for age in range(23,48):
		if Rules.child_limit(age)>0 and Rules.child_limit(age)<young:
			older=age
			break
	check(older>22,"El límite de hijos disminuye con la edad fértil")
	if older==22: return
	# Keep the other parent below their own limit and ample housing.
	for which in 2:
		var sim:=household()
		var t:=sim.town
		t.people[which].age=older
		var cap:=Rules.child_limit(older)
		while t.family.beds(t,false)<t.living.size()+cap+1:
			var h:=Town.Hut.new()
			h.kind=Town.HOUSE
			h.stage=4
			h.door=t.huts[0].door
			t.huts.append(h)
			t.completed+=1
		for i in cap+1:
			for j in 2: t.people[j].appetite=0.
			t.family._decide(t)
			if i==cap or not deliver(t): break
			t.family.clock+=3*Town.Family.YEAR
		check(t.family.births==cap and t.people[0].due==0,"Se respeta el límite del progenitor "+str(which)+" con camas y comida")

func inherited(high:bool) -> Vector2:
	var sim:=household()
	var t:=sim.town
	for i in 2:
		t.people[i].pace=1.89 if high else 1.51
		t.people[i].rate=1.10 if high else .88
	t.family.rng.seed=321
	t.family._decide(t)
	if not deliver(t): return Vector2.ZERO
	var baby:=t.living.back() as Town.Person
	return Vector2(baby.pace,baby.rate)

func hunger():
	var sim:=household()
	var t:=sim.town
	t.grain=0
	t.pantry=0
	var starving:=t.people[0]
	var fed:=t.people[1]
	starving.appetite=1.
	fed.appetite=0.
	var health:=starving.service.health
	var control:=fed.service.health
	for step in range(1,5):
		t.tick=step*Rules.NUTRITION_PERIOD
		t.family.clock=t.tick
		t.family.nutrition(t)
	check(starving.service.health<health and fed.service.health==control,"El hambre sin reservas reduce la salud y no afecta al adulto saciado")

func legacy():
	var data:=Store._read("res://examples/aldeas.sav",true)
	check(data.has("snapshot"),"Lectura del ejemplo antiguo de tres aldeas")
	if not data.has("snapshot"): return
	var sim:=State.restore(data.snapshot.world)
	check(sim!=null and sim.routes.towns.size()==3 and sim.routes.balanced(),"La partida antigua conserva las aldeas y los recursos")
	if not sim or sim.routes.towns.size()<2: return
	var snapshot:=var_to_bytes(State.capture(sim))
	var resumed:=State.restore(bytes_to_var(snapshot))
	check(resumed!=null and snapshot==var_to_bytes(State.capture(resumed)),"Se conserva el estado migrado al guardar y cargar")
	if not resumed: return
	for i in 12:
		sim.advance()
		resumed.advance()
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(resumed)),"La partida migrada continúa de forma determinista")
	# A nonzero home village catches accidental use of the first village's registry.
	var t:=sim.routes.towns[1]
	var mother:Town.Person=t.family._newcomer(t,true,24,0)
	var father:Town.Person=t.family._newcomer(t,false,25,0)
	t.family._pair(t,mother,father)
	mother.due=t.family.clock
	check(t.family._birth(t,mother),"Nacimiento en la segunda aldea")
	if mother.children.is_empty(): return
	var child:=t.people[mother.children.back()]
	check(child.village==mother.village and child in t.living and child not in sim.town.living,"El hijo reside en la aldea materna")

func _initialize():
	birth_and_beds()
	limits()
	var low:=inherited(false)
	var high:=inherited(true)
	check(low.x>0. and low.y>0. and high.x>low.x and high.y>low.y,"Con la misma semilla, el ritmo y el metabolismo reflejan los rasgos de los padres")
	hunger()
	legacy()
	print("POBLACIÓN CIVIL · errores ",errors)
	quit(int(errors>0))
