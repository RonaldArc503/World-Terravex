extends "res://tests/toolbar_scene.gd"

# Run at the same 60 Hz of game time on both builds, including world rendering,
# the simulation worker and all power effects. Wall times exclude scene loading.
class Probe extends Scene:
	var cost:=0
	var trace:=false
	var live:=false
	func _process(dt:float):
		var stamp:=Time.get_ticks_usec()
		super(1./60. if trace and not live else dt)
		cost=Time.get_ticks_usec()-stamp

func report(label:String,values:PackedInt64Array):
	if values.is_empty(): return
	values.sort()
	var total:=0
	var slow:=0
	for x in values:
		total+=x
		if x>16667: slow+=1
	print(label," · µs ",JSON.stringify({"frames":values.size(),"mean":total/values.size(),"p95":values[int(values.size()*.95)],"p99":values[int(values.size()*.99)],"peak":values[-1],"over_16ms":slow}))

func _run():
	var args:=OS.get_cmdline_user_args()
	var rate:=int(args[0]) if args else 0
	var height:=float(args[1]) if args.size()>1 else 51.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var probe:=Probe.new()
	probe.live="live" in args
	if probe.live: Engine.max_fps=60
	game=probe
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/zar4000/demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=preload("res://tests/zar_4000.gd").make_world()
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.hint=0.
	game.hour=.36
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.focus=sim.town.point(sim.town.site.store)
	game.zoom=height
	game.target_zoom=height
	for i in 25: await frame(.016)
	check(sim.routes.total()==4000,"Población inicial")
	if "limit" in args:
		game.choose_creature(sim.HUMAN)
		var at:=game.camera.unproject_position(game.focus)
		game._place_creature(at)
		check("4000" in game.guide.message and sim.routes.total()==4000,"Aviso de población")
		await frame(.016)
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/lab/zar4000/limite.png"))
		game.guide.creature=-1
		game.guide.timeout=0.
	game.guide.speed=maxi(rate,1)
	game.paused=rate==0
	probe.trace=true
	game.set_process(true)
	var power:=sim.powers
	var start:=Time.get_ticks_usec()
	power.cast(sim,power.TSAR,sim.town.site.store)
	print("ZAR · velocidad ",rate," · zoom ",height," · tiempo real ",probe.live," · lanzamiento µs ",Time.get_ticks_usec()-start)
	var event:Dictionary=power.events[0]
	var warm:=PackedInt64Array()
	var wave:=PackedInt64Array()
	var cpu:=PackedInt64Array()
	var sim_times:=PackedInt64Array()
	var remaining:=PackedInt64Array()
	var peak:=0
	var done:=-1
	var worst_delay:=0.
	for i in 635:
		var before:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		var duration:=Time.get_ticks_usec()-before
		if event.has("done") and done<0:
			done=i
			print("Tiempo hasta el último daño desde lanzamiento · ",(Time.get_ticks_usec()-start)*.000001," s de pared · reloj del efecto ",event.time)
		if (event.time<0. if probe.live else i<125):
			if i>14: warm.append(duration)
		elif (event.time<4. if probe.live else i<367):
			wave.append(duration)
			cpu.append(probe.cost)
			sim_times.append(game.worker_us)
			if duration>peak or duration>50000:
				peak=maxi(peak,duration)
				print(i," · vivos ",sim.routes.total()," · µs cuadro ",duration," principal ",probe.cost," simulación ",game.worker_us)
		else: remaining.append(duration)
		worst_delay=maxf(worst_delay,game.pending_time)
		if probe.live and done>=0 and event.time>=8.: break
	print("ZAR · fin daño ",done," · bajas/edificios/árboles ",event.counts," · vivos ",sim.routes.total()," · cola máxima ",worst_delay)
	report("Previo",warm)
	report("Onda",wave)
	report("Principal",cpu)
	report("Trabajador",sim_times)
	report("Disipación",remaining)
	check(done>=0 and sim.routes.balanced(),"Daños aplicados y población coherente")
	check(game.camp.crowd.centers.size()<=sim.routes.total(),"Sin figuras de fallecidos")
	if rate==0: check(event.counts.x==4000 and sim.routes.total()==0,"Daño de la Zar")
	print("ZAR VISTA | errores ",errors)
	await finish_test()
