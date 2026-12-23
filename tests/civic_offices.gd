extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Rules=preload("res://simulation/civic_rules.gd")
const Town=State.Town
var errors:=0

func check(ok:bool,label:String):
	if ok:
		print("OK · ",label)
		return
	errors+=1
	push_error(label)

func replay(sim:State.Sim,label:String) -> State.Sim:
	var snap:=var_to_bytes(State.capture(sim))
	var restored:=State.restore(bytes_to_var(snap))
	if restored and snap!=var_to_bytes(State.capture(restored)):
		var old:Dictionary=bytes_to_var(snap)
		var current:=State.capture(restored)
		for key in old.region:
			if var_to_bytes(old.region[key])!=var_to_bytes(current.region.get(key)):
				print("Difiere en ",label," / ",key)
	check(restored!=null and snap==var_to_bytes(State.capture(restored)),"Recarga exacta · "+label)
	return restored

func lose(t:Town,id:int):
	var p:=t.people[id]
	t.guard.interrupt(t,p)
	t.retire(p)
	t.family.deaths+=1
	if t.completed>=2: t.family.house(t)

func succession():
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	# The territorial survey only becomes persistent after the first day.
	sim.advance()
	var n:=sim.routes
	var t:=sim.town
	var r:=n.realms
	if not r.court.active: r.court.start(n)
	check(r.king(0)>=0 and r.chief(0)>=0 and r.king(0)!=r.chief(0),"Rey y jefe distintos sin ayuntamiento")
	var head:=r.chief(0)
	lose(t,head)
	r.sync(n.towns)
	check(r.chief(0)>=0 and r.chief(0)!=head and r.king(0)!=r.chief(0),"Reemplazo inmediato del jefe")
	var old:=r.king(0)
	lose(t,old)
	r.sync(n.towns)
	if not r.vacancies.has(0):
		check(false,"Falta el plazo de coronación")
		return
	var delay:int=r.vacancies[0].y-t.family.clock
	check(r.king(0)==-1 and delay%Rules.MONTH==0 and delay/Rules.MONTH>=Rules.MIN_MONTHS and delay/Rules.MONTH<=Rules.MAX_MONTHS,"Vacante de uno a cuatro meses")
	var restored:=replay(sim,"vacante")
	if not restored: return
	for i in delay-1:
		sim.advance()
		restored.advance()
		if r.king(0)!=-1:
			check(false,"Coronación anticipada")
			return
	head=r.chief(0)
	sim.advance()
	restored.advance()
	check(r.king(0)==head and r.chief(0)!=head and r.vacancies.is_empty(),"El jefe sucede sin heredero y entrega su puesto")
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(restored)),"Misma sucesión tras guardar durante el interregno")
	replay(sim,"coronación")
	var bad:=State.capture(sim)
	bad.region.realms.offices.chiefs[0]=r.king(0)
	check(State.restore(bad)==null,"Rechazo de rey y jefe duplicados")

func newcomer(t:Town,female:bool,age:int) -> Town.Person:
	var p:Town.Person=t.family._newcomer(t,female,age,0)
	t.family.arrivals+=1
	t.family.house(t)
	return p

func transfer():
	var sim:=State.restore(Store._read("res://examples/reinos.sav",true).snapshot.world)
	var n:=sim.routes
	var r:=n.realms
	r.court.start(n)
	var a:=n.towns[0]
	var b:=n.towns[1]
	check(r.king(1)==r.king(0) and r.chief(1)!=r.king(1),"Migración del guardado anterior con una sola corona")
	var p:=newcomer(b,false,35)
	var q:=newcomer(b,true,30)
	b.family._pair(b,p,q)
	b.family._birth(b,q)
	b.family.house(b)
	var kid:=b.people[p.children[0]]
	b.guard.enlist(p,0)
	var total:=n.total()
	check(r.coronate(0,p.id),"Coronar a un guerrero de otra aldea")
	check(r.king(1)==p.id and r.chief(0)!=p.id and p.service.unit==0 and p.service.army==-1,"Entrega del uniforme y del cargo")
	check(p.village==0 and q.village==0 and kid.village==0 and n.total()==total and n.balanced(),"Cónyuges, menores y recursos conservados")
	replay(sim,"traslado familiar")
	var dynasty:int=r.court.houses[0].dynasty
	var next_head:=r.chief(1)
	r.seats[1].capital=1
	r.relocate_crown(0,1)
	check(r.king(1)==p.id and r.chief(1)==next_head and r.court.houses[1].dynasty==dynasty,"La nueva sede conserva al rey, jefe y dinastía")
	replay(sim,"capital nueva")

func busy_heir():
	var sim:=State.restore(Store._read("res://examples/reinos.sav",true).snapshot.world)
	var n:=sim.routes
	var r:=n.realms
	if not r.court.active: r.court.start(n)
	var a:=n.towns[0]
	var b:=n.towns[1]
	var dad:=newcomer(b,false,45)
	var mom:=newcomer(b,true,43)
	b.family._pair(b,dad,mom)
	b.family._birth(b,mom)
	var heir:=b.people[dad.children[0]]
	heir.age=19
	heir.born=b.family.clock-19*Rules.YEAR
	heir.birthday=b.family.clock+b.family.interval(19)
	b.family.house(b)
	check(r.coronate(0,dad.id) and heir.village==1,"Un hijo adulto conserva su aldea")
	r.court.houses[0].law=0
	var dynasty:int=r.court.houses[0].dynasty
	lose(a,dad.id)
	r.sync(n.towns)
	if not r.vacancies.has(0):
		check(false,"Debe haber interregno para el heredero foráneo")
		return
	# Keep the parent in the capital and the adult child in service away.
	b.guard.enlist(heir,0)
	heir.booked=true
	heir.cargo=Town.GRAIN
	heir.load_count=1
	b.harvested+=1
	r.vacancies[0]=Vector2i(dad.id,a.family.clock)
	var before:=n.total()
	r.sync(n.towns)
	check(r.king(0)==heir.id and heir.village==0 and r.court.houses[0].dynasty==dynasty,"El heredero movilizado conserva la precedencia y la dinastía")
	check(not heir.booked and not heir.service.unit and not heir.cargo and n.total()==before and n.balanced(),"Devuelve uniforme, carga y reservas sin perder población")
	replay(sim,"heredero de otra aldea")

func _initialize():
	succession()
	transfer()
	busy_heir()
	print("CARGOS · errores ",errors)
	quit(int(errors>0))
