extends "res://tests/realm_scene.gd"

func mouse(pos:Vector2,button:MouseButton,down:bool):
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.position=pos
	e.pressed=down
	root.push_input(e,true)

func drag(start:Vector2,shift:Vector2):
	mouse(start,MOUSE_BUTTON_LEFT,true)
	var motion:=InputEventMouseMotion.new()
	motion.position=start+shift
	motion.relative=shift
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	mouse(motion.position,MOUSE_BUTTON_LEFT,false)
	game._process(0.)

func controls():
	game.command(KEY_H)
	game.zoom=23.
	game._process(0.)
	var pos:=Vector2(244,156)
	var point:=game.camera.project_ray_origin(pos)+game.camera.project_ray_normal(pos)*112.
	mouse(pos,MOUSE_BUTTON_WHEEL_UP,true)
	game._process(.02)
	var during:=States.capture_view(game)
	check(States.valid_view(during,game.sim),"Vista al acercar")
	game.zoom_point=false
	game.zoom_cursor=Vector2.ZERO
	States.apply_view(game,during)
	for j in 32: game._process(.02)
	var error:=game.camera.unproject_position(point).distance_to(pos)
	print("Error de zoom en píxeles · ",error)
	check(error<.1 and game.zoom<21.,"Zoom al cursor")
	var shift:=Vector2(83,49)
	drag(pos,shift)
	for j in 32: game._process(.02)
	var displacement:=game.camera.unproject_position(point).distance_to(pos+shift)
	print("Error de arrastre en píxeles · ",displacement)
	check(displacement<.1 and game.follow==-1,"Desplazar con el botón izquierdo")
	var pop:=game.sim.animals.size()
	menu(game.toolbar.CREATURES,1)
	drag(pos,shift)
	check(game.sim.animals.size()==pop,"Arrastrar no añade criaturas")
	for y in range(120,310,11):
		var pixel:=Vector2(285,y)
		if not game.sim.nav.walkable(game.guide.ground_cell(pixel)): continue
		click(pixel)
		break
	check(game.sim.animals.size()==pop+1,"Un clic coloca un animal")
	key(KEY_ESCAPE)

func _run():
	folder="res://docs/pruebas/culturas/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/culturas-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	controls()
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/culturas.bin")))
	check(sim!=null,"Muestra del valle")
	if not sim:
		quit(1)
		return
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Culturas"
	var id:=-1
	for t in sim.routes.towns:
		if t.culture.style==2 and t.crossing.span!=Vector2i.ZERO and t.culture.dock!=Town.Site.NONE: id=t.number
	check(id>=0,"Comunidad con cuatro lugares")
	game.visit_town(id)
	game._process(0.)
	open_tab(game.toolbar.REALMS,"Desarrollo")
	await snap("menu")
	click(game.toolbar.items[KEY_Z].get_center())
	var panel:=game.guide.realm_panel
	game.zoom=game.target_zoom
	await snap("cultura")
	check(panel.culture and game.guide.realms_open,"Panel cultural")
	print("Año ",1+sim.tick/360," · ",sim.routes.NAMES[id]," · ",game.guide.town.culture.nombre())
	var data:=var_to_bytes([States.capture(sim),States.capture_view(game)])
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado manual")
	var slot:=game.saves.active_id
	if "--example" in OS.get_cmdline_user_args():
		var from:=game.save_folder+"/"+slot+"/manual.sav"
		check(DirAccess.copy_absolute(from,ProjectSettings.globalize_path("res://examples/culturas.sav"))==OK,"Crear muestra")
	for action in ["statue","dock","bridge","fire"]:
		check(panel.buttons.has(action),action)
		if not panel.buttons.has(action): continue
		click(panel.buttons[action].get_center())
		game.zoom=game.target_zoom
		await snap(action)
	key(KEY_N)
	await snap("noche")
	key(KEY_N)
	click(panel.buttons[(id+1)%3].get_center())
	game.zoom=game.target_zoom
	await snap("vecinos")
	check(panel.culture and game.guide.town.number!=id,"Cambio de aldea")
	click(panel.buttons.government.get_center())
	game.zoom=game.target_zoom
	await snap("gobierno")
	check(not panel.culture and game.guide.realms_open,"Volver al gobierno")
	check(game.saves.load_slot(slot,"manual"),"Reanudar")
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Cultura y vista restauradas")
	menu(game.toolbar.SETTINGS,KEY_F12)
	check(game.saves.active_id!=slot and panel.culture and game.paused and game.guide.town.number==id,"Ejemplo independiente")
	print("ESCENA CULTURAL | errores ",errors)
	quit(1 if errors else 0)
