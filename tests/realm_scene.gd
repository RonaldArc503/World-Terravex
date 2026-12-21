extends "res://tests/route_scene.gd"

func menu(group:int,code:int):
	click(game.toolbar.headers[group].get_center())
	check(game.toolbar.items.has(code),"Menú "+str(code))
	if game.toolbar.items.has(code): click(game.toolbar.items[code].get_center())

func _run():
	folder="res://docs/pruebas/reinos/"
	game=Scene.new()
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/reinos-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	click(game.toolbar.headers[6].get_center())
	check(game.paused,"Pausa por clic")
	click(game.toolbar.headers[7].get_center())
	check(game.guide.speed==2,"Velocidad por clic")
	click(game.toolbar.headers[1].get_center())
	await snap("menu")
	click(game.toolbar.items[KEY_L].get_center())
	check(game.guide.family_open,"Familias")
	menu(1,KEY_V)
	check(game.guide.routes_open,"Rutas desde la barra")
	menu(5,KEY_F8)
	check(game.sim.routes.total()==55,"Copia del ejemplo anterior")
	var previous:=game.saves.active_id
	var before:=var_to_bytes(States.capture(game.sim))
	click(game.toolbar.headers[2].get_center())
	game.zoom=game.target_zoom
	await snap("concejos")
	check(game.guide.realms_open,"Reinos por clic")
	var file:="res://build/lab/reinos.bin"
	if not FileAccess.file_exists(file):
		print("Falta el ensayo de 115 años")
		quit(1)
		return
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes(file)))
	var view:=States.capture_view(game)
	game._generate(sim,view)
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Reinos"
	game.visit_town(sim.routes.realms.seats[0].capital)
	click(game.toolbar.headers[2].get_center())
	game.zoom=game.target_zoom
	game._process(0.)
	await snap("reinos")
	var panel:=game.guide.realm_panel
	var baseline:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	menu(5,KEY_F5)
	check(game.saves.flush(),"Manual por menú")
	var id:=game.saves.active_id
	var path:=game.save_folder+"/"+id+"/manual.sav"
	if "--example" in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(path,ProjectSettings.globalize_path("res://examples/reinos.sav"))==OK,"Ejemplo reproducible")
	click(panel.buttons.older.get_center())
	check(panel.offset==5,"Paginación")
	await snap("cronica")
	click(panel.buttons.territory.get_center())
	check(game.atlas.visible and game.atlas.selected==8,"Fronteras")
	await snap("atlas")
	check(root.get_texture().get_image().get_size()==Vector2i(768,432),"Resolución interna")
	for i in 9:
		click(game.atlas.origin+Vector2(450,63+i*24))
		check(game.atlas.selected==i,"Capa "+str(i+1))
	click(game.atlas.origin+Vector2(602,27))
	check(not game.atlas.visible,"Salir del atlas")
	click(panel.buttons[1].get_center())
	await snap("sauceda")
	var monarch:int=game.sim.routes.realms.seats[0].leader
	click(panel.buttons.monarch.get_center())
	check(game.follow==game.population+monarch,"Ir desde el concejo a la reina")
	click(game.toolbar.headers[2].get_center())
	game.zoom=game.target_zoom
	await process_frame
	await RenderingServer.frame_post_draw
	click(panel.buttons[2].get_center())
	await snap("diplomacia")
	check(game.guide.town.number==2,"Selección de otra aldea")
	click(panel.buttons.leader.get_center())
	check(game.follow>=game.population and game.guide.family_open,"Seguir al gobernante")
	game.zoom=game.target_zoom
	await snap("gobernante")
	for j in 50: game.sim.advance()
	check(game.saves.load_slot(id,"manual"),"Carga del guardado manual")
	await snap("restaurado")
	check(baseline==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Modelo y vista idénticos")
	var a:=Image.load_from_file(folder+"reinos.png")
	var b:=Image.load_from_file(folder+"restaurado.png")
	var diff:=0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x,y)!=b.get_pixel(x,y): diff+=1
	check(diff==0,"Mismos píxeles tras cargar")
	print("Píxeles diferentes ",diff)
	menu(5,KEY_F7)
	check(game.saves.active_id!=id and game.guide.realms_open and game.sim.tick==41400,"Ejemplo independiente por menú")
	check(game.saves.load_slot(previous,"auto") and before==var_to_bytes(States.capture(game.sim)),"Retorno a la copia previa")
	menu(5,KEY_F9)
	check(game.saves.menu.visible,"Menú de partidas")
	print("ESCENA DE REINOS | errores ",errors)
	quit(1 if errors else 0)
