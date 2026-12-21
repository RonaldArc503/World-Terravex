extends SceneTree
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
var checked:={}
var errors:=0

func verify(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

const Routes=Sim.Routes

func compare(sim:Sim,label:String):
	if checked.has(label): return
	checked[label]=true
	var bytes:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(bytes))
	if not copy or var_to_bytes(State.capture(copy))!=bytes:
		verify(false,"Carga "+label+" "+str(sim.tick))
		return
	var tick:=sim.tick
	for i in 160:
		sim.advance()
		copy.advance()
	verify(var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)),label+" · paso %d y 160 pasos posteriores idénticos"%tick)

func _initialize():
	var saved:=Store._read("res://docs/pruebas/aldeas/oficios.sav",true)
	var old:=State.restore(saved.snapshot.world)
	verify(old!=null and State.valid_view(saved.snapshot.view,old) and old.routes.total()==20 and old.routes.balanced() and old.town.trades.inherited_homes>0,"Guardado anterior de oficios con 20 habitantes, títulos y herramientas")
	if old: compare(old,"Migración de formato")
	# This valley still founds three villages while the workshop consumes timber.
	var sim:=Sim.new(Basin.new(8765,{"size":192}),60,true)
	var r:=sim.routes
	while sim.tick<33500:
		sim.advance()
		if r.mode==Routes.FOUND and r.leg==Routes.GATHER and r.charter.cursor>100: compare(sim,"Estudio")
		if r.mode==Routes.FOUND and r.leg==Routes.OUT: compare(sim,"Colonos")
		if r.settlers>0: compare(sim,"Aldea nueva")
		if r.mode==Routes.MOVE and r.leg==Routes.OUT: compare(sim,"Mudanza")
		if r.mode==Routes.TRADE:
			if r.leg==Routes.GATHER: compare(sim,"Preparación")
			if r.leg==Routes.OUT and not checked.has("Ida"):
				var invalid:=State.capture(sim)
				invalid.region.local[r.dest][4][r.give.x]+=1
				verify(State.restore(invalid)==null,"Reserva de carga falsa rechazada")
				invalid=State.capture(sim)
				invalid.region.state[3].append(r.party[0])
				verify(State.restore(invalid)==null,"Mercader repetido rechazado")
				invalid=State.capture(sim)
				invalid.region.state[1][0][1]=Vector2(900,900)
				verify(State.restore(invalid)==null,"Ruta inválida rechazada")
				invalid=State.capture(sim)
				invalid.region.villages[0].town[1]+=2
				verify(State.restore(invalid)==null,"Duplicación de fruta rechazada")
				compare(sim,"Ida")
			if r.leg==Routes.BACK: compare(sim,"Regreso")
		if r.swaps>=1: compare(sim,"Trueque completado")
		if r.towns.size()==3 and r.towns[2].completed>=2 and checked.has("Mudanza"):
			compare(sim,"Tres aldeas")
			break
	for label in ["Estudio","Colonos","Aldea nueva","Mudanza","Preparación","Ida","Regreso","Trueque completado","Tres aldeas"]:
		if not checked.has(label): verify(false,"Falta "+label)
	print("GUARDADO REGIONAL | errores ",errors)
	quit(1 if errors else 0)
