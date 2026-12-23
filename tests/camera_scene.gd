extends "res://tests/culture_scene.gd"

var viewport:=Vector2.ZERO
var max_error:=0.
var samples:=0
var label:=""

func set_view(at:Vector3,level:float,angle:float):
	game._free_camera()
	game.focus=at
	game.zoom=level
	game.target_zoom=level
	game.yaw=angle
	game._view(0.)

func verify_pin(point:Vector3,pos:Vector2):
	var error:=game.camera.unproject_position(point).distance_to(pos)
	max_error=maxf(max_error,error)
	samples+=1

func pin(point:Vector3,offset:Vector2,angle:float):
	set_view(point,20.,angle)
	verify_pin(point,viewport*.5)
	game.focus-=game.navigation.pan(offset)*game.zoom
	game._view(0.)
	var pos:=viewport*.5+offset
	verify_pin(point,pos)
	for inward in [false,true,false]:
		for i in 48:
			mouse(pos,MOUSE_BUTTON_WHEEL_UP if inward else MOUSE_BUTTON_WHEEL_DOWN,true)
			game._view(.008)
			verify_pin(point,pos)
		for i in 85:
			game._view(.018)
			verify_pin(point,pos)
		check(is_equal_approx(game.zoom,5. if inward else game.navigation.max_size),"Ambos límites de la rueda")

func perimeter():
	var w:=game.map.extent
	var directions:=[Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
	var i:=0
	for dir:Vector2 in directions:
		var p:=dir*w
		var point:=Vector3(p.x,game.map.height(p.x,p.y),p.y)
		pin(point,viewport*Vector2(.37,.29)*dir,PI*.25*i+.03)
		i+=1
	print("Cuatro esquinas y cuatro lados · error máximo ",max_error," px")
	check(max_error<.1,"Ancla en esquinas y bordes")
	# Change cursor and zoom direction repeatedly before easing completes.
	set_view(Vector3(w,2,w),42.,.87)
	for j in 96:
		var at:=Vector2(.5+.32*cos(j*.35),.5+.26*sin(j*.29))*viewport
		var point:=game.camera.project_ray_origin(at)+game.camera.project_ray_normal(at)*112.
		mouse(at,MOUSE_BUTTON_WHEEL_UP if j%5<3 else MOUSE_BUTTON_WHEEL_DOWN,true)
		for step in 3:
			game._view(.007)
			verify_pin(point,at)
	print("Rueda rápida · ",samples," muestras · error máximo ",max_error," px")
	check(max_error<.1,"Rueda rápida sin saltos")

func press(code:Key,down:bool):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func keys():
	for level in [8.,42.,118.]:
		set_view(Vector3.ZERO,level,.76)
		press(KEY_D,true)
		press(KEY_W,true)
		game._view(.1)
		press(KEY_W,false)
		press(KEY_D,false)
		var shift:=game.camera.unproject_position(Vector3.ZERO)-viewport*.5
		var aim:=Vector2(-1.,1.).normalized()*viewport.y*.075
		check(shift.distance_to(aim)<.1,"Velocidad diagonal con teclado a "+str(level))
	key(KEY_H)
	game._view(.03)
	check(game.target_zoom==23. and game.follow==-1,"Regreso al río")

func movement():
	var e:=game.map.extent
	var corner:=Vector3(e,game.map.height(e,e),e)
	set_view(corner,13.,.37)
	var d:=Vector2(-.13,-.14)*viewport
	drag(viewport*.5,d)
	var error:=game.camera.unproject_position(corner).distance_to(viewport*.5+d)
	check(error<.1 and game.focus.x>e and game.focus.z>e,"Arrastre diagonal por la esquina")
	var still:=game.focus
	for i in 90: game._view(.016)
	check(game.focus==still,"Sin deriva al soltar el botón")
	var changes:=game.navigation.revisions
	for i in 5: game._pan(viewport*4.)
	var end:=game.focus
	for i in 60: game._pan(viewport*4.)
	check(end.distance_to(game.focus)<.005 and end.length()<corner.length()+100.,"Tope exterior finito sin rebote")
	check(game.navigation.revisions==changes,"Límites reutilizados sin cambiar vista")
	print("Arrastre diagonal · error ",error," px · tope ",end)
	game._process(0.)
	var center:=viewport*.5
	check(game.guide.ground_cell(center)==game.guide.NONE,"El fondo no devuelve una celda")
	var before:=var_to_bytes(States.capture(game.sim))
	for kind in [0,game.Walkers.HUMAN]:
		game.choose_creature(kind)
		click(center)
	game.guide.clear()
	game.guide.planting=true
	click(center)
	game.guide.clear()
	check(before==var_to_bytes(States.capture(game.sim)),"Sin criaturas, aldeas ni cultivos exteriores")
	# Save half-way through a zoom while looking out over a corner.
	set_view(corner,18.,.43)
	game._pan(viewport*.12)
	game._view(0.)
	var pos:=game.camera.unproject_position(corner)
	mouse(pos,MOUSE_BUTTON_WHEEL_UP,true)
	game._view(.021)
	var data:=States.capture_view(game)
	check(States.valid_view(data,game.sim),"Guardado exterior durante el zoom")
	set_view(Vector3.ZERO,7.,2.1)
	States.apply_view(game,data)
	var saved_error:=0.
	for i in 44:
		game._view(.02)
		saved_error=maxf(saved_error,game.camera.unproject_position(corner).distance_to(pos))
		verify_pin(corner,pos)
	print("Error tras recuperar el zoom en curso · ",saved_error," px")
	check(saved_error<.1,"Mantiene el ancla al reanudar")
	print("Reanudación exterior y herramientas · ",errors," errores")

func whole():
	var previous:=game.focus
	menu(game.toolbar.SETTINGS,KEY_HOME)
	check(game.focus==previous,"Encuadre sin salto inicial")
	for i in 60: game._view(.03)
	check(game.zoom>game.map.extent and game.follow<0,"Vista de mundo completo desde el menú")
	var safe:=Rect2(Vector2(4,38),viewport-Vector2(8,42))
	var e:=game.map.extent
	var fits:=true
	for i in range(-e,e+1):
		for at in [Vector2i(-e,i),Vector2i(e,i),Vector2i(i,e),Vector2i(i,-e)]:
			var p:=Vector3(at.x,game.map.height(at.x,at.y),at.y)
			if not safe.has_point(game.camera.unproject_position(p)) or not game.camera.is_position_in_frustum(p): fits=false
	check(fits,"Todo el contorno visible por debajo de la barra")
	print("Vista completa · zoom ",game.zoom," · contorno visible ",fits)
	var old:=game.target_zoom
	open_tab(game.toolbar.SETTINGS,"Vista")
	click(game.toolbar.items.margin.get_center())
	check(game.target_zoom>old and game.navigation.margin==1,"Margen configurable")
	var data:=States.capture_view(game)
	game.navigation.margin=0
	States.apply_view(game,data)
	check(game.navigation.margin==1 and States.valid_view(data,game.sim),"Preferencia de margen persistente")
	data.camera_margin=-1
	check(not States.valid_view(data,game.sim),"Margen inválido rechazado")

func measure():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	for moving in [false,true]:
		var times:=PackedFloat64Array()
		for i in 205:
			var start:=Time.get_ticks_usec()
			if moving: game.yaw+=.009
			game._process(.016)
			await process_frame
			if i>=25: times.append((Time.get_ticks_usec()-start)*.001)
		times.sort()
		var total:=0.
		for ms in times: total+=ms
		print("Panorama ",("girando" if moving else "fijo")," · ",times.size()," cuadros · %.1f FPS · p95 %.2f ms · p99 %.2f ms · máximo %.2f ms"%[1000.*times.size()/total,times[170],times[178],times[-1]]," · dibujos ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," · vídeo MiB ",roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.))

func live():
	Engine.max_fps=60
	game.paused=false
	game.set_process(true)
	var times:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var tick:=game.sim.tick
	for i in 420:
		game.yaw+=.007
		await process_frame
		var now:=Time.get_ticks_usec()
		if i>=60: times.append((now-start)*.001)
		start=now
	game.set_process(false)
	game.paused=true
	check(game.sim.tick>tick,"Avance del mundo durante la medición")
	var total:=0.
	for ms in times: total+=ms
	times.sort()
	print("Panorama en juego · ",game.sim.tick-tick," pasos con calentamiento · ",times.size()," cuadros · %.2f FPS · p95 %.2f ms · p99 %.2f ms · máximo %.2f ms"%[1000.*times.size()/total,times[341],times[356],times[-1]])

func settlement():
	var store=preload("res://persistence/save_store.gd")
	var sim:=States.restore(store._read("res://examples/estrategia.sav",true).snapshot.world)
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Vista del límite del mundo"
	game.paused=true
	game.guide.clear()
	game.guide.camp_open=false
	var at:=Vector3.ZERO
	var gap:=INF
	for t in sim.routes.towns:
		for h in t.huts:
			var distance:=sim.map.extent-maxf(absf(h.base.x),absf(h.base.z))
			if distance<gap:
				gap=distance
				at=h.base+Vector3.UP*1.5
	pin(at,viewport*Vector2(.32,-.27),.65)
	print("Tejado a ",gap," m del borde · error máximo ",max_error," px")
	check(max_error<.1,"Objetivo sobre edificio")
	var army:Dictionary=sim.routes.strategy.fronts[0]
	var unit:=sim.town.people[army.party[0]]
	pin(unit.service.position+Vector3.UP*.85,viewport*Vector2(-.31,.24),-.55)
	check(max_error<.1,"Objetivo sobre el ejército")
	var civilian:=sim.town.living[0]
	pin(civilian.current+Vector3.UP*.85,viewport*Vector2(.28,.27),1.18)
	check(max_error<.1,"Objetivo sobre una persona")
	set_view(at,16.,.76)
	await snap("edificio")
	var e:=sim.map.extent
	set_view(Vector3(e,sim.map.height(e,e),e),42.,.46)
	game._pan(viewport*.07)
	await snap("esquina")
	key(KEY_M)
	await snap("atlas")
	check(game.atlas.visible and not sim.nav.area.has_point(game.atlas.eye),"Atlas abierto desde el exterior")
	key(KEY_M)
	open_tab(game.toolbar.SETTINGS,"Vista")
	await snap("vista")
	click(game.toolbar.headers[game.toolbar.SETTINGS].get_center())
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado con el foco fuera del valle")

func _run():
	folder="res://docs/pruebas/camara/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/estrategia-camara-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game.guide.clear()
	game.guide.camp_open=false
	game._process(0.)
	await process_frame
	viewport=root.get_visible_rect().size
	label=str(game.map.extent*2)
	print("Ventana ",DisplayServer.window_get_size()," · lienzo ",viewport," · lado ",label)
	# The listener may move past either bank while panning outside the map.
	for rivers in range(1,4):
		var basin:=States.Sim.Basin.new(31415,{"size":144,"rivers":rivers})
		for x in [-basin.extent-8,basin.extent+8]:
			check(basin.lane(x)==basin.lane(signi(x)*basin.extent) and basin.distance_to_bank(x,0.)>0.,"Cauce exterior · "+str(rivers))
	var initial:=var_to_bytes(States.capture(game.sim))
	perimeter()
	keys()
	movement()
	game.yaw=.58
	whole()
	await snap("mundo-"+label)
	check(initial==var_to_bytes(States.capture(game.sim)),"Navegar conserva cada dato de la simulación")
	if "--measure" in OS.get_cmdline_user_args(): await measure()
	if "--live" in OS.get_cmdline_user_args(): await live()
	if "--village" in OS.get_cmdline_user_args(): await settlement()
	print("CÁMARA | error de proyección máximo %.5f px · errores %d"%[max_error,errors])
	game.set_process(false)
	if game.soundscape.available:
		game.soundscape.reset()
		await create_timer(.25).timeout
	quit(int(errors>0))
