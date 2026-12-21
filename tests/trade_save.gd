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

func compare(sim:Sim,label:String):
	if checked.has(label): return
	checked[label]=true
	var bytes:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(bytes))
	if not copy or var_to_bytes(State.capture(copy))!=bytes:
		verify(false,"Carga "+label)
		return
	var tick:=sim.tick
	for i in 180:
		sim.advance()
		copy.advance()
	verify(var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)),label+" · paso %d y 180 pasos posteriores idénticos"%tick)

const Town=preload("res://simulation/settlement.gd")

func _initialize():
	var saved:=Store._read("res://docs/pruebas/oficios/familias.sav",true)
	var old:=State.restore(saved.snapshot.world)
	if old:
		verify(State.valid_view(saved.snapshot.view,old) and old.town.living.size()==15 and old.town.completed==7 and old.town.trades.tools.is_empty(),"Partida real de familias sin modificar los bienes comunes")
		verify(old.town.huts[5].owner>=0 and old.town.huts[6].owner>=0,"Titulares de viviendas anteriores")
		compare(old,"Migración")
	else: verify(false,"Migración del registro familiar")
	var sim:=Sim.new(Basin.new(31415,{"size":192}),60,true)
	var t:=sim.town
	var book:=t.trades
	while sim.tick<120000:
		sim.advance()
		if book.crafter>=0: compare(sim,"Fabricación")
		if not checked.has("Clase"):
			for p in t.living:
				if p.task==Town.TEACH and p.remaining<20:
					compare(sim,"Clase")
					break
		# War casualties can pass on their property before the first natural death.
		if not checked.has("Sucesión"):
			for p in t.living:
				var until:=p.birthday-t.family.clock if p.age==p.lifespan-1 else -1
				if until>0 and until<45 and not book.titles(t,p.id).is_empty():
					compare(sim,"Sucesión")
					# Death waits for any last assignment and its delivery to finish.
					for wait in 600:
						if not p.alive: break
						sim.advance()
					verify(not p.alive and book.titles(t,p.id).is_empty() and book.possessions(p).is_empty(),"Titular fallecido sin bienes ni vivienda")
					if p.alive: break
					var once:=var_to_bytes(State.capture(sim))
					t.retire(p)
					verify(once==var_to_bytes(State.capture(sim)),"Segunda baja sin duplicar la herencia")
					break
		if checked.has("Sucesión") and book.inherited_homes>0 and book.inherited_tools>0:
			compare(sim,"Patrimonio heredado")
			break
	for label in ["Migración","Fabricación","Clase","Sucesión","Patrimonio heredado"]:
		if not checked.has(label): verify(false,"Sin prueba "+label)
	var data:=State.capture(sim)
	var corrupt:=data.duplicate(true)
	corrupt.village.trades.owners[0]=999999
	verify(State.restore(corrupt)==null,"Titular inexistente rechazado")
	corrupt=data.duplicate(true)
	corrupt.village.trades.tools.append(corrupt.village.trades.tools[0])
	verify(State.restore(corrupt)==null,"Duplicación de herramienta rechazada")
	corrupt=data.duplicate(true)
	corrupt.village.trades.training[0][0][0]=109
	verify(State.restore(corrupt)==null,"Conocimiento fuera de rango rechazado")
	print("OFICIOS Y HERENCIA | errores ",errors)
	quit(1 if errors else 0)
