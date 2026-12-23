extends "res://tests/court.gd"

func _initialize():
	var sim:=State.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	var t:=sim.town
	var home:=t.site.store
	while t.living.size()<500:
		if not sim.place(Sim.HUMAN,home): break
	for i in 65: sim.advance()
	sim.powers.cast(sim,5,home)
	var copy:=State.restore(State.capture(sim))
	check(copy!=null,"Lanzamiento guardado con 500 vecinos")
	if not copy:
		quit(1)
		return
	sim=copy
	var frames:=ceili((sim.powers.WINDUP[sim.powers.TSAR]+sim.powers.TSAR_WAVE_TIME)*30.)+2
	for i in frames:
		var result:=sim.powers.update(sim,1./30.)
		if not result.is_empty(): print(result)
		if i==72:
			var wave:Dictionary=sim.powers.events[0]
			var reached:=floori(sim.powers.front(wave.kind,wave.time)*wave.radius+.0001)
			check(wave.terrain_ring==reached+1 and wave.ring<wave.terrain_ring,"La onda sigue avanzando mientras se procesan los 500 vecinos")
			var partial:=State.restore(State.capture(sim))
			check(partial!=null,"Recarga durante la onda")
			if partial:
				check(partial.powers.events[0].terrain_ring==wave.terrain_ring and partial.powers.events[0].ring==wave.ring,"Conserva los dos avances al recargar")
				sim=partial
	var old:=sim.eco.ash.size()
	check(sim.town.living.size()<100 and sim.routes.balanced(),"Impacto masivo")
	sim.powers.update(sim,5.)
	copy=State.restore(State.capture(sim))
	check(copy!=null,"Recarga inmediata")
	if copy: sim=copy
	for i in 2100:
		sim.advance()
		if i==1349:
			print("Ceniza restante ",sim.eco.ash.size()," de ",old)
			check(sim.eco.ash.size()>0 and sim.eco.ash.size()<old,"Regeneración parcial")
			copy=State.restore(State.capture(sim))
			check(copy!=null,"Recarga a mitad de recuperación")
			if copy: sim=copy
	check(sim.eco.ash.is_empty() and State.restore(State.capture(sim))!=null and sim.routes.balanced(),"Suelo recuperado")
	print("RECUPERACIÓN · errores ",errors)
	quit(int(errors>0))
