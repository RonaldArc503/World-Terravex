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

# A founder now needs over 73,000 ticks to die of old age. Exercise
# that boundary in an independent save without aging the growing village.
func retirement():
	var sim:=Sim.new(Basin.new(42,{"size":192}),8,true)
	var p:=sim.town.living[0]
	p.age=83
	p.lifespan=84
	p.birthday=sim.town.family.clock+1
	sim.advance()
	if sim.town.family.deaths==1 and not p.alive: compare(sim,"Fallecimiento")

# Supply a spare bed and provisions to a copy with a single eligible adult
# descendant. Run the regular admission decision and save the new household.
func arrival(source:Sim):
	var sim:=State.restore(bytes_to_var(var_to_bytes(State.capture(source))))
	if not sim: return
	var t:=sim.town
	var p:=t.people[6]
	p.age=23
	p.birthday=t.family.clock+Sim.Settlement.Family.ADULT_YEAR
	var size:=t.family.expected(t)
	t.huts[0].shared_beds+=maxi(0,size+1-t.family.beds(t))
	var food:=maxi(0,size-t.family._free_food(t))
	t.grain+=food
	t.harvested+=food
	var before:=t.family.arrivals
	t.family._decide(t)
	if t.family.arrivals==before+1 and sim.routes.balanced(): compare(sim,"Llegada")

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
	retirement()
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
		if t.family.births>0 and not checked.has("Crianza"):
			arrival(sim)
			compare(sim,"Crianza")
		if t.huts.size()>5 and t.huts[5].labor>0: compare(sim,"Vivienda")
		if t.living.size()>6 and t.people[6].age==17: compare(sim,"Adolescencia")
		if t.family.deaths>0: compare(sim,"Fallecimiento")
		if t.family.arrivals>0: compare(sim,"Llegada")
		if checked.has("Llegada") and checked.has("Fallecimiento") and checked.has("Vivienda") and checked.has("Adolescencia"): break
	for k in ["Pareja","Gestación y nacimiento","Crianza","Vivienda","Adolescencia","Fallecimiento","Llegada"]:
		if not checked.has(k): verify(false,"Sin probar "+k)
	var data:=State.capture(sim)
	data.village.family.members[0][5]=99999
	verify(State.restore(data)==null,"Vínculo inválido rechazado")
	print("CONTINUIDAD FAMILIAR | errores ",errors)
	quit(1 if errors else 0)
