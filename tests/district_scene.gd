extends "res://tests/culture_scene.gd"

func load_ward(label:String) -> bool:
	var path:="res://build/lab/barrios/"+label+".bin"
	if not FileAccess.file_exists(path):
		check(false,"Falta "+path)
		return false
	var item:Array=bytes_to_var(FileAccess.get_file_as_bytes(path))
	var sim:=States.restore(item[1])
	if not sim:
		check(false,"Restaurar "+label)
		return false
	if label=="patio":
		for i in 14: sim.advance()
	game.guide.clear()
	var view:=States.capture_view(game)
	view.settlement=item[0]
	game._generate(sim,view)
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Barrios"
	game.visit_town(item[0])
	game._process(0.)
	menu(game.toolbar.REALMS,KEY_8)
	check(game.guide.realm_panel.districts,"Barrios desde el menú superior")
	game.zoom=game.target_zoom
	game._process(0.)
	return true

func arrivals():
	var sample:=preload("res://persistence/save_store.gd")._read("res://examples/navegacion.sav",true)
	var sim:=States.restore(sample.snapshot.world)
	var t:=sim.town
	for i in 88-t.living.size(): check(sim.place(States.Sim.HUMAN,t.site.store),"Llegada")
	game.guide.clear()
	var view:=States.capture_view(game)
	view.settlement=0
	game._generate(sim,view)
	game.visit_town(0)
	game.zoom=game.target_zoom
	game._process(0.)
	await snap("llegadas")
	for i in 900: sim.advance()
	await snap("reparto")

func _run():
	folder="res://docs/pruebas/barrios/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/barrios-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	if not load_ward("patio"):
		quit(1)
		return
	await snap("patio")
	var tech:=game.guide.town.tech
	check(not tech.bows.is_empty() and not tech.swords.is_empty(),"Arqueros y caballeros con equipo real")
	var panel:=game.guide.realm_panel
	var data:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	var slot:=game.saves.active_id
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado manual en el patio")
	if "--example" in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(game.save_folder+"/"+slot+"/manual.sav",ProjectSettings.globalize_path("res://examples/barrios.sav"))==OK,"Ejemplo de barrios")
	click(panel.buttons.well.get_center())
	game.zoom=game.target_zoom
	await snap("pozo")
	check(game.saves.load_slot(slot,"manual"),"Recuperar patio")
	game._process(0.)
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Misma ciudad, tropa y vista")
	menu(game.toolbar.SETTINGS,KEY_7)
	game._process(0.)
	check(game.saves.active_id!=slot and panel.districts and game.paused,"Copia independiente desde Partida")
	open_tab(game.toolbar.REALMS,"Desarrollo")
	await snap("menu")
	click(game.toolbar.items[KEY_8].get_center())
	if not load_ward("barrios"):
		quit(1)
		return
	await snap("plaza")
	for action in ["well","well","tower","tower","yard","neighborhood","military","technology","districts"]:
		if not panel.buttons.has(action):
			check(false,"Sin acceso a "+action)
			continue
		click(panel.buttons[action].get_center())
		if action=="tower" or action=="well": check(panel.well_index>=0,"Recorrer los pozos")
		game.zoom=game.target_zoom
		await snap({"neighborhood":"barrios","well":"agua","tower":"torre","yard":"dianas","military":"ejercitos","technology":"tecnologia","districts":"distrito"}[action])
	check(panel.districts and panel.well_index==-1 and panel.tower_index==-1,"Regreso al patio")
	click(panel.buttons[1].get_center())
	game.zoom=game.target_zoom
	await snap("vecina")
	check(panel.districts and game.guide.town.number==1,"Cambiar de aldea")
	if load_ward("batalla"):
		await snap("defensa")
		click(panel.buttons.military.get_center())
		game.zoom=game.target_zoom
		await snap("guerra")
		click(panel.buttons.follow.get_center())
		game.zoom=game.target_zoom
		await snap("batalla")
		check(not game.camp.battle.arrows.is_empty(),"Flechas en combate")
	await arrivals()
	print("ESCENA DE BARRIOS | errores ",errors)
	quit(1 if errors else 0)
