extends "res://tests/culture_scene.gd"

func load_sample(label:String,follow:=true) -> bool:
	var prefix:="192_31416_" if label in ["pesca","captura"] else ""
	var path:="res://build/lab/fluvial/"+prefix+label+".bin"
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
	game.saves.title="Navegación"
	game.visit_town(item[0])
	game._process(0.)
	menu(game.toolbar.WORLD,KEY_0)
	check(game.guide.port_open,"Puerto desde el menú superior")
	if follow: game.view_boat()
	game.zoom=game.target_zoom
	game._process(0.)
	return true

func _run():
	folder="res://docs/pruebas/fluvial/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/fluvial-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	if not load_sample("comercio"):
		quit(1)
		return
	await snap("comercio")
	var panel:=game.guide.harbor
	var t:=game.guide.town
	var data:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	var slot:=game.saves.active_id
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado manual en el río")
	if "--example" in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(game.save_folder+"/"+slot+"/manual.sav",ProjectSettings.globalize_path("res://examples/navegacion.sav"))==OK,"Ejemplo de navegación")
	click(panel.buttons.port.get_center())
	game.zoom=game.target_zoom
	await snap("muelle")
	check(not panel.tracking,"Volver al puerto")
	click(panel.buttons.follow.get_center())
	game.zoom=game.target_zoom
	game.paused=false
	var start:=game.focus
	for j in 45: game._process(.04)
	game.paused=true
	check(panel.tracking and game.focus.distance_to(start)>1.,"Seguir barco en movimiento")
	await snap("viaje")
	drag(Vector2(330,175),Vector2(45,12))
	check(not panel.tracking,"Arrastrar suelta el seguimiento")
	game._process(0.)
	check(game.saves.load_slot(slot,"manual"),"Recuperar travesía")
	game._process(0.)
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Mismo barco, vista y tripulación")
	open_tab(game.toolbar.SETTINGS,"Ejemplos")
	await snap("menu")
	click(game.toolbar.items[KEY_9].get_center())
	game._process(0.)
	check(game.saves.active_id!=slot and panel.tracking and game.guide.port_open and game.paused,"Copia independiente en el menú")
	click(panel.buttons.routes.get_center())
	game.zoom=game.target_zoom
	await snap("ruta")
	for name in ["astillero","pesca","captura","colonos","ribera"]:
		if not load_sample(name,name not in ["astillero","ribera"]): break
		await snap(name)
		if name=="captura":
			var h:=game.guide.town.port
			for tick in h.duration: game.sim.advance()
			game._process(0.)
			check(h.ready() and panel._foundation(game.guide.town).contains("habitantes"),"El puerto muestra el requisito pendiente para fundar")
			await snap("reservas")
		if name=="colonos":
			click(panel.buttons.routes.get_center())
			game.zoom=game.target_zoom
			await snap("expedicion")
	if game.sim.routes.towns.size()==4:
		click(panel.buttons[1].get_center())
		check(game.guide.town.number==1,"Cambiar de puerto")
		menu(game.toolbar.REALMS,KEY_0)
		menu(game.toolbar.REALMS,KEY_K)
		game.zoom=game.target_zoom
		await snap("gobierno")
		click(game.guide.realm_panel.buttons[3].get_center())
		await snap("concejo")
		check(game.guide.town.number==3,"Representación de la colonia en los reinos")
		click(game.guide.realm_panel.buttons.territory.get_center())
		await snap("fronteras")
		check(game.atlas.visible and game.atlas.selected==8,"Cuarta aldea en el atlas")
	print("ESCENA FLUVIAL | errores ",errors)
	quit(1 if errors else 0)
