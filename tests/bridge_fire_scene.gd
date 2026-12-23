extends "res://tests/toolbar_scene.gd"

# Run after tests/bridge_fire.gd. Exercise the same save/load path as F5/F9.
func _run():
	folder="res://build/lab/archipielago/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"fuego-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	for label in ["intacto-mar","rayo-mar","apagado-mar","reparado-mar","rayo-rio"]:
		var f:=FileAccess.open(folder+label+".bin",FileAccess.READ)
		var sim:=States.restore(f.get_var()) if f else null
		check(sim!=null,"Abrir "+label)
		if not sim: break
		game._generate(sim,States.capture_view(game))
		game.saves.active_id=game.saves.store.new_id()
		game.saves.title="El paso de las islas"
		game._free_camera()
		game.paused=true
		game.hint=0.
		game.hour=.36
		game.guide.clear()
		game.guide.camp_open=false
		game.guide.opened=false
		game.guide.show_names=false
		game.guide.show_land=false
		game.guide.timeout=0.
		for t in sim.routes.towns:
			if not t.crossing.exists(): continue
			game.camp_view=true
			game.focus=t.crossing.center(t)+Vector3.UP*.78
			game.zoom=12.5
			game.target_zoom=game.zoom
			game.yaw=.43
			await frame(.016)
			if label=="rayo-mar":
				check(game.saves.checkpoint() and game.saves.load_slot(game.saves.active_id,"auto"),"Partida en llamas")
				check(game.sim.routes.road(0,1)<0 and game.sim.routes.towns[t.number].crossing.burning(),"Paso cortado al reabrir")
				print("Puente en llamas ",game.saves.active_id," tick ",sim.tick)
				game.guide.timeout=0.
			for tick in 14: await frame(.05)
			check((game.firelight.bridge_sources.size()>0)==label.begins_with("rayo"),"Visibilidad de las llamas "+label)
			await shot(label)
			break
	print("PUENTE EN LLAMAS UI · errores ",errors)
	await finish_test()
