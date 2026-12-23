extends SceneTree
const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
const States=preload("res://persistence/world_state.gd")
var game:Scene
var errors:=0
var done:={}
var folder:="res://docs/pruebas/aldeas/"

func _initialize():
	call_deferred("_run")

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func click(at:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=at
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func snap(label:String):
	game.guide.timeout=0.
	game._process(.75)
	if game.toolbar.tween and game.toolbar.tween.is_running():
		await game.toolbar.tween.finished
	if game.atlas.visible:
		for n in 1000:
			if game.atlas.layers.has(game.atlas.selected): break
			game.atlas.pump()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png(ProjectSettings.globalize_path(folder+label+".png"))==OK,label)
	done[label]=true
	print(label," | tick ",game.sim.tick," | edificios ",game.guide.town.completed if game.guide.town else 0," | parcelas ",game.guide.town.fields.size() if game.guide.town else 0)

func milestone(label:String):
	game._process(.0)
	key(KEY_V)
	check(game.guide.routes_open,"Vista de aldeas")
	game.zoom=game.target_zoom
	await snap(label)
	if label=="ida":
		click(game.guide.route_panel.traveler.get_center())
		check(game.follow>=game.population,"Seguir al comerciante")
		game.zoom=game.target_zoom
		await snap("mercader")
	else: key(KEY_V)

func _run():
	game=Scene.new()
	game.founders=true
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/aldeas-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	game.paused=true
	var file:="res://build/lab/regional.bin"
	if "--review" in OS.get_cmdline_user_args():
		var saved=bytes_to_var(FileAccess.get_file_as_bytes(file))
		var resumed:=States.restore(saved[0])
		check(resumed!=null and States.valid_view(saved[1],resumed),"Reanudar partida de captura")
		game._generate(resumed,saved[1])
		game._process(0.)
	else:
		var r:=game.sim.routes
		for i in 47000:
			game.sim.advance()
			if i%200==0: game._process(.0)
			if r.mode==r.IDLE or r.leg==r.GATHER: continue
			var p:=game.sim.town.people[r.party[0]]
			var progress:=float(p.waypoint)/p.path.size()
			if progress<.44 or progress>.65: continue
			if r.mode==r.FOUND and not done.has("fundacion"): await milestone("fundacion")
			if r.mode==r.MOVE and not done.has("mudanza"): await milestone("mudanza")
			if r.mode==r.TRADE and r.leg==r.OUT and not done.has("ida"): await milestone("ida")
			if r.mode==r.TRADE and r.leg==r.BACK and not done.has("vuelta"): await milestone("vuelta")
			if r.towns.size()==3 and r.towns[2].completed>=5 and r.mode==r.TRADE and r.leg==r.OUT and r.total()>48:
				game._process(0.)
				var cache:=FileAccess.open(file,FileAccess.WRITE)
				cache.store_buffer(var_to_bytes([States.capture(game.sim),States.capture_view(game)]))
				cache.close()
				break
		for label in ["fundacion","mudanza","ida","mercader","vuelta"]: check(done.has(label),label)
	check(game.camps.size()==3 and game.sim.routes.total()==game.camp.figures.size(),"Todas las aldeas y figuras")
	key(KEY_B)
	key(KEY_V)
	game.zoom=game.target_zoom
	await snap("rutas")
	click(game.guide.route_panel.cards[1].get_center())
	check(game.guide.town.number==1 and not game.guide.routes_open,"Seleccionar por clic")
	game.zoom=game.target_zoom
	await snap("sauceda")
	key(KEY_V)
	key(KEY_3)
	game.zoom=game.target_zoom
	check(game.guide.town.number==2,"Seleccionar por teclado")
	await snap("olmeda")
	key(KEY_J)
	game.zoom=game.target_zoom
	await snap("campo")
	key(KEY_B)
	key(KEY_M)
	await snap("atlas")
	key(KEY_M)
	key(KEY_V)
	game.zoom=game.target_zoom
	game.saves.title="Tres aldeas"
	await snap("antes")
	var bytes:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	key(KEY_F5)
	check(game.saves.flush(),"Guardado")
	for i in 50: game.sim.advance()
	game._process(0.)
	check(game.saves.load_slot(game.saves.active_id,"manual"),"Cargar desde disco")
	await snap("despues")
	check(bytes==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Estado restaurado")
	var diff:=0
	var a:=Image.load_from_file(folder+"antes.png")
	var b:=Image.load_from_file(folder+"despues.png")
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x,y)!=b.get_pixel(x,y): diff+=1
	check(diff==0,"Render tras reanudar")
	print("Píxeles diferentes al cargar ",diff)
	print("ESCENA DE ALDEAS | errores ",errors)
	quit(1 if errors else 0)
