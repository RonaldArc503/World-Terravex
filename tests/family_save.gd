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

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--previous="):
			var saved:=Store._read(arg.trim_prefix("--previous="),true)
			if not saved.has("snapshot") or saved.snapshot.world.village.has("family"):
				verify(false,"Falta la partida de agricultura anterior")
				continue
			var old:=State.restore(saved.snapshot.world)
			verify(old!=null and State.valid_view(saved.snapshot.view,old) and old.town.living.size()==6 and old.town.completed==5,"Guardado real de agricultura con 5 edificios y 6 habitantes")
			if old:
				for i in 1400: old.advance()
				verify(old.town.family.births>0,"Nacen hijos en la aldea anterior")
				compare(old,"Partida migrada")
	var sim:=Sim.new(Basin.new(31415),60,true)
	var t:=sim.town
	while sim.tick<18000:
		sim.advance()
		if t.family.unions>0: compare(sim,"Pareja")
		if t.family.pending_births(t)>0:
			for mom in t.living:
				if mom.due>0 and mom.due-t.family.clock<75:
					compare(sim,"Gestación y nacimiento")
					break
		if t.family.births>0: compare(sim,"Crianza")
		if t.huts.size()>5 and t.huts[5].labor>0: compare(sim,"Vivienda")
		if t.living.size()>6 and t.people[6].age==17: compare(sim,"Adolescencia")
		if t.family.deaths>0: compare(sim,"Fallecimiento")
		if t.family.arrivals>0: compare(sim,"Llegada")
		if checked.has("Llegada") and checked.has("Fallecimiento"): break
	for k in ["Pareja","Gestación y nacimiento","Crianza","Vivienda","Adolescencia","Fallecimiento","Llegada"]:
		if not checked.has(k): verify(false,"Sin probar "+k)
	var data:=State.capture(sim)
	data.village.family.members[0][5]=99999
	verify(State.restore(data)==null,"Vínculo inválido rechazado")
	print("CONTINUIDAD FAMILIAR | errores ",errors)
	quit(1 if errors else 0)
