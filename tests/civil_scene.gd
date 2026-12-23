extends "res://tests/strategy_scene.gd"

func _run():
	folder="res://docs/pruebas/civiles/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/estrategia-civiles-")+str(int(Time.get_unix_time_from_system()*1e6))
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
	var who:=-1
	for i in 70:
		sim.advance()
		for shot in f.shots:
			if shot[7]==4 and sim.tick-shot[4]==2: who=shot[0]
		if who>=0: break
	check(who>=0,"Lanzamiento de piedra en el ejemplo")
	if who<0: quit(1); return
	var r:=n.realms
	for pair in [Vector2i(0,1),Vector2i(2,3)]:
		r._change(pair,t.family.clock,48-r.ties[pair].score,"Prueba de alianzas")
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Evacuación de Sauceda"
	var g:=game.guide
	g.clear()
	g.camp_open=false
	game.paused=true
	game.visit_town(t.number)
	game.follow=game.population+who
	game.camp_view=false
	game.zoom=10.
	game.target_zoom=10.
	game.focus=t.people[who].service.position+Vector3.UP
	game.yaw=.45
	await snap("piedras")
	check(game.camp.battle.stones.has(who),"Piedra visible en vuelo")
	game.follow=-1
	g.clear()
	g.camp_open=false
	game.zoom=125.
	game.target_zoom=125.
	game.yaw=.14
	game.focus=Vector3(0,1,0)
	var base:=n.territory.colors.duplicate()
	var before:=var_to_bytes(States.capture(sim))
	option("allies")
	await snap("alianzas")
	check(g.show_land and not g.routes_open and game.political_option("allies"),"Activación directa de territorios por alianzas")
	var view:=game.political_view
	var colors:=view.colors
	check(colors[0]==colors[1] and colors[2]==colors[3] and colors[1]!=colors[2],"Dos alianzas y dos colores")
	var shared:=view.image.get_data()
	key(KEY_M)
	key(KEY_9)
	await snap("atlas-alianzas")
	check(game.atlas.palette.colors==colors and game.atlas.layers.has(8),"Atlas con los mismos grupos")
	var atlas:=game.atlas.images[8].get_data()
	key(KEY_M)
	option("allies")
	await snap("reinos")
	check(view.colors==base and shared!=view.image.get_data(),"La textura recupera los colores originales")
	key(KEY_M)
	await snap("atlas-reinos")
	check(game.atlas.palette.colors==base and game.atlas.images[8].get_data()!=atlas,"Atlas actualizado tras desmarcar")
	key(KEY_M)
	option("allies")
	game._process(.2)
	check(before==var_to_bytes(States.capture(sim)),"Sin alterar fronteras, pactos ni estado del mundo")
	check(States.restore(States.capture(sim))!=null,"Mundo válido con alianzas")
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Partida guardada en plena evacuación")
	print("ESCENA | errores ",errors)
	quit(int(errors>0))
