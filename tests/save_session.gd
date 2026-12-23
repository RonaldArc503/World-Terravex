extends SceneTree

const Scene=preload("res://main.gd")
const States=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
var game:Scene
var errors:=0
var folder:=ProjectSettings.globalize_path("res://build/lab/")+str(int(Time.get_unix_time_from_system()*1000000.))
var captures:="res://build/lab/barra/" if OS.has_environment("AMBAR_QA_CAPTURES") else "res://docs/pruebas/geografia/"

func _initialize():
	call_deferred("_run")

func verify(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func create_game():
	game=Scene.new()
	game.save_folder=folder
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func press(button:String):
	await process_frame
	await process_frame
	var menu:=game.saves.menu
	if not menu.hits.has(button):
		verify(false,"Falta el botón "+button)
		return
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=menu.origin+menu.hits[button].get_center()
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func snap(label:String):
	if DisplayServer.get_name()=="headless": return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var name:=captures+label+".png"
	verify(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(name))==OK,label)

func state() -> PackedByteArray:
	return var_to_bytes([States.capture(game.sim),States.capture_view(game)])

func corrupt(path:String,incompatible:=false):
	var file:=FileAccess.open(path,FileAccess.READ_WRITE)
	if not file:
		verify(false,"Falta archivo de prueba")
		return
	if incompatible:
		file.seek(4)
		file.store_32(9999)
	else:
		file.seek_end(-1)
		var byte:=file.get_8()
		file.seek_end(-1)
		file.store_8(byte^1)
	file.close()

func _run():
	create_game()
	var session:=game.saves
	var store:=session.store
	var home:=session.active_id
	var menu:=session.menu
	for i in 239: game._process(.25)
	key(KEY_2)
	key(KEY_G)
	key(KEY_C)
	key(KEY_T)
	game._process(.1331)
	key(KEY_SPACE)
	game.guide.timeout=0.
	game._process(0.)
	await snap("antes")
	var clean_view:=States.capture_view(game)
	var queued_view:=clean_view.duplicate(true)
	queued_view.pending_time=.08
	States.apply_view(game,queued_view)
	verify(States.valid_view(queued_view,game.sim) and game.pending_time==.08 and States.capture_view(game)==queued_view,"Tiempo pendiente al recargar")
	queued_view.pending_time=INF
	verify(not States.valid_view(queued_view,game.sim),"Rechazo de una cola inválida")
	States.apply_view(game,clean_view)
	var manual:=state()
	key(KEY_F5)
	verify(store.pending and store.prepare!=null and session.flush(),"F5 y escritura en segundo plano")
	var entry:=store.read(home,"manual")
	if not entry.has("snapshot"):
		print("Error de escritura ",store.last_error," ",entry.get("error",""))
		quit(1)
		return
	verify(manual==var_to_bytes([entry.snapshot.world,entry.snapshot.view]),"Lectura íntegra de disco")
	print("Tamaño comprimido ",FileAccess.get_file_as_bytes(folder.path_join(home).path_join("manual.sav")).size()," bytes")
	var active_time:=session.auto_elapsed
	verify(active_time>59.8 and active_time<60. and store.read(home,"auto").is_empty(),"Sin escrituras automáticas prematuras")
	game._process(.25)
	verify(not store.pending,"Pausa sin autoguardado")
	key(KEY_SPACE)
	key(KEY_F9)
	game._process(.25)
	verify(menu.visible and not store.pending and session.auto_elapsed==active_time,"F9 suspende mundo y reloj de autoguardado")
	key(KEY_F9)
	key(KEY_B)
	key(KEY_T)
	game._process(.25)
	verify(not menu.visible and store.pending,"Autoguardado a 60 segundos activos")
	var automatic:=state()
	for i in 10: game._process(.211)
	verify(session.flush() and store.list_worlds().size()==1,"El mundo sigue avanzando durante la escritura")
	key(KEY_F9)
	await snap("partidas")
	await press("load_manual")
	await snap("confirmar")
	await press("confirm")
	verify(not menu.visible and state()==manual,"Recuperar manual en pausa con cámara, ciclo, seguimiento y velocidad")
	game._process(.25)
	verify(state()==manual,"Primer cuadro exacto")
	game.guide.timeout=0.
	game._process(.0)
	await snap("despues")
	if DisplayServer.get_name()!="headless":
		var base:=captures
		var a:=Image.load_from_file(base+"antes.png")
		var b:=Image.load_from_file(base+"despues.png")
		var diff:=0
		for y in a.get_height():
			for x in a.get_width():
				if a.get_pixel(x,y)!=b.get_pixel(x,y): diff+=1
		print("Píxeles distintos antes y después de la carga ",diff," / ",a.get_width()*a.get_height())
	verify(session.load_slot(home,"auto") and state()==automatic,"Recuperar automático sin afectar al manual")
	game._process(.0)
	for i in 30: game._process(.205)
	var fork_state:=state()
	key(KEY_F9)
	await press("copy")
	menu.name_box.text="Bosque del norte"
	await press("confirm")
	var branch:=session.active_id
	verify(branch!=home and session.title=="Bosque del norte" and state()==fork_state,"Copia independiente activa")
	await press("new")
	menu.name_box.text="Ribera de otoño"
	menu.seed_box.text="414"
	menu.seed_box.text_changed.emit("414")
	verify(menu.generation.size==384,"Lado inicial de 384 metros")
	for step in 3: await press("-size")
	for field in ["rivers","lakes"]:
		var difference:int=2-menu.generation[field]
		for i in absi(difference): await press(("+" if difference>0 else "-")+field)
	await press("-trees")
	for i in 3: await press("+mountains")
	await press("-fauna")
	await snap("nueva")
	await press("confirm")
	var fresh:=session.active_id
	verify(game.map.extent==120 and game.map.channels.size()==2 and game.map.settings.lakes==2 and game.map.settings.trees==90 and game.population==48,"Parámetros del formulario")
	verify(fresh!=branch and game.sim.tick==0 and game.world_seed==414 and game.follow==-1 and game.guide.speed==1,"Nueva semilla y nuevo mundo")
	key(KEY_F9)
	await snap("mundos")
	await press("row1")
	await press("load_manual")
	await press("confirm")
	verify(session.active_id==branch and state()==fork_state,"Cambio por clic y recuperación de la copia")
	verify(session.load_slot(home,"manual") and state()==manual,"El progreso original conserva el guardado manual")
	key(KEY_SPACE)
	key(KEY_B)
	game._process(0.)
	for i in 3:
		game._process(.207)
		session.manual()
		verify(session.flush(),"Rotación manual "+str(i+1))
	var path:=folder.path_join(home).path_join("manual")
	corrupt(path+".sav")
	var previous:=store.read(home,"manual")
	verify(previous.has("snapshot") and previous.meta.recovered and session.load_slot(home,"manual"),"Recuperación del respaldo por fallo de integridad")
	if previous.has("snapshot"):
		verify(state()==var_to_bytes([previous.snapshot.world,previous.snapshot.view]),"El respaldo coincide con el último punto válido")
	corrupt(path+".bak")
	var safe:=state()
	verify(not session.load_slot(home,"manual") and state()==safe,"Dos archivos dañados conservan el mundo en memoria")
	corrupt(folder.path_join(branch).path_join("manual.sav"),true)
	verify(not session.load_slot(branch,"manual") and state()==safe,"Versión desconocida rechazada sin perder la sesión")
	verify(session.load_slot(fresh,"auto"),"El tercer mundo continúa disponible")
	game._process(.0)
	for i in 76: game._process(.227)
	key(KEY_N)
	key(KEY_5)
	game._process(.0532)
	var last:=state()
	verify(session.checkpoint(),"Punto de salida")
	game.free()
	await process_frame
	create_game()
	verify(game.saves.active_id==fresh and state()==last,"Inicio limpio en la última partida sin avance fuera de línea")
	verify(game.map.extent==120 and game.map.settings.mountains==15 and game.population==48,"Parámetros de generación tras reiniciar")
	verify(store.list_worlds().size()==3,"Tres mundos independientes")
	var now:=state()
	var original:=game.saves.store.root
	game.saves.store.root=folder.path_join(home).path_join("manual.sav")
	verify(not game.saves.new_world("Sin espacio",31417) and state()==now,"Un error de escritura impide abandonar el mundo en memoria")
	game.saves.store.root=original
	verify(game.saves.checkpoint(),"Reintentar un guardado después de un error")
	var prior:=state()
	key(KEY_M)
	game._process(.25)
	verify(game.atlas.visible and state()==prior,"El atlas pausa simulación y cámara")
	for layer in 9:
		key(KEY_1+layer)
		for n in 1000:
			if game.atlas.layers.has(layer): break
			game.atlas.pump()
		verify(game.atlas.selected==layer and game.atlas.layers.has(layer),"Capa "+str(layer+1))
		if layer in [0,1,4,5,7]: await snap("atlas-"+str(layer+1))
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=game.atlas.origin+game.atlas.RECT.get_center()
	root.push_input(event,true)
	verify(not game.atlas.visible and game.follow==-1 and absf(game.focus.x)+absf(game.focus.z)<.01,"Ir al punto elegido en el atlas")
	print("SESIÓN | errores ",errors)
	quit(1 if errors else 0)
