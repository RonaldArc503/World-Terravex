extends "res://tests/houses_scene.gd"

func load_case(label:String,seat:int):
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/165/"+label+".bin")))
	if not sim:
		push_error("Ejecutar primero tests/court.gd")
		quit(1)
		return
	game._generate(sim,States.capture_view(game))
	game.paused=true
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.show_land=true
	game.guide.show_boundaries=true
	game.guide.show_names=true
	game.hint=0.
	_zoom(sim.routes.towns[seat].point(sim.routes.towns[seat].site.store),48.)

func _run():
	folder="res://docs/pruebas/165/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/165/ui")
	root.add_child(game)
	game.set_process(false)
	load_case("imperio",1)
	var g:=game.guide
	_zoom(Vector3.ZERO,150.)
	await snap("imperio")
	_tags("Imperio")
	check(g.tags.captions.get(1,"").begins_with("Imperio ") and g.tags.labels.size()==1,"Jerarquía imperial")
	if not g.tags.labels.has(1): quit(1);return
	click(g.tags.labels[1].get_center())
	await snap("censo")
	var panel:=g.realm_panel
	if not panel.buttons.has("court"): push_error("Sin acceso a la corte");quit(1);return
	click(panel.buttons.court.get_center())
	await snap("corona")
	check(panel.court_open and panel.royal.page==0,"Acceso por la etiqueta")
	var h:Dictionary=game.sim.routes.realms.court.houses[1]
	var law:int=h.law
	for j in range(1,5):
		click(panel.buttons["court_"+str(j)].get_center())
		await snap(["","rasgos","linaje","vasallos","anales"][j])
		check(panel.royal.page==j,"Pestaña "+str(j))
		if j==2:
			click(panel.buttons.court_law.get_center())
			check(h.law==(law+1)%3,"Cambio de ley")
	click(panel.buttons.population.get_center())
	check(not panel.court_open,"Regreso al censo")
	for case in [["campaña",0],["sucesión",0],["rebelión",1],["coalición",2]]:
		load_case(case[0],case[1])
		game.inspect_house(case[1])
		panel.court_open=true
		panel.royal.select(g,"court_4" if case[0]=="sucesión" else "court_3")
		await snap(case[0])
		check(panel.buttons.has("population"),"Corte de "+case[0])
		if panel.buttons.has("court_more"):
			click(panel.buttons.court_more.get_center())
			check(panel.royal.offset==1,"Paginación")
	print("ESCENA DE CORTES | errores ",errors)
	quit(int(errors>0))
