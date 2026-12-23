extends "res://tests/realm_scene.gd"

func toggle(name:String):
	menu(game.toolbar.REALMS,name)
	if game.toolbar.opened>=0: click(Vector2(3,400))
	game._process(0.)

func _run():
	folder="res://docs/pruebas/territorios/"
	if "--lab" in OS.get_cmdline_user_args():
		folder="res://build/lab/territorios/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/territorios-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	menu(game.toolbar.SETTINGS,KEY_EQUAL)
	game._process(0.)
	game.guide.clear()
	game.guide.camp_open=false
	game.camp_view=false
	game.follow=-1
	game.zoom_point=true
	game.zoom_cursor=Vector2.ZERO
	game.focus=Vector3(-5.,2.,13.)
	game.yaw=.47
	game.zoom=66.
	game.target_zoom=game.zoom
	var g:=game.guide
	var net:=game.sim.routes
	var grid:=net.territory
	print("Dominios ",grid.crowns," · superficies ",grid.sizes)
	game._process(.75)
	await snap("valle")
	var badge_clock:=g.strategy_panel.clock
	var natural:=root.get_texture().get_image()
	check(not g.show_land and not g.show_boundaries and g.show_names,"Vista original")
	toggle("land")
	check(g.show_land and g.show_boundaries and not g.routes_open,"Vista territorial sin rutas")
	await snap("territorios")
	if "--example" in OS.get_cmdline_user_args():
		game.sim.routes.territory.active=true
		game.saves.title="Territorios"
		menu(game.toolbar.SETTINGS,KEY_F5)
		check(game.saves.flush(),"Guardar el valle")
		var sample:=game.save_folder+"/"+game.saves.active_id+"/manual.sav"
		check(DirAccess.copy_absolute(sample,ProjectSettings.globalize_path(game.saves.TERRITORY))==OK,"Crear ejemplo territorial")
	var coloured:=root.get_texture().get_image()
	check(natural.get_data()!=coloured.get_data(),"Relleno visible")
	var fixed:=game.focus
	game.zoom=76.
	game.target_zoom=game.zoom
	await snap("panorama")
	check(game.camp.far and not game.camp.detail_meshes.is_empty(),"Vista lejana con detalle reservado")
	check(game.focus==fixed,"La vista territorial conserva el foco al alejarse")
	game.zoom=66.
	game.target_zoom=game.zoom
	await snap("regreso")
	check(not game.camp.far and game.camp.detail_meshes.is_empty(),"Volver al detalle")
	check(coloured.get_data()==root.get_texture().get_image().get_data(),"El zoom conserva cada píxel de la escena")
	open_tab(game.toolbar.REALMS,"Territorio")
	await snap("menu")
	toggle("land")
	# The crossed swords animate on the HUD clock even when the world is paused.
	g.strategy_panel.clock=badge_clock-.75
	await snap("apagado")
	check(natural.get_data()==root.get_texture().get_image().get_data(),"Mismos píxeles al desactivar la vista")
	toggle("land")
	toggle("names")
	check(not g.show_names,"Nombres ocultos")
	toggle("lines")
	await snap("relleno")
	check(not g.show_boundaries and g.show_land and g.tags.labels.is_empty(),"Sin líneas ni nombres")
	toggle("land")
	await snap("natural")
	check(not g.show_land and not g.show_boundaries,"Sin superposición")
	toggle("lines")
	await snap("fronteras")
	check(not g.show_land and g.show_boundaries,"Solo fronteras")
	toggle("land")
	toggle("names")
	toggle("info")
	check(g.realm_panel.territorial,"Información desde el menú")
	toggle("info")
	check(not g.realm_panel.territorial,"Cerrar información")
	var t:=net.towns[1]
	game.zoom=42.
	game.target_zoom=game.zoom
	game.focus=t.center()+Vector3(cos(game.yaw),0.,-sin(game.yaw))*11.
	await snap("sauceda")
	var pixel:=game.camera.unproject_position(t.point(t.site.store))
	check(grid.at(g.ground_cell(pixel))==1,"Casilla en Sauceda")
	click(pixel)
	check(g.realm_panel.territorial and g.town.number==1,"Selección por clic")
	await snap("informacion")
	for i in 5:
		menu(game.toolbar.SPEED,1+(i+1)%5)
		game._process(0.)
		check(g.speed==1+(i+1)%5 and States.valid_view(States.capture_view(game),game.sim),"Velocidad "+str(i))
	for j in 40: game.sim.advance()
	game._process(.5)
	game._process(.5)
	var slot:=game.saves.active_id
	var original:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado")
	toggle("land")
	check(game.saves.load_slot(slot,"manual"),"Cargar vista política")
	game._process(0.)
	check(original==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Restauración exacta de área, vista y selección")
	await snap("carga")
	menu(game.toolbar.SETTINGS,KEY_BACKSLASH)
	game._process(0.)
	check(game.paused and g.show_land and g.show_boundaries and not g.routes_open and game.saves.active_id!=slot,"Ejemplo independiente en pausa")
	menu(game.toolbar.SETTINGS,KEY_F7)
	game._process(0.)
	g.clear()
	g.camp_open=false
	toggle("land")
	var realm:=game.sim.routes
	game.inspect_territory(1,realm.towns[1].site.store)
	game._frame_routes()
	game.zoom=game.target_zoom
	await snap("reino")
	check(realm.territory.crowns[1]==0 and realm.towns[1].culture.livery==realm.towns[0].culture.livery,"Dos administraciones bajo la misma corona")
	if g.realm_panel.buttons.has("linked0"):
		click(g.realm_panel.buttons.linked0.get_center())
		check(g.realm_panel.territorial and g.town.number==0,"Visitar aldea vinculada")
	else: check(false,"Falta la aldea vinculada")
	print("ESCENA TERRITORIAL | errores ",errors)
	quit(1 if errors else 0)
