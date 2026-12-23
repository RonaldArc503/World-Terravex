extends "res://tests/toolbar_scene.gd"

func _run():
	folder="res://build/lab/paz/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"mundo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=preload("res://tests/peace.gd").islands()
	var n:=sim.routes
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Paz entre islas"
	game.paused=true
	game.hint=0.
	game.hour=.36
	game._overview()
	game._free_camera()
	game.focus=Vector3.ZERO
	game.zoom=68.
	game.target_zoom=game.zoom
	game.yaw=.22
	var g:=game.guide
	g.show_names=true
	g.show_land=true
	var bar:=game.toolbar
	var panel:=g.strategy_panel
	for i in 8: await frame(.016)
	open_tab(bar.REALMS,"Gobierno")
	hover(bar.items.peace.get_center())
	await shot("menu")
	menu(bar.REALMS,"peace")
	await frame()
	check(panel.choice=="peace" and panel.challenger<0,"Espera el primer reino")
	check(g.tags.labels.has(0) and g.tags.labels.has(1),"Dos reinos en el mapa")
	if errors:
		await shot("error")
		await finish_test()
		return
	click(g.tags.labels[0].get_center())
	await frame()
	check(panel.challenger==0 and panel.choosing,"Primer reino por nombre")
	await shot("eleccion")
	click(g.tags.labels[0].get_center())
	check(panel.challenger==0 and panel.choosing and n.realms.court.accords.is_empty(),"No crear alianza consigo mismo")
	click(g.tags.labels[1].get_center())
	await frame()
	check(not panel.choosing and n.strategy.allied(n,0,1),"Alianza entre islas")
	await shot("alianza")
	g.show_names=false
	g.show_land=false
	menu(bar.REALMS,"peace")
	await frame()
	click(g.tags.labels[1].get_center())
	click(g.tags.labels[0].get_center())
	check(panel.challenger==1 and g.message.contains("Ya son aliados"),"Pacto existente")
	key(KEY_ESCAPE)
	await frame()
	check(not panel.choosing and g.tags.labels.is_empty(),"Cancelar y restaurar los nombres ocultos")
	menu(bar.REALMS,"incite")
	await frame()
	click(g.tags.labels[0].get_center())
	click(g.tags.labels[1].get_center())
	check(n.strategy.enemies.size()==1 and not n.strategy.allied(n,0,1),"Romper el pacto al declarar la guerra")
	menu(bar.REALMS,"incite")
	await frame()
	click(g.tags.labels[1].get_center())
	menu(bar.REALMS,"peace")
	await frame()
	check(panel.choice=="peace" and panel.challenger<0,"Cambiar de guerra a paz descarta la selección anterior")
	for i in 2:
		var tile:=game.camera.unproject_position(n.towns[i].point(n.towns[i].site.store))
		click(tile)
	check(n.strategy.enemies.is_empty() and n.strategy.allied(n,0,1),"Paz seleccionando ambos territorios")
	check(game.saves.checkpoint() and game.saves.load_slot(game.saves.active_id,"auto"),"Guardar y cargar en disco")
	n=game.sim.routes
	check(n.strategy.allied(n,1,0),"Conservar la alianza")
	print("PAZ UI · errores ",errors)
	await finish_test()
