extends "res://tests/terraform_scene.gd"

func metrics(label:String,times:PackedFloat64Array):
	times.sort()
	var sum:=0.
	for v in times: sum+=v
	print("CARGA ",label," ",JSON.stringify({"frames":times.size(),"fps":snappedf(1000.*times.size()/sum,.1),"p95_ms":times[int(.95*times.size())],"peak_ms":times[-1],"ram_godot_MiB":OS.get_static_memory_usage()>>20,"vram_godot_MiB":int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))>>20,"celdas":game.map.edits.cells.size(),"frentes":game.sim.routes.strategy.fronts.size(),"humanos":game.sim.routes.total(),"tick":game.sim.tick}))

func sample(count:int,paint:bool):
	var times:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var ed:=game.editor
	for n in count:
		if paint and n%36==0 and not ed.busy():
			ed.select(game,[Geo.HILL,Geo.LAND,Geo.WATER,Geo.SHALLOW,Geo.SMOOTH][n/36%5])
			ed.radius=21
			ed.shape=ed.SOFT
			var mid:=root.get_visible_rect().get_center()+Vector2(112-44*(n/36%5),58-12*(n/36%5))
			hover(mid)
			click(mid)
		await process_frame
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		times.append((now-start)*.001)
		start=now
	metrics("edición" if paint else "base",times)

func _run():
	folder="res://build/lab/terraformacion/carga/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"mundo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	for n in 6: await frame(.016)
	var snapshot:Dictionary=Store._read("res://examples/estrategia.sav",true).snapshot
	var sim:=States.restore(snapshot.world)
	var net:=sim.routes
	for i in 4000-net.total():
		if not sim.place(sim.HUMAN,net.towns[i%net.towns.size()].site.store):
			check(false,"Poblar los reinos")
			break
	print("11 · ",net.total()," personas | ",net.towns.size()," aldeas | ",net.strategy.fronts.size()," frentes | ",sim.nav.area)
	check(net.total()==4000 and net.strategy.fronts.size()>0,"Población y guerra")
	game._generate(sim,snapshot.view)
	await view(Vector2i.ZERO,105.,.31)
	game.guide.speed=1
	game.paused=false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if "--uncapped" in OS.get_cmdline_user_args(): Engine.max_fps=0
	print("Límite de FPS ",Engine.max_fps)
	game.set_process(true)
	for n in 45: await process_frame
	await sample(100,false)
	var tick:=sim.tick
	await sample(180,true)
	game.set_process(false)
	await settle()
	check(sim.tick>tick and sim.map.edits.cells.size()>1400,"Edición en tiempo real")
	check(net.balanced(),"Balance")
	game.paused=true
	await shot("11-guerra")
	key(KEY_ESCAPE)
	await saved("guerra y relieve")
	print("ESTRÉS · errores ",errors)
	await finish_test()
