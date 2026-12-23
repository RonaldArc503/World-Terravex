extends "res://tests/toolbar_scene.gd"

func button(pos:Vector2,pressed:bool):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=pressed
	event.position=pos
	root.push_input(event,true)

func ctrl(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.ctrl_pressed=true
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func wheel(pos:Vector2,strength:bool):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_WHEEL_UP
	event.ctrl_pressed=not strength
	event.shift_pressed=strength
	event.pressed=true
	event.position=pos
	root.push_input(event,true)

func settle():
	for i in 320:
		await frame(.016)
		if not game.editor.busy() and not game.sim.map.edits.flowing() and game.terrain.edits_ready(): return
	check(false,"El editor debe terminar los lotes")

func _run():
	folder="res://build/lab/editor-tools/"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"mundo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game._free_camera()
	game.hint=0.
	for n in 5: await frame(.016)
	var bar:=game.toolbar
	var ed:=game.editor
	var screen:=root.get_visible_rect()
	open_tab(bar.WORLD,bar.Catalog.EDIT)
	check(bar.editing() and screen.encloses(bar.panel),"Sección Edición del mundo")
	for code in bar.items:
		check(bar.panel.encloses(bar.items[code]),"Control dentro del panel "+code)
		hover(bar.items[code].get_center())
		check(not bar.tooltip.is_empty(),"Descripción "+code)
	for entry in bar.Catalog.TERRAIN:
		var name:String=entry[1]
		click(bar.items[name].get_center())
		check(bar._active(name) and bar.editing(),"Seleccionar "+name)
	click(bar.items.land.get_center())
	click(bar.items.wild.get_center())
	click(bar.items["size"].get_center())
	check(ed.radius>1 and ed.shape==ed.WILD,"Forma y tamaño")
	click(bar.items.strength.get_center())
	check(ed.intensity>0. and ed.intensity<.95,"Intensidad")
	var radius:=ed.radius
	var intensity:=ed.intensity
	wheel(screen.get_center(),false)
	wheel(screen.get_center(),true)
	check(ed.radius==radius+1 and ed.intensity>intensity and bar.editing(),"Ctrl y Mayús + rueda")
	click(bar.items.square.get_center())
	check(ed.stencil().size()==(2*ed.radius+1)**2,"Área del pincel cuadrado")
	click(bar.items.soft.get_center())
	check(ed.stencil()[Vector2i.RIGHT*ed.radius]<.2 and ed.stencil()[Vector2i.ZERO]==1.,"Borde suave")
	click(bar.items.wild.get_center())
	check(ed.stencil().size()<(2*ed.radius+1)**2,"Pincel irregular")
	hover(screen.get_center())
	await shot("paleta")
	click(bar.items.ocean.get_center())
	check(bar.items.has("back") and bar.items.has("confirm"),"Confirmar el nuevo mundo")
	await shot("confirmar")
	click(bar.items.back.get_center())
	check(not game.map.edits.ocean and bar.items.has("ocean"),"No perder el mundo al cancelar")
	click(bar.items.ocean.get_center())
	click(bar.items.confirm.get_center())
	for i in 12: await frame(.016)
	check(game.map.edits.ocean,"Crear un océano desde la pestaña")
	if not game.map.edits.ocean:
		await finish_test()
		return
	game.paused=true
	game._free_camera()
	game.zoom=46.
	game.target_zoom=46.
	game.focus=Vector3.ZERO
	game.yaw=0.
	await frame()
	await frame()
	var point:=screen.get_center()+Vector2(12,51)
	open_tab(bar.WORLD,bar.Catalog.EDIT)
	click(bar.items.outline.get_center())
	click(bar.items.land.get_center())
	check(ed.mode==ed.OUTLINE,"Cambiar de modo")
	var polygon:=[Vector2(-129,46),Vector2(-122,-51),Vector2(-25,-81),Vector2(81,-58),Vector2(133,9),Vector2(59,73),Vector2(-27,88)]
	button(point+polygon[0],true)
	for v in polygon: hover(point+v)
	button(point+polygon[-1],false)
	await frame()
	check(game.map.edits.cells.is_empty(),"No rellenar contornos abiertos")
	button(point+polygon[0],true)
	for v in polygon: hover(point+v)
	hover(point+polygon[0])
	check(ed.closed and ed.preview.size()>150,"Previsualizar el contorno cerrado")
	var count:=ed.preview.size()
	await shot("contorno")
	button(point+polygon[0],false)
	await settle()
	check(game.map.edits.cells.size()==count,"Aplicar exactamente las casillas anunciadas")
	check(game.map.edits.undo_stack.size()==1,"Un único trazo tras procesar varios lotes")
	key(KEY_ESCAPE)
	await shot("isla")
	check(not ed.active() and not game.terrain.turf.get_shader_parameter("brush_enabled"),"Esc oculta la máscara")
	open_tab(bar.WORLD,bar.Catalog.EDIT)
	click(bar.items.undo.get_center())
	await settle()
	check(game.map.edits.cells.is_empty(),"Deshacer la isla")
	click(bar.items.redo.get_center())
	await settle()
	check(game.map.edits.cells.size()==count,"Rehacer desde la barra")
	click(bar.items.fill.get_center())
	click(bar.items.hill.get_center())
	hover(point)
	for i in 6: await frame(.016)
	check(ed.preview.size()==count,"Selección conectada")
	click(point)
	await settle()
	check(game.map.edits.undo_stack.size()==2,"Relleno por clic")
	hover(Vector2(11,340))
	for i in 22: await frame(.016)
	check(not ed.rejected.is_empty() and ed.preview.is_empty(),"El océano completo excede el límite")
	click(Vector2(11,340))
	check(game.map.edits.undo_stack.size()==2,"Relleno excesivo sin cambios")
	ctrl(KEY_Z)
	check(game.map.edits.undo_stack.size()==1,"Ctrl+Z")
	ctrl(KEY_Y)
	check(game.map.edits.undo_stack.size()==2,"Ctrl+Y")
	ctrl(KEY_Z)
	await settle()
	check(game.map.edits.kind_at(game.map,game.guide.ground_cell(point))==game.map.edits.LAND,"Restaurar por lotes el relleno completo")
	open_tab(bar.WORLD,bar.Catalog.EDIT)
	click(bar.items.free.get_center())
	click(bar.items.round.get_center())
	click(bar.items.water.get_center())
	ed.radius=2
	hover(point)
	await shot("brocha")
	var begin:=point+Vector2(-160,5)
	var end:=point+Vector2(160,0)
	var a:=game.guide.ground_cell(begin)
	var b:=game.guide.ground_cell(end)
	button(begin,true)
	hover(end)
	button(end,false)
	await settle()
	for j in 32:
		var c:=Vector2i(Vector2(a).lerp(b,float(j)/31).round())
		check(game.map.edits.depth_at(game.map,c)>0.,"Canal continuo")
	key(KEY_ESCAPE)
	await shot("canal")
	ctrl(KEY_Z)
	check(game.map.edits.undo_stack.size()==1,"Deshacer con la herramienta desactivada")
	await settle()
	open_tab(bar.WORLD,bar.Catalog.EDIT)
	click(bar.items.raise.get_center())
	ed.radius=0
	ed.intensity=.85
	var center:=game.guide.ground_cell(point)
	var initial:=game.map.edits.bed_at(game.map,center)
	button(point,true)
	var height:=game.map.edits.bed_at(game.map,center)
	for n in 4: await frame(.20)
	button(point,false)
	await settle()
	check(height>initial and game.map.edits.bed_at(game.map,center)>height+1.,"Mantener para elevar")
	check(not game.map.edits.undo_stack.is_empty() and game.map.edits.undo_stack.back().size()==1,"Una sola casilla al elevar sin mover el ratón")
	key(KEY_ESCAPE)
	print("EDITOR · CONTROLES Y TRAZOS | errores ",errors)
	await finish_test()
