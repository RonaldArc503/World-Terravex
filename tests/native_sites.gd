extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func prepare(t:Town,native:bool):
	Town.Motion.available=native
	while t.living.size()<Town.Motion.MIN_RESIDENTS: t.new_resident(0)
	var store:=t.site.store
	for i in 16:
		var p:=t.living[i]
		p.objective=store+Vector2i(i%3-1,i%4-2)
		p.path=PackedVector2Array([Vector2(p.cell),Vector2(p.objective)])
		p.waypoint=1
	for h in t.huts: t.wards.wells.append(h.door)
	t.damage.sites[Vector2i(Town.Damage.WELL,1)]={"hp":25,"fire":0,"rebuilding":false}
	t.wards.prepare(t,t.guard.network.get_ref())
	check((t.wards._grid_start>0)==native,"Activación de la cuadrícula")
	t.rng.seed=714

func decide(t:Town,i:int,native:bool,closed:bool) -> Array:
	Town.Motion.available=native
	var p:=t.living[16+i]
	p.home=-1 if i%3==0 else i%t.huts.size()
	p.age=10 if i%5==0 else 28
	t.tick=80*(i/12)
	if closed:
		# No candidate is reachable. Consume the 24 offset draws but
		# neither the duration draw nor a destination reservation.
		t.nav.regions.fill(0)
		t.nav.regions[t.nav.index(t.site.store)]=1
		t.nav.obstacles[t.site.store]=true
	var meal:=t.wards.meal(t,p,t.site.store)
	t.wards.reserve(meal)
	var water:=t.wards.water(t,p,t.site.store if i%2 else Town.Site.NONE)
	t.wards.reserve(water)
	var found:=t.wards.stroll(t,p)
	if closed:
		check(not found and meal==t.site.store and water==t.site.water,"Destinos bloqueados")
	return [meal,water,found,p.objective,p.remaining,p.path,t.rng.state,
		t.wards._busy(t,meal),t.wards._busy(t,water)]

func _initialize():
	if not Town.Motion.available or not ClassDB.class_has_method(Town.Motion.CLASS,&"sites"):
		push_error("Se requiere AmberMotion.sites")
		quit(2)
		return
	var control:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var sim:=State.restore(State.capture(control))
	var original:=control.town
	var changed:=sim.town
	prepare(original,false)
	prepare(changed,true)
	const COUNT:=256
	for i in COUNT:
		var expected:=decide(original,i,false,i==COUNT-1)
		var result:=decide(changed,i,true,i==COUNT-1)
		check(expected==result,"Decisión %d · %s frente a %s"%[i,expected,result])
		if errors: break
	var wards:=changed.wards
	check(wards.native_strolls==COUNT and wards.native_meals==COUNT and wards.native_waters==COUNT,
		"Activación de las tres búsquedas nativas")
	check(ClassDB.class_call_static(Town.Motion.CLASS,&"sites",[])==-2,"Entrada incompleta")
	print("DESTINOS · ",wards.native_strolls," paseos · ",wards.native_meals,
		" comidas · ",wards.native_waters," agua · errores ",errors)
	quit(int(errors>0))
