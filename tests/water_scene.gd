extends "res://tests/houses_scene.gd"

const Toss=preload("res://render/bucket_arc.gd")

func _visible_water() -> bool:
	var img:=root.get_texture().get_image()
	var mid:=img.get_size()/2
	for y in range(mid.y-48,mid.y+72):
		for x in range(mid.x-84,mid.x+84):
			if img.get_pixel(x,y).is_equal_approx(Toss.WATER): return true
	return false

func _run():
	folder="res://build/lab/1651/agua/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/1651/video")
	root.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	var record:Array=bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/1651/llegada.bin"))
	var sim:=States.restore(record[1].duplicate(true))
	if not sim:
		push_error("Ejecuta tests/brigade.gd")
		quit(1)
		return
	game._generate(sim,States.capture_view(game))
	game.paused=true
	game.hint=0.
	game.hour=.2
	game._light()
	var g:=game.guide
	g.clear()
	g.camp_open=false
	g.show_names=false
	g.show_land=false
	g.show_boundaries=false
	var t:=sim.town
	var p:=t.people[record[0]]
	var c:=t.buckets[p.id]
	var goal:=t.point(c)
	var spot:=t.point(p.objective)
	var ray:=goal-spot
	_zoom((goal+spot)*.5+Vector3.UP*1.51,7.6)
	game.paused=false
	game.yaw=atan2(-ray.z,ray.x)+.18
	print("Foco ",c," · vecino ",p.first_name," · destino ",p.objective," · edad del fuego ",sim.tick-sim.wild.fires[c])
	var hit:=-1
	var stream:=-1
	var frame:=0
	while frame<120:
		game._process(0.)
		await process_frame
		await RenderingServer.frame_post_draw
		check(not game.atlas.visible and not game.saves.menu.visible,"Cámara libre")
		var img:=root.get_texture().get_image()
		check(img.save_png(ProjectSettings.globalize_path(folder+"%03d.png"%frame))==OK,"Captura")
		if p.task==Town.DOUSE and not p.walking():
			if p.remaining==12 and stream<0:
				stream=frame
				check(sim.wild.fires.has(c),"Agua en vuelo")
			if p.remaining==8 and hit<0:
				hit=frame
				check(not sim.wild.fires.has(c),"El agua llegó al foco")
		for j in 2:
			sim.advance_slice()
			game.visual_time+=sim.SLICE
		frame+=1
		if hit>0 and frame>hit+26: break
	print("Lanzamiento ",stream," · impacto ",hit," · fotogramas ",frame)
	check(stream>0 and hit>stream,"Intervención completa")
	# Repeat through the regular playback clock with the same save at ×5.
	var fast:=States.restore(record[1])
	if not fast:
		push_error("No se pudo recuperar la toma de ×5")
		quit(1)
		return
	game._generate(fast,States.capture_view(game))
	g.clear()
	g.camp_open=false
	g.show_names=false
	game.paused=true
	_zoom((goal+spot)*.5+Vector3.UP*1.51,7.6)
	game.yaw=atan2(-ray.z,ray.x)+.18
	game.paused=false
	g.speed=5
	var visible:=0
	var splash:=0
	for k in 55:
		game._process(1./60.)
		await process_frame
		await RenderingServer.frame_post_draw
		var actor:=fast.town.people[p.id]
		if actor.task!=Town.DOUSE or actor.walking(): continue
		var age:=float(Toss.Brigade.THROW-actor.remaining)
		if age>=Toss.RELEASE and age<Toss.HIT and fast.wild.fires.has(c) and _visible_water(): visible+=1
		elif age>=Toss.HIT and age<Toss.HIT+Toss.SPLASH and not fast.wild.fires.has(c) and _visible_water(): splash+=1
	print("×5 con pasos de cámara de 1/60 s · cuadros con agua ",visible," · salpicadura ",splash)
	check(visible>=5 and splash>=3,"Gesto a máxima velocidad")
	print("AGUA | errores ",errors)
	quit(int(errors>0))
