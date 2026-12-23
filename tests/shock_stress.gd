extends "res://tests/toolbar_scene.gd"

func _run():
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/barra/fx-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var sim:=States.restore(Store._read("res://examples/estrategia.sav",true).snapshot.world)
	var net:=sim.routes
	var origin:=sim.town.site.store
	var total:=sim.town.people.filter(func(p):return p.alive).size()
	for i in 3000-total:
		var t:=net.towns[i%net.towns.size()]
		var p=t.family._newcomer(t,(i/4)%2==0,25,0)
		t.family.arrivals+=1
		var at:=t.site.store+Vector2i((i*7)%37-18,(i*11)%29-14)
		if t.nav.walkable(at):
			t.nav.occupied[t.nav.index(p.cell)]-=1
			p.cell=at
			p.current=t.point(at)
			p.previous=p.current
			t.nav.occupied[t.nav.index(p.cell)]+=1
	for t in net.towns: t.family.house(t)
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.guide.clear()
	game.guide.show_land=false
	game.guide.show_names=false
	game.hint=0.
	game.zoom=51.
	game.target_zoom=51.
	game.focus=sim.town.point(origin)
	for i in 35: await frame(.016)
	var base_start:=Time.get_ticks_usec()
	for i in 100: await frame(.016)
	print("Base FPS ",100000000./(Time.get_ticks_usec()-base_start))
	for scenario in 2:
		var durations:=PackedFloat32Array()
		var start:=Time.get_ticks_usec()
		if scenario==0: sim.powers.cast(sim,7,origin)
		else:
			sim.powers.cast(sim,5,origin)
			sim.powers.cast(sim,6,origin+Vector2i(-24,-4))
			sim.powers.cast(sim,4,origin+Vector2i(18,4))
		for i in 620:
			var a:=Time.get_ticks_usec()
			await frame(1./60.)
			durations.append((Time.get_ticks_usec()-a)*.001)
			if i==142: print("Simultáneos ",sim.powers.events.size()," figuras ",game.power_view.after.active.size()," VRAM MiB ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)
			if sim.powers.events.is_empty() and game.power_view.after.active.is_empty(): break
		var span:=(Time.get_ticks_usec()-start)*.000001
		durations.sort()
		var n:=durations.size()
		var alive:=sim.town.people.filter(func(p):return p.alive).size()
		print("Fase ",scenario," vivos ",alive," · ",n," frames · ",n/span," FPS · p95 ",durations[int(n*.95)]," p99 ",durations[int(n*.99)]," máximo ",durations[-1]," ms · pool ",game.power_view.after.peak)
		if scenario==0: check(alive==1500 and sim.eco.ash.is_empty(),"Eclipse mundial")
		else: check(sim.eco.ash.size()>=4000 and alive<1500,"Tres poderes simultáneos")
		check(game.power_view.sequences.is_empty() and game.power_view.after.active.is_empty(),"Sin animaciones huérfanas")
		check(net.balanced() and States.restore(States.capture(sim))!=null,"Partida recuperable")
	for i in 5: sim.advance()
	check(net.balanced() and States.restore(States.capture(sim))!=null,"Continuidad")
	print("CARGA VISUAL · errores ",errors)
	quit(int(errors>0))
