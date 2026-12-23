extends SceneTree
const Scene=preload("res://main.gd")
const Eco=preload("res://simulation/ecosystem.gd")
var game:Scene
var errors:=0

func _initialize():
	call_deferred("_run")

func verify(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game._unhandled_input(event)

func click(p:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=p
	game._unhandled_input(event)
	event.pressed=false
	game._unhandled_input(event)

func snap(label:String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var file:="res://build/lab/arte/eco/"+label+".png"
	verify(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))==OK,file)

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/arte/eco"))
	game=Scene.new()
	root.add_child(game)
	game.hint=0.
	game.paused=true
	key(KEY_F2)
	var ui:=game.guide
	var eco:=game.sim.eco
	await process_frame
	await process_frame
	for t:Eco.Plant in eco.trees.values():
		if t.kind!=2 or t.fruit<2 or t.cell.length()>16: continue
		var p:=game.camera.unproject_position(t.point+Vector3.UP*t.height()*.68)
		if not Rect2(40.,65.,490.,222.).has_point(p): continue
		click(p)
		if ui.selected==t: break
	verify(ui.selected!=null and ui.selected.kind==2,"Seleccionar manzano con el ratón")
	if not ui.selected: quit(1); return
	var source:=ui.selected
	await snap("manzano")
	var apples:=source.fruit
	var wood:=source.timber()
	click(ui.actions[KEY_F].get_center())
	verify(eco.picked==apples and source.fruit==0,"Cosecha con botón")
	click(ui.actions[KEY_X].get_center())
	await process_frame
	await process_frame
	verify(not source.alive and eco.wood==wood and not game.forest.slots.has(source.cell),"Tala con botón")
	for c in eco.stones:
		var p:=game.camera.unproject_position(ui._cell_point(c)+Vector3.UP*eco.stones[c]*.31)
		if not Rect2(40.,65.,490.,222.).has_point(p): continue
		click(p)
		if ui.stone==c: break
	verify(ui.stone!=ui.NONE,"Seleccionar piedra")
	var deposit:=ui.stone
	key(KEY_X)
	verify(not eco.stones.has(deposit) and eco.stone>0,"Extraer piedra")
	key(KEY_P)
	click(game.camera.unproject_position(Vector3(game.map.center(0.),game.map.water(0.),0.)))
	verify(ui.planting and eco.planted==0,"Rechazo del agua")
	for z in range(-7,7):
		for x in range(-15,15):
			var c:=Vector2i(x,z)
			if not eco.suitable(c): continue
			var p:=game.camera.unproject_position(ui._cell_point(c))
			if not Rect2(95.,135.,410.,142.).has_point(p) or ui.ground_cell(p)!=c: continue
			click(p)
			if ui.selected: break
		if ui.selected: break
	verify(ui.selected!=null and eco.planted==1,"Sembrar por clic")
	if not ui.selected: quit(1); return
	var sprout:=ui.selected
	await snap("semilla")
	var before:=game.sim.tick
	game._process(.2)
	verify(game.sim.tick==before and sprout.age==0,"Pausa de la vegetación")
	for rate in [2,3,4]:
		key(KEY_G)
		verify(ui.speed==rate,"Tiempo acelerado ×%d"%rate)
	game.guide.timeout=0.
	for t in 320: game.sim.advance()
	await snap("joven")
	verify(sprout.age==32 and sprout.height()>1.,"Crecimiento visible")
	for t in 450:
		game.sim.advance()
		if sprout.produced>0: break
	await snap("adulto")
	verify(sprout.stage==3 and sprout.produced>0 and sprout.fruit>0 and game.forest.slots[sprout.cell].art_id==sprout.art,"Fructificación y sincronización")
	verify(game.forest.slots.size()==eco.trees.size(),"Número de instancias")
	var found:=false
	for i in game.sim.animals.size():
		var a:=game.sim.animals[i]
		if not a.target or a.path.size()-a.waypoint<3: continue
		game.follow=i-1
		key(KEY_TAB)
		game.zoom=10.
		game.target_zoom=10.
		game._view(0.)
		await snap("ruta")
		found=true
		break
	verify(found,"Seguimiento de animal en ruta")
	key(KEY_ESCAPE)
	verify(game.follow<0 and not ui.selected,"Salir del seguimiento")
	print("ESCENA | errores ",errors," | sembrados ",eco.planted," | frutos recogidos ",eco.picked," | madera ",eco.wood," | piedra ",eco.stone)
	quit(1 if errors else 0)
