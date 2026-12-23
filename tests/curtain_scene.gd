extends "res://tests/realm_scene.gd"

func _run():
	folder="res://docs/pruebas/muros/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/murallas-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var store=preload("res://persistence/save_store.gd")
	var sim:=States.restore(store._read("res://examples/estrategia.sav",true).snapshot.world)
	var n:=sim.routes
	var t:=n.towns[2]
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Paso de Olmeda"
	game.guide.clear()
	game.guide.camp_open=false
	game.paused=true
	game.follow=-1
	game.camp_view=false
	game.focus=t.point(Vector2i(-24,-14))
	game.zoom=23.
	game.target_zoom=23.
	game._process(0.)
	var camp=game.camps[t.number]
	var before=camp.walls[1].mesh
	for j in 90: sim.advance()
	await snap("olmeda")
	check(t.works.gates[1].has("link") and camp.walls[1].mesh!=before,"Construcción visible en el campamento")
	var detail=camp.walls[1].mesh
	camp.set_far(true)
	game._process(0.)
	camp.set_far(false)
	game._process(0.)
	check(camp.walls[1].mesh==detail,"Se conserva la unión al volver del mapa")
	# Let the camera finish easing to the ground before comparing two paused saves.
	for j in 3: game._process(.75)
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Partida con dos frentes y la muralla conectada")
	var front:Dictionary=n.strategy.fronts[0]
	var p=sim.town.people[front.party[0]]
	game.focus=p.service.position if p.service.joined>=0 else p.current
	game.zoom=19.
	game.target_zoom=19.
	await snap("combate")
	for j in 32: sim.advance()
	await snap("avance")
	print("ESCENA | errores ",errors)
	quit(int(errors>0))
