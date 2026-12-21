extends SceneTree
const Sim=preload("res://simulation/walkers.gd")
const Basin=preload("res://world/basin.gd")
const State=preload("res://persistence/world_state.gd")
const FILE="res://docs/pruebas/geografia/v1.bin"
func _initialize():
	var sim:Sim
	if "--fixture" in OS.get_cmdline_user_args():
		sim=Sim.new(Basin.new(31415,{},1),120,true)
		for n in 573: sim.advance_slice()
		var out:=FileAccess.open(FILE,FileAccess.WRITE)
		out.store_buffer(var_to_bytes(State.capture(sim)).compress(FileAccess.COMPRESSION_ZSTD))
		out.close()
	else:
		var data:=FileAccess.get_file_as_bytes(FILE).decompress(8000000,FileAccess.COMPRESSION_ZSTD)
		sim=State.restore(bytes_to_var(data))
		if not sim or data!=var_to_bytes(State.capture(sim)):
			print("Fallo al reabrir v1")
			quit(1)
			return
	for i in 300: sim.advance()
	var hash_state:=HashingContext.new()
	hash_state.start(HashingContext.HASH_SHA256)
	hash_state.update(var_to_bytes(State.capture(sim)))
	var signature:=hash_state.finish().hex_encode()
	print("V1 + 300 ticks ",signature)
	var matches:=FileAccess.get_file_as_string("res://docs/pruebas/geografia/v1_original.txt").contains(signature)
	print("Continuación idéntica a la fase anterior ",matches)
	quit(0 if matches else 1)
