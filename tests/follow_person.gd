extends "res://tests/route_scene.gd"

func _run():
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/soberania/follow")
	root.add_child(game)
	game.set_process(false)
	var sim:=States.Sim.new(States.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	for i in 100-t.living.size(): sim.place(States.Sim.HUMAN,t.site.store)
	game._generate(sim,States.capture_view(game))
	game.guide.clear()
	game._free_camera()
	game.guide.show_land=true
	game.guide.speed=5
	game.paused=false
	for i in 30:
		game._process(.02)
		game.finish_world_step()
	game.paused=true
	game.focus=t.living[0].current+Vector3.UP*.8
	game.zoom=12.
	game.target_zoom=12.
	game._process(0.)
	await process_frame
	var pos:=game.camera.unproject_position(game.focus)
	game._left_click(pos)
	check(game.follow>=game.population,"Seguir humano en vista territorial")
	var id:=game.follow
	game._wheel(pos,true)
	game._process(0.)
	check(game.follow==id and game.guide.followed==id,"Seguimiento durante el zoom")
	game.command(KEY_P)
	check(game.follow<0,"Soltar con P")
	print("SEGUIR ",id," · errores ",errors)
	quit(int(errors>0))
