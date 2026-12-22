extends "res://tests/houses_scene.gd"

func _run():
	folder="res://build/lab/1652/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"preview")
	root.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	for name in ["huida","tejado"]:
		var data:Array=bytes_to_var(FileAccess.get_file_as_bytes(folder+name+".bin"))
		var sim:=States.restore(data[1])
		if not sim:
			push_error("Ejecuta tests/fire_risk.gd")
			quit(1)
			return
		game._generate(sim,States.capture_view(game))
		game.paused=true
		game.guide.clear()
		game.guide.camp_open=false
		game.guide.show_names=false
		game.guide.show_land=false
		game.guide.show_boundaries=false
		game.hour=.4
		game._light()
		game.hint=0.
		var focus:=sim.town.point(data[0])
		_zoom(focus+Vector3.UP*1.2,7.6 if name=="huida" else 13.)
		if name=="huida":
			for i in 4: sim.advance()
			game.yaw=.24
			game._process(0.)
			check(game.firelight.burning.multimesh.visible_instance_count>0,"Fuego visible en movimiento")
		else:
			game.yaw=.7
			check(game.firelight.rooftops.multimesh.visible_instance_count>0,"Tejado con fuego")
		await snap(name)
		if name=="tejado":
			sim.wild.Brigade.cool(sim.town,data[0],100)
			game._process(0.)
			check(game.firelight.rooftops.multimesh.visible_instance_count==0,"Apagado inmediato en pausa")
	print("INCENDIO | errores ",errors)
	quit(int(errors>0))
