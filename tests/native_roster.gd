extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const Army=Town.Army
var target:int # 4,000 residentes, incluidos ocho menores
var errors:=0

func check(ok:bool,label:String):
	if ok: return
	errors+=1
	push_error(label)

func prepare(t:Town):
	while t.living.size()<4000: t.new_resident(0)
	t.lodge=0
	t.depot=0
	t.tech.made=Vector2i(1800,1500)
	for p in t.living:
		p.age=17 if p.id>=3992 else 26
		p.service.xp=[0,5,6,21,22,47,48,109,110][p.id%9]
	t.prepare_state()
	t.people[20].bridge_work=true
	t.people[21].booked=true
	t.people[22].cargo=Town.FRUIT
	t.people[23].peer=24
	t.people[24].peer=23
	t.people[25].task=Town.REST

func update(t:Town,step:int):
	match step:
		1:
			# Replace spears, retire a guard and protect two field soldiers.
			t.tech.forged=Vector2i(880,730)
			t.people[50].age=64
			t.people[51].booked=true
			t.people[52].service.alert=Army.ENGAGE
			t.people[53].service.xp=110
			t.people[54].service.rank=4
		2:
			# A civilian evacuation freezes existing equipment, not new issues.
			t.people[3999].service.alert=Army.COVER
			t.people[55].age=63
			t.tech.made.y=2600
		3:
			t.people[3999].service.alert=Army.CALM
			t.damage.sites[Vector2i(Town.Damage.HOUSE,t.depot)]={"hp":0,"fire":0,"rebuilding":false}
			t.people[56].age=65
		4:
			t.damage.sites.clear()
			t.state_dirty=true
		5:
			t.prepare_state()

func compare(a:State.Sim,b:State.Sim,step:int):
	var t:=a.town
	var u:=b.town
	var total:=0
	for p in t.living:
		var q:=u.people[p.id]
		if p.service.unit: total+=1
		if State._service_row(p.service)!=State._service_row(q.service) or p.gear!=q.gear or \
			p.bridge_work!=q.bridge_work or p.booked!=q.booked or p.peer!=q.peer or State._person(p)!=State._person(q):
			check(false,"Ronda %d · residente %d diferente"%[step,p.id])
			return
	check(total==target,"Cupo de adultos · %d"%total)
	for k in 4:
		check(t.tech.holders(k)==u.tech.holders(k),"Entrega y orden del equipo %d"%k)
	check(t.family.recent==u.family.recent and a.routes.realms.history==b.routes.realms.history,"Historial militar")
	check(a.routes.roster_revision==b.routes.roster_revision,"Invalidación del censo")
	check(t.rng.state==u.rng.state and t.family.rng.state==u.family.rng.state,"Estado aleatorio")

func _initialize():
	if not Town.Motion.available or not Town.Page.available or not Army.has_roster:
		push_error("Se requiere AmberMotion.roster y el registro nativo de residentes")
		quit(2)
		return
	var seed_world:=var_to_bytes(State.capture(State.Sim.new(State.Basin.new(42,{"size":192}),8,true)))
	var a:=State.restore(bytes_to_var(seed_world))
	var b:=State.restore(bytes_to_var(seed_world))
	prepare(a.town)
	prepare(b.town)
	target=a.town.guard.limit(a.town,a.routes)
	var elapsed:=[0,0]
	for step in 7:
		for i in 2:
			var sim:=a if i==0 else b
			var t:=sim.town
			update(t,step)
			Army.has_roster=i==1
			var start:=Time.get_ticks_usec()
			t.guard.roster(t,sim.routes,step==2)
			elapsed[i]+=Time.get_ticks_usec()-start
		compare(a,b,step)
		check(b.town.guard.native_rosters==step+int(step<4),"Activación y respaldo en ronda %d"%step)
		if step==0: check(b.town.people[20].service.unit==Army.CIVIL,"Prioridad del puente")
		if step==2: check(b.town.people[20].service.unit!=Army.CIVIL,"Reclutamiento de emergencia")
	check(a.town.guard.native_rosters==0,"Control de GDScript")
	check(ClassDB.class_call_static(Town.Motion.CLASS,&"roster",[])==-1,"Entrada incompleta")
	print("GUARDIA · ",target," soldados · ",b.town.guard.native_rosters," lotes · µs GDScript/C++ con respaldo ",elapsed," · errores ",errors)
	quit(int(errors>0))
