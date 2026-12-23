extends SceneTree

const Store=preload("res://persistence/save_store.gd")
const State=preload("res://persistence/world_state.gd")
const Realms=State.Sim.Routes.Realms
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		push_error(label)
		errors+=1

func _initialize():
	# Isolated policy fixtures. No trips, goods or saves are generated here.
	var item:=Store._read("res://examples/aldeas.sav",true)
	var sim:=State.restore(item.snapshot.world)
	var network:=sim.routes
	var politics:=network.realms
	var a:=network.towns[0]
	var b:=network.towns[1]
	var key:=Vector2i(0,1)
	var start:=a.family.clock
	for t in network.towns:
		t.grain=t.held_grain
		t.pantry=t.held_meals
	for year in range(1,7):
		for t in network.towns: t.family.clock=(start/360+year)*360
		politics.advance(network.towns)
	check(politics.priority(key)==-1 and politics.tier(politics.ties[key].score)=="Rivalidad","Escasez compartida sin contacto y prioridad reducida")
	for n in 8: politics.contact(0,1,a.family.clock,true)
	check(politics.priority(key)==1 and politics.tier(politics.ties[key].score)=="Alianza","Reconciliación y prioridad comercial")
	# Keep this legacy union fixture below the voluntary absorption limit.
	while b.living.size()>=18: b.living.pop_back()
	var since:=a.family.clock
	for year in range(1,6):
		for t in network.towns: t.family.clock=since+year*360
		politics.contact(0,1,a.family.clock,false)
		politics.advance(network.towns)
		if year<5: check(not politics.joined(0),"Espera de alianza · año "+str(year))
	check(politics.joined(0) and politics.joined(1) and not politics.joined(2),"Unión sin absorber al vecino neutral")
	var cap:int=politics.seats[0].capital
	var t:=network.towns[cap]
	var old:=t.people[politics.seats[cap].leader]
	var heir:State.Town.Person
	for candidate in t.living:
		if candidate.age>=18 and candidate!=old:
			heir=candidate
			break
	for candidate in t.living:
		candidate.father=-1
		candidate.mother=-1
	heir.father=old.id
	t.living.erase(old)
	old.alive=false
	politics.sync(network.towns)
	check(politics.king(cap)==-1 and politics.vacancies.has(cap),"La muerte abre una vacante")
	for village in network.towns: village.family.clock=politics.vacancies[cap].y
	politics.sync(network.towns)
	check(politics.seats[cap].leader==heir.id,"Sucesión al hijo adulto residente")
	heir.village=2
	t.living.erase(heir)
	network.towns[2].living.append(heir)
	politics.sync(network.towns)
	check(politics.seats[cap].leader!=heir.id and politics.seats[cap].leader>=0,"Elección al emigrar el gobernante sin sucesor")
	for j in Realms.HISTORY+1: politics.record(start,str(j))
	check(politics.history.size()==Realms.HISTORY and politics.history[-1].ends_with(str(Realms.HISTORY)),"Límite de crónica")
	print("POLÍTICA | errores ",errors)
	quit(1 if errors else 0)
