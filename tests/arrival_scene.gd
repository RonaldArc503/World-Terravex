extends "res://tests/houses_scene.gd"

func _run():
	game=Scene.new()
	game.founders=true
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/1651/multitud")
	root.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game.paused=true
	game.hint=0.
	game.guide.clear()
	game.guide.camp_open=false
	var sim:=game.sim
	var t:=sim.town
	_zoom(t.point(t.site.store),15.)
	await process_frame
	await RenderingServer.frame_post_draw
	var initial:=t.living.size()
	var us:=Time.get_ticks_usec()
	for j in 3000:
		if not sim.place(sim.HUMAN,t.site.store): break
	var elapsed:=Time.get_ticks_usec()-us
	us=Time.get_ticks_usec()
	game._process(0.)
	print("Altas · ",t.living.size()-initial," · µs ",elapsed," · sincronización inicial µs ",Time.get_ticks_usec()-us)
	await process_frame
	await RenderingServer.frame_post_draw
	var times:=PackedInt64Array()
	for j in 30:
		sim.advance()
		us=Time.get_ticks_usec()
		game._process(.016)
		times.append(Time.get_ticks_usec()-us)
		await process_frame
		await RenderingServer.frame_post_draw
	times.sort()
	print("30 pasos · sinc. visual mediana µs ",times[15]," · máximo µs ",times[-1]," · llamadas de dibujo ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	check(t.living.size()==initial+3000,"Llegadas completas")
	var drawn:=0
	for figure in game.camp.figures.values():
		if figure.visible: drawn+=1
	for child in game.camp.get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("Vecinos"): drawn+=child.multimesh.visible_instance_count
	print("Figuras ",drawn)
	check(drawn==initial+3000,"Todos visibles")
	print("MULTITUD | errores ",errors)
	quit(int(errors>0))
