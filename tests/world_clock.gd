extends "res://tests/realm_scene.gd"

func measure(rate:int) -> float:
	if rate>0:
		for press in 5:
			if game.guide.speed==rate: break
			click(game.toolbar.headers[7].get_center())
	if (rate==0)!=game.paused: click(game.toolbar.headers[6].get_center())
	var start:=Time.get_ticks_usec()
	var at:=game.sim.tick
	var age:=game.sim.town.family.clock
	var solar:=game.hour
	var water:=game.visual_time
	var phase:=game.sim.phase
	var frames:=0
	var duration:=0.
	while duration<2.5:
		await process_frame
		duration=(Time.get_ticks_usec()-start)*.000001
		frames+=1
	var elapsed:=game.sim.tick-at
	var slices:=elapsed*5+posmod(game.sim.phase-1,5)-posmod(phase-1,5)
	var seconds:=slices*.02
	print("×",rate," · real ",duration," s · sim ",seconds," s · pasos ",elapsed," fotogramas ",frames," · cola ",game.pending_time)
	check(game.sim.town.family.clock-age==elapsed and absf(game.visual_time-water-seconds)<.001,"Familias y animación")
	check(absf(game.hour-solar-seconds*.07854)<.001,"Ciclo solar")
	if rate==0: check(not elapsed and game.pending_time==0. and game.guide.speed==1,"Pausa sin cola ni cambio de velocidad")
	else: check(absf(seconds/duration-rate)<.15*rate,"Velocidad ×"+str(rate))
	return seconds/duration

func _run():
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/1647/reloj"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.hint=0.
	game.paused=true
	game.cycling=true
	for frame in 40: await process_frame
	var results:=[]
	for rate in [1,5,1,0,5,1]:
		if results.size()==2: game.pending_time=8.
		results.append(await measure(rate))
	print("Relación ×5/×1 ",(results[1]+results[4])*1.5/(results[0]+results[2]+results[5]))
	print("RELOJ | errores ",errors)
	quit(int(errors>0))
