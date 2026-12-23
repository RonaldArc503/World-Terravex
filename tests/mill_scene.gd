extends "res://tests/culture_scene.gd"

func open_sample(label:String,source:="31415-192-26") -> bool:
	var path:="res://build/lab/molinos/"+source+"/"+label+".bin"
	if not FileAccess.file_exists(path):
		check(false,"Falta "+path)
		return false
	var item:Array=bytes_to_var(FileAccess.get_file_as_bytes(path))
	var sim:=States.restore(item[1])
	if not sim:
		check(false,"Restaurar "+label)
		return false
	game.guide.clear()
	var view:=States.capture_view(game)
	view.settlement=item[0]
	game._generate(sim,view)
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Molino"
	game.visit_town(item[0])
	game._process(0.)
	menu(game.toolbar.REALMS,KEY_COMMA)
	check(game.guide.realm_panel.milling,"Panel desde el menú")
	game.zoom=game.target_zoom
	game._process(0.)
	return true

func _run():
	folder="res://docs/pruebas/molinos/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/molinos-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	if not open_sample("molino"):
		quit(1)
		return
	await snap("molino")
	var panel:=game.guide.realm_panel
	var data:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	var slot:=game.saves.active_id
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardar molino")
	if "--example" in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(game.save_folder+"/"+slot+"/manual.sav",ProjectSettings.globalize_path("res://examples/molinos.sav"))==OK,"Ejemplo")
	var angle:=game.camp.sails.rotation.z
	game._process(.4)
	check(angle==game.camp.sails.rotation.z,"Pausa de las aspas")
	game.paused=false
	for i in 14: game._process(.05)
	game.paused=true
	check(absf(angle-game.camp.sails.rotation.z)>.05,"Aspas animadas")
	await snap("giro")
	for action in ["oven","silo","districts","milling","visit"]:
		if not panel.buttons.has(action):
			check(false,"Acceso a "+action)
			continue
		click(panel.buttons[action].get_center())
		game.zoom=game.target_zoom
		await snap({"oven":"panaderia","silo":"silo","districts":"patio","milling":"regreso","visit":"aldea"}[action])
	var mill:=game.guide.town.mill
	var center:=mill.base(game.guide.town,0)+Vector3.UP*2.3
	game.focus=center
	game.zoom=13.
	game.target_zoom=13.
	game._process(0.)
	await process_frame
	game.camp_view=false
	game.guide.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(game.guide.tags.labels.has(0) and not game.guide.routes_open,"Nombre al acercarse al molino sin rutas")
	click(game.camera.unproject_position(center))
	check(panel.milling,"Seleccionar molino desde el mapa")
	check(game.saves.load_slot(slot,"manual"),"Recuperar molino")
	game._process(0.)
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Molienda, cámara y trabajadores idénticos")
	menu(game.toolbar.SETTINGS,KEY_PERIOD)
	game._process(0.)
	check(game.saves.active_id!=slot and panel.milling and game.paused,"Ejemplo independiente")
	await process_frame
	await process_frame
	open_tab(game.toolbar.REALMS,"Desarrollo")
	await snap("menu")
	check(game.toolbar.items.has(KEY_COMMA),"Acceso a molino tras volver al juego")
	if game.toolbar.items.has(KEY_COMMA): click(game.toolbar.items[KEY_COMMA].get_center())
	if open_sample("obra"): await snap("obra")
	if open_sample("horno"):
		await process_frame
		await process_frame
		click(panel.buttons.oven.get_center())
		game.zoom=game.target_zoom
		await snap("horno")
	if open_sample("molino","antes"):
		await snap("antigua")
		game.visit_town(0)
		game.zoom=game.target_zoom
		await snap("barrios")
	if open_sample("molino","31415-384-82"):
		await snap("aspas")
		game.visit_town(0)
		game.zoom=game.target_zoom
		await snap("expansion")
		var widescreen:=game.guide.town
		game.focus=widescreen.center()+Vector3.UP+Vector3(cos(game.yaw),0.,-sin(game.yaw))*4.2
		game.target_zoom=24.
		game.zoom=game.target_zoom
		await snap("calles")
		game.view_landmark("neighborhood")
		game.zoom=game.target_zoom
		await snap("afueras")
	print("ESCENA DE MOLINOS | errores ",errors)
	quit(1 if errors else 0)
