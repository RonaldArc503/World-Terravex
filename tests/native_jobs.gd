extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const Field=preload("res://simulation/cropland.gd")
var errors:=0

func check(ok:bool,label:String):
	if ok: return
	errors+=1
	push_error(label)

func _initialize():
	if not Town.has_jobs:
		push_error("Se requiere la extensión con AmberMotion.jobs")
		quit(2)
		return
	var a:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var seed_world:=var_to_bytes(State.capture(a))
	var b:=State.restore(bytes_to_var(seed_world))
	var original:=exercise(a.town,false)
	var jobs:=exercise(b.town,true)
	check(original==jobs,"Pedidos, rutas o reservas diferentes")
	check(a.town.native_jobs==0 and b.town.native_jobs>0,"Activación de la ruta de C++")
	check(ClassDB.class_call_static(Town.Motion.CLASS,&"jobs",[PackedInt32Array()])==-1,"Entrada incompleta")
	var left:=State.restore(bytes_to_var(seed_world))
	var right:=State.restore(bytes_to_var(seed_world))
	var control:=pioneer(left.town,false)
	var native:=pioneer(right.town,true)
	check(control==native and right.town.native_jobs>0,"Aldea sin granero ni almacén")
	print("TRABAJOS · ",jobs.size()," controles · ",b.town.native_jobs," lotes · errores ",errors)
	print("COLONIA · ",native.size()," controles · errores ",errors)
	quit(int(errors>0))

func pioneer(t:Town,enabled:bool) -> Array:
	Town.Motion.available=enabled
	while t.living.size()<Town.Motion.MIN_RESIDENTS: t.new_resident(0)
	var p:Town.Person=t.living.back()
	var f:=Field.new()
	f.stage=Field.RIPE
	f.output=8
	f.gate=p.cell
	t.fields.assign([f])
	t.granary=-1
	t.depot=-1
	t.completed=2
	t.number=1
	t.grain=5
	t._updating=true
	t.tick=t.founded+8*Town.Family.YEAR-1
	var results:=[]
	for total in [5,6,5]:
		t.grain=total
		t._supply_base=0
		var ok:=t._farm(p)
		results.append([ok,p.task,p.plot,p.remaining])
		t.tick+=1
	check(not results[0][0] and not results[1][0] and results[2][0] and p.task==Town.REAP,"Edad mínima y límite de 12 sacos")
	t._release(p)
	# Imports cover the last house only. A partial import still needs a trip.
	for h in t.huts: h.stage=4
	var last:Town.Hut=t.huts.back()
	last.stage=0
	last.door=p.cell
	last.delivered=Vector2i.ZERO
	t._survey_left=3
	for amount in [last.total().x,last.total().x-1]:
		t.tick+=1
		t.imports[Town.WOOD]=amount
		t._supply_base=0
		var ok:=t._supply(p,Town.WOOD)
		results.append([ok,p.hut,p.objective,p.reserved,t.rng.state])
	check(not results[3][0] and results[4][0],"Importaciones totales y parciales")
	return results

func exercise(t:Town,enabled:bool) -> Array:
	Town.Motion.available=enabled
	while t.living.size()<Town.Motion.MIN_RESIDENTS: t.new_resident(0)
	var door:=t.huts[0].door
	t.huts.clear()
	for i in 6:
		var hut:=Town.Hut.new()
		hut.door=t.nav.area.end if i==1 else door
		hut.stage=4 if i==0 or i==4 else 0
		if i in [1,2]: hut.delivered=hut.bill()
		if i==4: hut.delivered=Vector2i(4,5)
		t.huts.append(hut)
	t.damage.sites[Vector2i(Town.Damage.HOUSE,5)]={"leveled":true}
	t.depot=0
	t.granary=4
	t.completed=2
	t.specialty=Town.EMPTY
	t.stock=Vector2i(10,9)
	t.seeds=1
	t.grain=0
	t.fields.clear()
	for stage in [Field.RAW,Field.TILLED,Field.SOWN,Field.RIPE,Field.GROWING,Field.TILLED]:
		var f:=Field.new()
		f.stage=stage
		f.gate=door
		f.output=8
		t.fields.append(f)
	t._updating=true
	var result:=[]
	var p:=t.living
	check(t._build(p[30]) and p[30].hut==2,"Omitir obra inalcanzable")
	check(not t._build(p[31]),"Puesto ocupado")
	var previous:=t.native_jobs
	check(not t._build(p[31]) and t.native_jobs==previous,"Reutilizar el mismo estado")
	t._release(p[30])
	check(t._build(p[31]) and p[31].hut==2,"Puesto recién liberado")
	check(t._supply(p[32]) and p[32].task==Town.TAKE_STONE and p[32].reserved==3,"Prioridad piedra")
	check(t._supply(p[33]) and p[33].task==Town.TAKE_WOOD and p[33].reserved==6,"Máximo por viaje")
	check(t._supply(p[34]) and p[34].reserved==4,"Reserva restante del almacén")
	check(not t._supply(p[35]),"Sin doble reserva")
	check(t._store_material(p[36]) and p[36].source==4 and p[36].reserved==4,"Sobrantes de madera")
	check(t._store_material(p[37],Town.STONE) and p[37].reserved==5,"Sobrantes de piedra")
	check(not t._store_material(p[38],Town.STONE),"Contar las entradas prometidas")
	t._release(p[33])
	check(t._supply(p[35],Town.WOOD) and p[35].reserved==6,"Reserva cancelada")
	# 42 is divisible by six. The sixth field competes for the same seed.
	for i in 4:
		check(t._farm(p[42+i]) and p[42+i].plot==i,"Rotación de cultivo %d"%i)
	check(not t._farm(p[46]),"Semillas agotadas")
	t._release(p[43])
	check(t._farm(p[46]) and p[46].plot==5,"Reutilización de semilla")
	t._release(p[42])
	t.grain=28
	check(not t._farm(p[47]),"Incluir la cosecha en curso al calcular espacio")
	t.grain=27
	check(t._farm(p[47]) and p[47].plot==0,"Espacio exacto después de consumir cereal")
	for i in range(30,48):
		result.append([State._person(p[i]),p[i].source,p[i].plot])
	result.append([t.wards.arrivals,t.claims,t.rng.state])
	return result
