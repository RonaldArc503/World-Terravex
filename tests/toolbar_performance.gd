extends "res://tests/realm_scene.gd"

func _run():
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/barra/ritmo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	var start:=States.capture(game.sim)
	var view:=States.capture_view(game)
	for moving in [false,true]:
		game._generate(States.restore(start),view)
		game.paused=false
		game.guide.speed=1
		game.set_process(true)
		var bar:=game.toolbar
		var groups:=[bar.CREATURES,bar.WORLD,bar.ARMS,bar.REALMS,bar.SETTINGS,bar.SPEED]
		for i in 60: await process_frame
		var tick:=game.sim.tick
		var now:=Time.get_ticks_usec()
		var times:=PackedFloat32Array()
		var previous:=now
		for i in 480:
			if moving:
				if i%30==0: click(bar.headers[groups[(i/30)%groups.size()]].get_center())
				if i%30==23: click(root.get_visible_rect().get_center())
				if bar.opened>=0 and not bar.items.is_empty():
					var over:=InputEventMouseMotion.new()
					over.position=bar.items.values()[(i/4)%bar.items.size()].get_center()
					root.push_input(over,true)
			await process_frame
			var at:=Time.get_ticks_usec()
			times.append((at-previous)*.001)
			previous=at
		game.set_process(false)
		var seconds:=(previous-now)*.000001
		times.sort()
		print("Paneles ",moving," · FPS %.2f · p95 %.2f ms · p99 %.2f ms · pasos %d · cola %.3f ms"%[times.size()/seconds,times[455],times[475],game.sim.tick-tick,game.pending_time*1000.])
		check(absf((game.sim.tick-tick)*.1-seconds)<.2,"Ritmo de la simulación")
	print("RENDIMIENTO BARRA | errores ",errors)
	quit(int(errors>0))
