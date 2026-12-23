extends "res://tests/route_scene.gd"

const Islands=preload("res://tests/peace.gd")

func _frame():
	game._process(0.)
	game.guide.queue_redraw()
	await process_frame
	await process_frame

func _run():
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/soberania/panel-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=Islands.islands()
	var n:=sim.routes
	for t in n.towns: t.guard.roster(t,n,true)
	game._generate(sim,States.capture_view(game))
	game.paused=true
	game.follow=-1
	game.hint=0.
	game.guide.clear()
	game.guide.show_land=true
	game.guide.show_names=true
	game._overview()
	game._free_camera()
	game.focus=Vector3.ZERO
	game.zoom=68.
	game.target_zoom=game.zoom
	var bar:=game.toolbar
	var panel:=game.guide.strategy_panel
	await _frame()
	var original:=n.heraldry.colors.duplicate()
	var first:=sim.tick
	check(original.size()==2 and original[0]!=original[1],"Dos colores de reino distintos")
	bar._open(bar.REALMS)
	bar._choose("civil_combat")
	check(n.realms.civil_combat and bar._active("civil_combat"),"Opción civil del menú")
	bar._choose("civil_combat")
	bar._choose("peace")
	panel.select(game,0)
	panel.select(game,1)
	await _frame()
	var ink:=n.heraldry.visible(0)
	check(ink!=original[0] and n.heraldry.visible(1)==ink and not n.heraldry.alliance_name(0).is_empty(),"Alianza y nuevo color")
	check(game.camp.art.colors==n.heraldry.colors and game.political_view.colors==n.heraldry.colors,"Actualización de tropas y territorio en pausa")
	for local in game.camps:
		check(local.town.culture.livery==ink and local.livery==ink,"Escudo de la aldea")
		if not local.meshes.is_empty(): check(local.meshes[0].get_instance_shader_parameter("banner")==ink,"Estandarte del edificio")
	game.atlas.open(sim,game.focus)
	check(game.atlas.palette.colors==n.heraldry.colors,"El atlas usa la misma paleta")
	game.atlas.close()
	bar._choose("original_colors")
	await _frame()
	check(game.camp.art.colors==original and game.political_view.colors==original,"Alternar a la vista original")
	bar._choose("original_colors")
	await _frame()
	check(game.camp.art.colors[1]==ink and sim.tick==first,"Reponer colores de alianza sin avanzar el tiempo")
	var world:=var_to_bytes(States.capture(sim))
	bar._choose("debug")
	check(panel.tab=="debug" and bar._active("debug"),"Abrir panel de depuración")
	bar.close(true)
	await _frame()
	check(panel.count==2 and panel.rows.size()>=4,"Desglose y objetivo por aldea")
	check(States.valid_view(States.capture_view(game),sim),"Vista de depuración guardable")
	var found:=false
	for box:Rect2 in panel.buttons:
		if panel.buttons[box]==["next"]:
			panel.click(game,box.get_center())
			found=true
			break
	await _frame()
	check(found and panel.cursor==1,"Cambiar de ejército en el panel")
	check(world==var_to_bytes(States.capture(sim)),"Consultar no modifica el mundo")
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/lab/soberania/panel.png")
	n.realms.court.cancel(n,n.realms.pair(0,1))
	await _frame()
	check(game.camp.art.colors==original and game.political_view.colors==original,"Disolución y recuperación exacta de los originales")
	print("PANEL Y COLORES · errores ",errors)
	quit(int(errors>0))
