extends "res://tests/toolbar_scene.gd"

const Bridge=preload("res://render/bridge.gd")

func _run():
	folder="res://build/lab/paz/apuntado/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=preload("res://tests/bridge_fire.gd").bridge(true)
	check(sim!=null,"Las dos islas terminan su puente")
	if not sim:
		await finish_test()
		return
	var t:=sim.town
	for village in sim.routes.towns:
		if village.crossing.seaway: t=village
	var deck:=t.crossing
	check(deck.seaway and deck.seaway.complete(),"Puente diagonal terminado")
	if errors:
		await finish_test()
		return
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.hint=0.
	game.hour=.36
	var g:=game.guide
	g.clear()
	g.camp_open=false
	g.opened=false
	g.show_names=false
	g.show_land=false
	var mid:=deck.length()/2
	game.focus=deck.deck_point(t,mid)
	game.target_zoom=24.
	game.zoom=game.target_zoom
	for angle in [.28,1.5,3.9]:
		game.yaw=angle
		await frame()
		await frame()
		var tested:=0
		for i in range(2,deck.length()-1):
			var point:=deck.deck_point(t,i)
			var top:=Bridge.surface_point(t,i)
			var screen:=game.camera.unproject_position(top)
			if not root.get_visible_rect().has_point(screen): continue
			tested+=1
			check(g._deck_target(screen,g.ground_point(screen),false).is_equal_approx(point),"Centro visible del tramo %d con giro %.2f"%[i,angle])
			screen=game.camera.unproject_position(point)
			check(g._deck_target(screen,g.ground_point(screen),false).is_equal_approx(point),"Celda del tramo %d con giro %.2f"%[i,angle])
		check(tested>10,"Hay suficientes tramos visibles")
		var a:=Bridge.surface_point(t,mid)
		var b:=Bridge.surface_point(t,mid+1)
		var across:=(b-a).cross(Vector3.UP).normalized()
		var side:=game.camera.unproject_position(a.lerp(b,.25)+across*.72)
		var water:=game.camera.unproject_position(a.lerp(b,.25)+across*2.)
		check(g._deck_target(side,g.ground_point(side),false)!=Vector3.INF,"Borde del tablero")
		check(g._deck_target(water,g.ground_point(water),false)==Vector3.INF,"El agua junto al puente sigue accesible")
		print("Comprobados ",tested," tramos con giro ",angle)
	var bar:=game.toolbar
	var mark:=game.camera.unproject_position(Bridge.surface_point(t,mid))
	var target:=deck.deck_point(t,mid)
	check(g.ground_cell(mark)!=deck.cell(mid),"La perspectiva distingue el puente elevado del fondo")
	menu(bar.ARMS,KEY_F17)
	click(mark)
	await frame()
	check(sim.weather.last_cell==deck.cell(mid) and sim.weather.manual_point.is_equal_approx(target),"Rayo en el tramo elegido")
	check(game.weather_view.anchor.distance_to(game.camera.unproject_position(target))<1.,"Rayo visible sobre la cubierta")
	check(deck.gaps.has(mid) and deck.burning() and g.message.contains("puente"),"El rayo abre la cubierta")
	await shot("rayo")
	check(g._deck_target(mark,g.ground_point(mark),false)==Vector3.INF,"El hueco deja pasar el rayo hasta el agua")
	check(g._deck_target(mark,g.ground_point(mark),true).is_equal_approx(target),"Apagar detecta el hueco")
	menu(bar.ARMS,KEY_F16)
	click(mark)
	check(not deck.burning(),"Apagar la brecha")
	for i in 10: await frame(.04)
	await shot("apagado")
	var next:=mid+6
	menu(bar.ARMS,KEY_F15)
	click(game.camera.unproject_position(Bridge.surface_point(t,next)))
	check(deck.gaps.has(next) and deck.burning() and g.message.contains("puente"),"Incendio en un tramo concreto")
	await frame(.08)
	await shot("incendio")
	await _river()
	print("APUNTADO PUENTE · errores ",errors)
	await finish_test()

func _river():
	var river:=States.restore(Store._read("res://examples/culturas.sav",true).snapshot.world)
	game._generate(river,States.capture_view(game))
	game._free_camera()
	game.paused=true
	for local in river.routes.towns:
		var bridge:=local.crossing
		if bridge.span==Vector2i.ZERO: continue
		var i:=bridge.length()/2
		var target:=bridge.deck_point(local,i)
		game.focus=target
		game.zoom=18.
		game.target_zoom=game.zoom
		game.yaw=.95
		await frame()
		menu(game.toolbar.ARMS,KEY_F17)
		click(game.camera.unproject_position(target))
		check(bridge.gaps.has(i) and river.weather.manual_point.is_equal_approx(target),"Rayo en un puente fluvial")
		return
	check(false,"Falta el puente fluvial")
