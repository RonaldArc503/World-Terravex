extends "res://tests/save_session.gd"

func _snap(label:String):
	for i in 3:
		game._process(.033)
		await process_frame
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/lab/barra/"+label+".png"))

func _run():
	game=Scene.new()
	game.options.size=144
	game.save_folder=folder
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(.01)
	var session:=game.saves
	var store:=session.store
	var menu:=session.menu
	var original:=session.active_id
	session.manual()
	verify(session.flush() and session.checkpoint(),"Guardado inicial aislado")
	session.manual()
	verify(session.flush(),"Respaldo manual")
	key(KEY_F9)
	await press("new")
	var first:=menu.seed_box.text
	await press("roll")
	verify(first!=menu.seed_box.text and int(menu.seed_box.text)!=game.world_seed,"Semilla distinta")
	menu.name_box.text="Pradera de los lagos"
	if menu.generation.rivers==0: await press("+rivers")
	for i in menu.generation.rivers: await press("-rivers")
	for i in 3: await press("+lakes")
	for i in 5: await press("-size")
	await press("roll")
	verify(menu.generation.rivers==0 and menu.generation.lakes==3 and menu.name_box.text=="Pradera de los lagos","Conserva nombre y opciones manuales")
	await _snap("semillas-formulario")
	await press("confirm")
	var lake_id:=session.active_id
	verify(lake_id!=original and game.map.channels.is_empty() and game.map.ponds.size()==3,"Tres lagos y ningún río")
	if game.map.ponds.is_empty():
		quit(1)
		return
	game.guide.timeout=0.
	game._overview()
	game.zoom=game.target_zoom
	await _snap("semillas-lagos")
	var pond:=game.map.ponds[0]
	game._free_camera()
	game.focus=Vector3(pond.x,game.map.LAKE_LEVEL,pond.y)
	game.target_zoom=43.
	game.zoom=43.
	await _snap("semillas-orilla")
	key(KEY_F9)
	await press("new")
	menu.name_box.text="Llanura"
	for i in menu.generation.rivers: await press("-rivers")
	for i in menu.generation.lakes: await press("-lakes")
	for i in 5: await press("-size")
	await press("confirm")
	var active:=session.active_id
	verify(game.map.channels.is_empty() and game.map.ponds.is_empty(),"Mundo seco")
	game._overview()
	game.zoom=game.target_zoom
	game.guide.timeout=0.
	await _snap("semillas-seco")
	key(KEY_F9)
	verify(not session.delete_world(active) and not store.trash_world("../"),"Activa y rutas ajenas protegidas")
	var idx:=menu.entries.find_custom(func(w):return w.id==original)
	await press("row"+str(idx))
	await _snap("semillas-lista")
	await press("delete")
	await _snap("semillas-eliminar")
	await press("back_form")
	verify(store.list_worlds().size()==3 and menu.mode=="list","Cancelar mantiene los tres mundos")
	await press("delete")
	await press("confirm")
	print("Eliminación · ",menu.status)
	verify(not DirAccess.dir_exists_absolute(folder.path_join(original)) and store.list_worlds().size()==2 and menu.entries.size()==2,"Solo se retira la partida de prueba seleccionada")
	verify(session.active_id==active and store.read(active,"auto").has("snapshot") and store.read(lake_id,"auto").has("snapshot"),"Se conservan la activa y la partida vecina")
	if menu.mode=="list":
		idx=menu.entries.find_custom(func(w):return w.id==lake_id)
		await press("row"+str(idx))
		await press("load_auto")
		await press("confirm")
		verify(session.active_id==lake_id and game.map.ponds.size()==3,"Cargar partida tras eliminar otra")
	print("MENÚ DE SEMILLAS · errores ",errors)
	quit(int(errors>0))
