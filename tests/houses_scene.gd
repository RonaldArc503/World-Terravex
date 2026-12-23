extends "res://tests/realm_scene.gd"

func _zoom(target:Vector3,level:float):
	game._free_camera()
	game.focus=target
	game.yaw=.37
	game.zoom=level
	game.target_zoom=level
	for i in 4: game._process(.25)

func _tags(label:String):
	var tags:=game.guide.tags
	print(label," · ",tags.captions)
	check(not tags.labels.is_empty(),label+" visible")
	for i in tags.labels:
		for j in tags.labels:
			if i!=j: check(not tags.labels[i].intersects(tags.labels[j]),"Etiquetas separadas")

func _run():
	folder="res://docs/pruebas/casas/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/estrategia-casas-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/casas/civil.bin")))
	if not sim:
		push_error("Primero ejecuta tests/houses.gd")
		quit(1)
		return
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="El alzamiento de Ámbar"
	game.paused=true
	var g:=game.guide
	var n:=sim.routes
	g.clear()
	g.camp_open=false
	g.show_land=true
	g.show_boundaries=true
	g.show_names=true
	_zoom(Vector3.ZERO,150.)
	await snap("coronas")
	_tags("Mundo")
	check(g.tags.tier==g.tags.WORLD and g.tags.labels.size()==3 and not g.tags.labels.has(3),"Solo soberanos")
	check(str(n.census(1).total) in g.tags.captions.get(1,""),"Población de la corona")
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado de guerra civil")
	if "--example" in OS.get_cmdline_user_args():
		var path:=game.save_folder+"/"+game.saves.active_id+"/manual.sav"
		check(DirAccess.copy_absolute(path,ProjectSettings.globalize_path(game.saves.CIVIL))==OK,"Ejemplo civil")
	var site:=n.towns[3].point(n.towns[3].site.store)
	var court:=n.towns[1].point(n.towns[1].site.store)
	_zoom(site.lerp(court,.5),81.)
	await snap("casas")
	_tags("Casas")
	check(g.tags.tier==g.tags.HOUSE and "Casa" in g.tags.captions.get(3,"") and game.political_view.internal,"Casas y fronteras internas")
	if g.tags.labels.has(3):
		click(g.tags.labels[3].get_center())
		await snap("censo")
		check(g.realm_panel.population and g.town.number==3,"Seleccionar casa por su nombre")
		var view:=States.capture_view(game)
		check(States.valid_view(view,sim) and view.get("census",false),"Censo persistente")
		click(g.realm_panel.buttons.house1.get_center())
		await snap("corte")
		check(g.realm_panel.population and g.town.number==1,"Ir a la casa gobernante")
		click(g.realm_panel.buttons.close.get_center())
	_zoom(site,28.)
	await snap("aldea")
	_tags("Aldea")
	check(g.tags.tier==g.tags.VILLAGE and str(n.census(3).own) in g.tags.captions.get(3,""),"Población local")
	_zoom(site,10.)
	await snap("local")
	check(g.tags.tier==g.tags.LOCAL and g.tags.labels[3].size.y<=18,"Rótulo compacto")
	click(game.toolbar.headers[game.toolbar.REALMS].get_center())
	click(game.toolbar.items.houses.get_center())
	await snap("resumen")
	check(g.realm_panel.population,"Acceso desde Reinos")
	click(g.realm_panel.buttons.close.get_center())
	menu(game.toolbar.SETTINGS,KEY_F14)
	await snap("ejemplo")
	check(game.sim.routes.strategy.rebellions.size()==2 and game.paused,"Partida de ejemplo")
	for j in 950:
		game.sim.advance()
		if j%10==0: game._process(0.)
		var active:=game.sim.routes
		if active.strategy.districts.is_empty(): continue
		var id:int=active.strategy.districts.keys()[0]
		if active.strategy.districts[id].pct==0: continue
		var town:=active.towns[id]
		_zoom(town.point(town.site.store),33.)
		await snap("asedio")
		_tags("Conquista")
		break
	check(done.has("asedio"),"Conquista activa en una guerra civil")
	print("ESCENA DE CASAS | errores ",errors)
	quit(int(errors>0))
