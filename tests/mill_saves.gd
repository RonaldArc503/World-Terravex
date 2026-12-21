extends "res://tests/war_save.gd"

func _initialize():
	for name in ["aldeas","reinos","guerra","tecnologia","culturas","navegacion","barrios","molinos","batalla","asedio","territorios"]:
		var item:=Store._read("res://examples/"+name+".sav",true)
		var sim:=State.restore(item.snapshot.world)
		check(sim!=null and State.valid_view(item.snapshot.view,sim),name+" · carga y vista")
		if not sim: continue
		var state:=State.capture(sim)
		var old:=state.duplicate(true)
		for key in ["realms","campaign","technology","culture","river","districts","milling"]:
			if not item.snapshot.world.region.has(key): old.region.erase(key)
		check(var_to_bytes(old)==var_to_bytes(item.snapshot.world),name+" · conserva datos de procedencia")
		var copy:=State.restore(bytes_to_var(var_to_bytes(state)))
		check(copy!=null,name+" · nuevo guardado")
		if not copy: continue
		for step in 180:
			sim.advance()
			copy.advance()
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(copy)) and sim.routes.balanced(),name+" · 180 pasos idénticos y balance")
	print("PARTIDAS | errores ",errors)
	quit(1 if errors else 0)
