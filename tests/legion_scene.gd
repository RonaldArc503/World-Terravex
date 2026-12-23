extends "res://tests/realm_scene.gd"

func _run():
	folder="res://docs/pruebas/legion/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/estrategia-legion-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var store=preload("res://persistence/save_store.gd")
	var sim:=States.restore(store._read("res://examples/estrategia.sav",true).snapshot.world)
	var n:=sim.routes
	var f:Dictionary=n.strategy.fronts[0]
	var t:=n.towns[f.dest]
	var test:=preload("res://simulation/legion_benchmark.gd").new()
	test.deploy(n,1000)
	game._generate(sim,States.capture_view(game))
	game.guide.clear()
	game.guide.camp_open=false
	game.paused=true
	game.follow=-1
	game.camp_view=true
	game.focus=test.Combat.arena(t)+Vector3.UP
	game.focus.z-=8.
	game.yaw=.07
	game.zoom=42.
	game.target_zoom=42.
	for j in 8: sim.advance()
	await snap("mil")
	var batch=game.camp.battle.formation
	check(batch.count>=1000,"Más de mil soldados visibles en una sola malla")
	game.yaw=.37
	game.focus=test.Combat.arena(t)+Vector3.UP
	game.zoom=18.
	game.target_zoom=18.
	for j in 39: sim.advance()
	await snap("contacto")
	check(batch.count>900,"Siguen en escena durante el contacto")
	game.zoom=85.
	game.target_zoom=85.
	game._process(.1)
	check(batch.batch.visible_instance_count==0,"Sin duplicados en la vista de mapa")
	# Resume an unmodified example, including real supply records, for the
	# two-process save test. The synthetic reinforcements are never saved.
	var sample:=States.restore(store._read("res://examples/estrategia.sav",true).snapshot.world)
	for j in 55: sample.advance()
	game._generate(sample,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="La defensa de Sauceda"
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.show_land=true
	game.guide.show_boundaries=true
	game.paused=true
	game.follow=-1
	game.camp_view=true
	game.focus=sample.routes.towns[1].point(sample.routes.towns[1].site.store)+Vector3.UP
	game.zoom=31.
	game.target_zoom=31.
	await snap("barrios")
	var state:=States.capture(sample)
	var copy:=States.restore(state)
	check(copy!=null and copy.routes.territory.control==sample.routes.territory.control and not sample.routes.strategy.districts.is_empty(),"Mismos distritos al reabrir")
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado con invasión activa")
	print("ESCENA | errores ",errors)
	quit(int(errors>0))
