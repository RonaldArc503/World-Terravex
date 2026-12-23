extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Town=preload("res://simulation/settlement.gd")

# Fixed results from the pre-optimization run on the same world. The
# family hash includes homes and pregnancies as well as partner IDs.
const FAMILY_HASH:=2335400562
const RATING_HASH:=3331839097

func _initialize():
	var sim:=State.restore(Store._read("res://examples/territorios.sav",true).snapshot.world)
	var t:=sim.town
	var book:=t.family
	var failed:=false
	var spots:Array[Vector2i]=[]
	for dy in range(-19,20):
		for dx in range(-19,20):
			var c:=t.site.store+Vector2i(dx,dy)
			if t.nav.walkable(c): spots.append(c)
	for i in 3900:
		var a:Town.Person=book._newcomer(t,i%2==0,20+i%30,0)
		# Vary the cells used by the matchmaking query only. The survey
		# below keeps the town's original street occupancy outside the door.
		a.cell=spots[(i*107+45)%spots.size()]
	book.house(t)
	var start:=Time.get_ticks_usec()
	book._decide(t)
	var duration:=Time.get_ticks_usec()-start
	var matches:=PackedInt32Array()
	for p in t.living:
		matches.append(p.partner)
		matches.append(p.home)
		matches.append(p.due)
	print("familias ",duration," µs · ",hash(matches)," · ",book.unions)
	if hash(matches)!=FAMILY_HASH:
		push_error("Cambió la asignación de parejas, viviendas o embarazos")
		failed=true
	start=Time.get_ticks_usec()
	for tick in 50: book.advance(t)
	print("50 pasos ",Time.get_ticks_usec()-start," µs")
	var sites:=PackedFloat64Array()
	start=Time.get_ticks_usec()
	for kind in [0,4,6]:
		var plan:=Town.Plan.new()
		plan.project=kind
		for y in range(-39,40):
			for x in range(-39,40):
				var anchor:=t.site.store+Vector2i(x,y)
				var blocked:=Rect2i(anchor,Town.Plan.SIZES[kind]).has_point(plan._obstruction)
				var score:=plan._rating(t,anchor)
				if blocked and score!=-INF:
					push_error("El filtro rechazó una parcela válida")
					failed=true
				sites.append(score)
	print("parcelas ",Time.get_ticks_usec()-start," µs · ",hash(sites))
	if hash(sites)!=RATING_HASH:
		push_error("Cambió la valoración de las parcelas")
		failed=true
	quit(int(failed))
