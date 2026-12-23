extends SceneTree

# Headless equivalence check. Generate trusted fixtures with kingdom_fixture.gd
# once, then reuse that directory across both builds.
# godot --headless --path . -s res://tests/native_parity.gd -- <fixtures> [reference.log] [long]
# Compare only deterministic CHECK rows, independent of timing and engine logs.
const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const FIXTURES="res://build/lab/kingdom_load"
const STEPS={4000:[1,5,15,35,80],500:[1,40,90,150,240]}

const LONG_STEPS={4000:[120,240,360,480,600,680],500:[360,480,600,680]}

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var controls:=LONG_STEPS if "long" in args else STEPS
	if "long" in args: args.remove_at(args.find("long"))
	var folder:=args[0] if not args.is_empty() else FIXTURES
	var reference:=PackedStringArray()
	if args.size()>1:
		var log:=FileAccess.open(args[1],FileAccess.READ)
		if not log:
			push_error("No se pudo leer la referencia "+args[1])
			quit(2)
			return
		while not log.eof_reached():
			var row:=log.get_line().strip_edges()
			if row.begins_with("CHECK "): reference.append(row)
		if reference.size()!=controls[4000].size()+controls[500].size():
			push_error("Referencia incompleta")
			quit(2)
			return
	var checked:=0
	for each:int in [4000,500]:
		var file:=FileAccess.open(folder.path_join("islas%d.bin"%each),FileAccess.READ)
		if not file:
			push_error("Falta islas%d.bin en %s. Genera las islas con tests/kingdom_fixture.gd"%[each,folder])
			quit(2)
			return
		var sim:=State.restore(file.get_var())
		file.close()
		if not sim or sim.routes.towns.size()!=2 or sim.routes.census(0).total!=each or sim.routes.census(1).total!=each:
			push_error("Escenario incorrecto para %d por reino"%each)
			quit(1)
			return
		var start:=sim.tick
		var steps:Array=controls[each]
		for i in range(1,steps[-1]+1):
			sim.advance()
			if i not in steps: continue
			if sim.tick!=start+i or not sim.routes.balanced():
				push_error("Desfase de reloj o balance incorrecto en el paso %d"%sim.tick)
				quit(1)
				return
			var row:=checkpoint(sim,each)
			if row.is_empty():
				quit(1)
				return
			print(row)
			if not reference.is_empty() and row!=reference[checked]:
				push_error("Diferencia de estado. Referencia esperada "+reference[checked])
				quit(1)
				return
			checked+=1
	print("PARIDAD · ",checked," controles · ","referencia generada" if reference.is_empty() else "coincidencia completa")
	quit()

static func digest(bytes:PackedByteArray) -> String:
	var hash_context:=HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	hash_context.update(bytes)
	return hash_context.finish().hex_encode()

static func checkpoint(sim:State.Sim,each:int) -> String:
	# Keep a separate movement digest to localize deviations in interpolation
	# endpoints. The full snapshot also covers path, travel, food, jobs and RNG.
	var positions:=PackedVector3Array()
	var count:=0
	for town:Town in sim.routes.towns:
		var population:int=sim.routes.census(town.number).total
		if population>4000 or population!=town.living.size():
			push_error("Censo incoherente en el paso %d"%sim.tick)
			return ""
		for person:Town.Person in town.living:
			if not person.current.is_finite() or not person.previous.is_finite() or not is_finite(person.travel):
				push_error("Posición inválida de %d en el paso %d"%[person.id,sim.tick])
				return ""
			positions.append(person.previous)
			positions.append(person.current)
		count+=population
	var state_hash:=digest(var_to_bytes(State.capture(sim)))
	return "CHECK %d %d %d %s %s"%[each,sim.tick,count,state_hash,digest(positions.to_byte_array())]
