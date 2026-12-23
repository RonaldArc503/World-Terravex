extends SceneTree

# Read-only verification of the isolated checkpoints from medir_escala.ps1.
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")

func _initialize():
	var run:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--run="): run=arg.trim_prefix("--run=")
	if run.length()!=32 or not run.is_valid_hex_number():
		push_error("Falta el identificador del ensayo de escala")
		quit(1)
		return
	var folder:="res://build/lab/166/"+run+"/checkpoints"
	var terrain:State.Basin
	var passed:=0
	var count:=0
	var tick:=-1
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with(".sav"): continue
		count+=1
		var item:=Store._read(folder.path_join(file),true)
		if not item.has("snapshot"):
			push_error("Archivo ilegible "+file)
			continue
		var world:Dictionary=item.snapshot.world
		var expected:=var_to_bytes(world)
		var sim:=State.restore(world,terrain)
		if not sim or not State.valid_view(item.snapshot.view,sim):
			push_error("No se pudo restaurar el paso "+str(world.model[0]))
			continue
		terrain=sim.map
		if sim.tick<=tick or sim.tick/10!=item.meta.seconds or sim.routes.total()!=item.meta.people:
			push_error("Metadatos del paso "+str(sim.tick))
			continue
		tick=sim.tick
		if var_to_bytes(State.capture(sim))!=expected:
			push_error("Diferencia tras restaurar el paso "+str(tick))
			continue
		sim.advance()
		if not sim.routes.balanced():
			push_error("Balance tras reanudar el paso "+str(tick))
			continue
		passed+=1
		print("OK · paso ",tick," · habitantes ",item.meta.people," · desplegados ",sim.routes.strategy.deployed.size())
	print("AUTOGUARDADOS · ",passed," de ",count," íntegros y reanudados")
	quit(0 if passed==count and count>0 else 1)
