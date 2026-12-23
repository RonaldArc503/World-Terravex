extends "res://tests/route_save.gd"

# The seven voyage stages are created in tests/archipelago.gd. Check that
# resuming each one also reproduces the next 160 steps of the simulation.
func _initialize():
	for label in ["muelle","astillero","exploracion","preparativos","travesia","desembarco","regreso"]:
		var file:=FileAccess.open("res://build/lab/archipielago/"+label+".bin",FileAccess.READ)
		var replay:=State.restore(file.get_var()) if file else null
		if replay: compare(replay,label)
		else: verify(false,"Falta "+label+" de tests/archipelago.gd")
	for label in ["aldeas","navegacion"]:
		var fixture:=Store._read("res://examples/"+label+".sav",true)
		var sim:=State.restore(fixture.snapshot.world)
		if sim==null:
			verify(false,"Partida "+label)
			continue
		var net:=sim.routes
		var trades:=net.swaps
		verify(net.balanced() and net.mode==Routes.TRADE,"Mercader en marcha · "+label)
		compare(sim,"Viaje anterior · "+label)
		for i in 1700:
			if net.swaps>trades: break
			sim.advance()
			if net.leg==Routes.BACK: compare(sim,"Vuelta · "+label)
		verify(net.swaps>trades and net.balanced(),"Entrega y balance · "+label)
		compare(sim,"Entrega · "+label)
	print("CONTINUIDAD DE VIAJES · errores ",errors)
	quit(int(errors>0))
