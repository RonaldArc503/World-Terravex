extends "res://tests/toolbar_scene.gd"

func show_frames(count:int):
	for i in count: await frame(1./30.)

func _run():
	folder="res://build/lab/barra/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var setup:=preload("res://tests/court.gd").new()
	setup.base=var_to_bytes(States.capture(setup.region()))
	var sim:=setup.fixture()
	setup.free()
	var n:=sim.routes
	var c:=n.realms.court
	c.agree(n,1,2,c.MILITARY)
	c.agree(n,0,1,c.SAFE)
	game._generate(sim,States.capture_view(game))
	game.paused=true
	game.hint=0.
	game.hour=.36
	game._overview()
	game._free_camera()
	game.focus=sim.town.point(sim.town.site.store).lerp(n.towns[1].point(n.towns[1].site.store),.28)
	game.target_zoom=113.
	game.zoom=game.target_zoom
	var g:=game.guide
	g.show_names=true
	g.show_land=true
	var bar:=game.toolbar
	var panel:=g.strategy_panel
	await show_frames(8)
	print("mapa ",game.zoom," ",g.tags.labels)
	if not g.tags.labels.has(0) or not g.tags.labels.has(1):
		await shot("error_map")
		quit(1)
		return
	menu(bar.REALMS,"wars_map")
	await show_frames(8)
	open_tab(bar.REALMS,"Gobierno")
	await show_frames(10)
	hover(bar.items.incite.get_center())
	await show_frames(18)
	await shot("menu_guerra")
	menu(bar.REALMS,"incite")
	await show_frames(24)
	check(panel.inciting and panel.challenger<0,"Espera atacante")
	click(g.tags.labels[0].get_center())
	await show_frames(15)
	check(panel.challenger==0,"Atacante")
	await shot("eleccion")
	await show_frames(10)
	click(g.tags.labels[1].get_center())
	await show_frames(14)
	check(not panel.inciting and n.strategy.enemies.size()==2 and panel.layers.wars_map,"Guerra y aliado")
	await shot("alianza")
	await show_frames(84)
	await shot("flechas")
	menu(bar.REALMS,"wars_map")
	await show_frames(25)
	check(not panel.layers.wars_map and n.strategy.enemies.size()==2,"Ocultar sin terminar")
	await shot("oculto")
	menu(bar.REALMS,"wars_map")
	game._overview()
	game.zoom=game.target_zoom
	await show_frames(24)
	await shot("lejos")
	g.show_names=false
	g.show_land=false
	menu(bar.REALMS,"incite")
	await show_frames(10)
	click(g.tags.labels[0].get_center())
	click(g.tags.labels[0].get_center())
	check(panel.inciting and panel.challenger==0,"No se ataca a sí mismo")
	key(KEY_ESCAPE)
	await show_frames(3)
	check(not panel.inciting and g.tags.labels.is_empty(),"Cancelar y restaurar nombres")
	menu(bar.REALMS,"incite")
	await show_frames(6)
	var tile:=game.camera.unproject_position(n.towns[3].point(n.towns[3].site.store))
	click(tile)
	check(panel.challenger==3,"Selección por territorio sin capa territorial")
	key(KEY_ESCAPE)
	var war:Dictionary=n.strategy.wars.values()[0]
	n.strategy.transfer(n,war,0,1)
	await show_frames(3)
	check(g.message.contains("Vence Sauceda") and n.strategy.enemies.is_empty(),"Aviso de vencedor y retirada de flechas")
	print("INCITAR UI | errores ",errors)
	quit(int(errors>0))
