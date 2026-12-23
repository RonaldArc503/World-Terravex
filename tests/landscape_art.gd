extends "res://tests/toolbar_scene.gd"

# Reuse the actual saved population across builds, independently of new forest generation.
const LAB="res://build/lab/arte/"
const CACHE=LAB+"421.bin"
const ARCHIVE="res://docs/pruebas/paisaje/421.bin"
const TARGET=Vector2i(-39,6)
var mode:String
var fruit:=Vector3.ZERO

func _run():
	var args:=OS.get_cmdline_user_args()
	mode="nuevo" if args.is_empty() else args[0]
	folder=LAB+mode+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.world_seed=421
	game.options=Scene.Basin.Options.normalize({"size":192,"mountains":18,"layout":1})
	root.add_child(game)
	game.set_process(false)
	if mode=="antes":
		var file:=FileAccess.open(CACHE,FileAccess.WRITE)
		file.store_var(States.capture(game.sim))
		file.close()
	if mode not in ["nuevo","video","biomas"]:
		var file:=FileAccess.open(CACHE if mode=="antes" or not FileAccess.file_exists(ARCHIVE) else ARCHIVE,FileAccess.READ)
		if not file:
			push_error("Falta la partida testigo de la semilla 421.")
			quit(1)
			return
		var model:=States.restore(file.get_var())
		check(model!=null,"Cargar el mapa testigo")
		if not model:
			quit(1)
			return
		game._generate(model,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.cycling=false
	game.hint=0.
	game.hour=.36
	game._light()
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.guide.show_boundaries=false
	game.toolbar.hide()
	game.hud.modulate.a=0.
	game.hud.self_modulate.a=0.
	var best:=-INF
	for t in game.sim.eco.trees.values():
		if t.fruit<4 or absf(t.point.x)>73 or absf(t.point.z)>73: continue
		var score:float=t.height()-.01*t.point.length()
		for q in [Vector2i(0,1),Vector2i(0,2),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,0),Vector2i(-1,0)]:
			if game.sim.eco.trees.has(t.cell+q): score-=1.
		if score>best:
			best=score
			fruit=t.point+Vector3.UP*2.
	print("MAPA ",game.map.world_seed," · ",game.sim.eco.trees.size()," árboles · ",game.sim.animals.size()," animales · ",game.sim.routes.total()," personas · fruta ",fruit)
	if mode.begins_with("perf"):
		await _perf()
	elif mode=="video": await _video()
	elif mode=="biomas": await _biomes()
	else:
		await _land()
	print("ARTE ",mode," · errores ",errors)
	game.queue_free()
	await process_frame
	quit(int(errors>0))

func point(x:float,z:float) -> Vector3:
	return Vector3(x,game.map.height(x,z)+1.5,z)

func place(p:Vector3,size:float,angle:float):
	game.focus=p
	game.zoom=size
	game.target_zoom=size
	game.yaw=angle

func view_shot(label:String,p:Vector3,size:float,angle:=.16):
	place(p,size,angle)
	for i in 5: await frame()
	var img:=root.get_texture().get_image()
	check(img.save_png(ProjectSettings.globalize_path(folder+label+".png"))==OK,label)
	print(label," ",game.focus," zoom ",game.zoom," ",game.yaw)

func _land():
	var m:=game.map
	var lip:=point(m.center(-40.),-40.)
	var hit:=point(TARGET.x,TARGET.y)
	await view_shot("cascada",lip,13.)
	await view_shot("ribera",point(m.center(-32.),-32.),19.,-.27)
	await view_shot("sierra",point(6,-45),33.,.5)
	await view_shot("pradera",point(31,24),18.)
	await view_shot("fruta",fruit,7.,.05)
	await view_shot("bosque",hit,26.,.36)
	await view_shot("valle",point(0,0),92.,.1)
	if mode in ["prototipo","nuevo"]: return
	game.sim.weather.choose(game.sim,2)
	for i in 65: game.sim.advance()
	await view_shot("lluvia",lip,13.)
	game.sim.weather.choose(game.sim,1)
	for i in 75: game.sim.advance()
	game.hour=PI
	game._light()
	await view_shot("noche",lip,13.)
	game.hour=.36
	game._light()
	game.sim.powers.cast(game.sim,5,TARGET)
	place(hit,52.,.2)
	for i in 100:
		await frame(.1)
		if i==31: await view_shot("explosion",hit,52.,.2)
		if i==54: await view_shot("humo",hit,52.,.2)
	await view_shot("impacto",hit,44.,.2)
	await view_shot("ceniza",hit,15.,.2)
	await view_shot("borde",point(TARGET.x+33,TARGET.y),22.,.2)
	check(not game.sim.eco.ash.is_empty(),"Huella")
	for i in 2880:
		game.sim.advance()
		if (i+1)%720==0:
			await view_shot("recuperacion-%d"%[(i+1)/360],hit,44.,.2)
			print("Suelo en regeneración ",game.sim.eco.ash.size())
	check(game.sim.eco.ash.is_empty(),"Regeneración")

func _perf():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	game.paused=false
	game.guide.speed=1
	var file:=FileAccess.open(folder+"frames.csv",FileAccess.WRITE)
	file.store_line("scene,us,draws,triangles")
	for scene in ["ribera","bosque","valle","zar"]:
		match scene:
			"ribera": place(point(-3,-39),21.,.16)
			"bosque": place(point(-39,6),35.,.36)
			"valle": place(point(0,0),92.,.1)
			"zar": place(point(-39,6),52.,.2)
		for i in 75: await frame(1./60.)
		if scene=="zar": game.sim.powers.cast(game.sim,5,TARGET)
		print("PERF ",scene," ",game.sim.tick," ",Time.get_unix_time_from_system())
		var last:=Time.get_ticks_usec()
		for i in 600:
			await frame(1./60.)
			var now:=Time.get_ticks_usec()
			file.store_line("%s,%d,%d,%d"%[scene,now-last,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			last=now
		file.flush()
		print("FIN ",scene," ",game.sim.tick," ",Time.get_unix_time_from_system())
	file.close()

func _biomes():
	for n in 3:
		var opts:=Scene.Basin.Options.normalize({"size":144,"layout":1,"rivers":0 if n<2 else 3,"lakes":n,"mountains":0 if n==0 else 20})
		var m:=Scene.Basin.new(157313+n,opts)
		var sim:=Scene.Walkers.new(m,24)
		game._generate(sim,States.capture_view(game))
		var pos:=point(0,0)
		if n==1: pos=point(m.ponds[0].x+m.ponds[0].z*.66,m.ponds[0].y)
		await view_shot(["llanura","lago","tres-rios"][n],pos,[28.,21.,86.][n])
	var sample:=States.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	game._generate(sample,States.capture_view(game))
	game._free_camera()
	game.guide.clear()
	game.guide.show_land=false
	game.guide.show_names=false
	game.guide.show_boundaries=false
	game.toolbar.show()
	await view_shot("aldea",sample.town.point(sample.town.site.store)+Vector3.UP*1.15,18.,.78)
	check(sample.routes.balanced(),"Economía de la partida de ejemplo")

func _video():
	var title:=Label.new()
	title.add_theme_font_size_override("font_size",15)
	title.add_theme_color_override("font_color",Color("fff3ce"))
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("19282bc9")
	bg.set_content_margin_all(8)
	bg.set_corner_radius_all(4)
	title.add_theme_stylebox_override("normal",bg)
	title.position=Vector2(15,14)
	game.add_child(title)
	game.guide.speed=1
	game.paused=false
	game.sim.weather.choose(game.sim,1)
	var m:=game.map
	var hit:=point(TARGET.x,TARGET.y)
	var origin:=0
	for i in 1380:
		var t:=i/30.
		var u:=0.
		if t<10.:
			u=smoothstep(.0,9.94,t)
			var z:=lerpf(-45.,-34.,u)
			place(point(m.center(z),z),lerpf(27.,13.,smoothstep(0.,6.,t))+4.*smoothstep(7.,10.,t),lerpf(.4,-.31,u))
			title.text="Cuenca del Ámbar   ·   La garganta del río"
		elif t<14.:
			u=smoothstep(10.,14.,t)
			place(point(30.+u*4.,23.),lerpf(15.,19.,u),.17+u*.17)
			title.text="Praderas"
		elif t<18.:
			u=smoothstep(14.,18.,t)
			place(fruit,lerpf(11.,7.4,u),.18-u*.22)
			title.text="Frutales"
		elif t<23.:
			u=smoothstep(18.,23.,t)
			place(hit+Vector3.LEFT*3.*(1.-u),lerpf(17.,26.,u),.43-u*.23)
			title.text="Bosque mixto"
		elif t<33.:
			if i==690: game.sim.powers.cast(game.sim,5,TARGET)
			title.text="Bomba Zar"
			place(hit,26.+27.*smoothstep(24.,26.7,t)-9.*smoothstep(29.,33.,t),.2)
		elif t<45.:
			if i==990:
				origin=game.sim.tick
				check(not game.sim.eco.ash.is_empty(),"Zona árida")
				game.guide.timeout=0.
			for step in 8: game.sim.advance()
			game.visual_time+=1./30.
			title.text="Recuperación acelerada   ·   %.1f años"%[(game.sim.tick-origin)/360.]
		else:
			game.paused=false
			title.text="Ocho años después"
		if t>=33. and t<45.:
			game._sync_visuals(1./30.)
			game.soundscape.update(game,1./30.)
		else:
			game._process(1./30.)
		await process_frame
	check(game.sim.eco.ash.is_empty(),"Final del recorrido")
	print("Vídeo · ",game.sim.tick," pasos · audio ",game.soundscape.played)
