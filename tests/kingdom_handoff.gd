extends "res://tests/toolbar_scene.gd"

func _run():
	if not FileAccess.file_exists("res://build/lab/kingdom_load/islas4000.bin"):
		push_error("Primero ejecuta tests/kingdom_fixture.gd")
		quit(2)
		return
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/kingdom_load/interrupt-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.paused=true
	game.set_process(false)
	for i in 6: await frame(.016)
	var f:=FileAccess.open("res://build/lab/kingdom_load/islas4000.bin",FileAccess.READ)
	var sim:=States.restore(f.get_var())
	f.close()
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game.paused=true
	game.zoom=51.
	game.target_zoom=51.
	game.guide.speed=5
	game.focus=sim.town.point(sim.town.site.store)
	for i in 5: await frame(.016)
	game.paused=false
	game.set_process(true)
	for i in 120:
		await RenderingServer.frame_post_draw
		if game.war_step.job>=0: break
	check(game.war_step.job>=0 and game.war_step.detached,"Trabajo en curso al pulsar pausa")
	game.command(KEY_SPACE)
	check(game.paused and game.war_step.job<0,"Pausa sincronizada")
	var frozen:=game.visual_time
	var step:=sim.tick
	for i in 10: await RenderingServer.frame_post_draw
	check(sim.tick==step and game.visual_time==frozen,"Reloj detenido")
	game.command(KEY_SPACE)
	for i in 120:
		await RenderingServer.frame_post_draw
		if game.war_step.job>=0: break
	check(game.war_step.job>=0,"Nueva tarea al reanudar")
	game.saves.manual()
	check(game.war_step.job<0 and game.saves.flush(),"Guardar mientras avanza el mundo")
	game.paused=true
	var saved:=sim.tick
	check(game.saves.load_slot(game.saves.active_id,"manual"),"Recarga manual")
	game.paused=true
	check(game.sim.tick==saved and game.sim.routes.total()==8000 and game.sim.routes.balanced(),"Reservas y población a la vuelta")
	print("PAUSA Y GUARDADO · ",step," → ",saved," · recuperados ",game.sim.routes.total()," · errores ",errors)
	game.saves.enabled=false
	await finish_test()
