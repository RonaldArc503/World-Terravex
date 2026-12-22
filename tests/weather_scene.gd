extends "res://tests/houses_scene.gd"

const Store=preload("res://persistence/save_store.gd")
const Weather=preload("res://simulation/weather.gd")

func _menu():
	click(game.toolbar.headers[0].get_center())
	click(game.toolbar.items.weather.get_center())
	check(game.toolbar.items.has("weather_storm"),"Submenú de clima")

func _shot(name:String):
	var img:=root.get_texture().get_image()
	check(img.save_png(ProjectSettings.globalize_path(folder+name+".png"))==OK,name)

func _run():
	folder="res://build/lab/1653/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo")
	root.add_child(game)
	game.set_process(false)
	var sim:=States.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	game._generate(sim,States.capture_view(game))
	game.hint=0.
	game.paused=true
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.guide.show_boundaries=false
	game.guide.speed=1
	game.hour=.36
	game._light()
	var c:=Vector2i(-8,-5)
	var w:=sim.weather
	var mix:=game.soundscape
	check(mix.available,"Mezclador activo")
	mix.rng.seed=4646
	_zoom(sim.town.point(c)+Vector3.UP*1.75,14.)
	game.yaw=.78
	for i in 3:
		game._process(0.)
		await process_frame
		await RenderingServer.frame_post_draw
	_menu()
	await process_frame
	await RenderingServer.frame_post_draw
	_shot("menu")
	click(game.toolbar.items.weather_storm.get_center())
	check(w.mode==w.STORM and w.aim==c,"Tormenta sobre la vista actual")
	game.guide.timeout=0.
	game.paused=false
	var bolt:=-1
	var thunder:=-1
	var start:=sim.tick
	print("Inicio de toma ",Engine.get_frames_drawn())
	for i in 195:
		game._process(.04)
		await process_frame
		await RenderingServer.frame_post_draw
		if i==0: _shot("despejado")
		if w.strikes>0 and bolt<0:
			bolt=i
			check(sim.wild.fires.has(c) and game.weather_view.flash>.85,"Relámpago e ignición simultáneos")
			_shot("rayo")
		if thunder<0 and (mix.played.has("trueno1") or mix.played.has("trueno2")):
			thunder=i
		if i==74: _shot("tormenta")
		if i==188: _shot("despues")
	print("Rayo ",bolt," · trueno ",thunder," · focos apagados ",w.quenched," · pasos ",sim.tick-start)
	check(bolt>0 and thunder>bolt and thunder-bolt<8,"Retardo cercano")
	check(mix.played.has("aguacero"),"Se oye la lluvia fuerte")
	check(w.quenched>0 and not sim.wild.fires.has(c),"La tormenta también apaga el árbol")
	game.paused=true
	var old:=game.weather_view.elapsed
	var tick:=sim.tick
	for i in 3: game._process(.1)
	check(old==game.weather_view.elapsed and tick==sim.tick,"Pausa congela las gotas y el ciclo")
	_menu()
	click(game.toolbar.items.weather_last.get_center())
	check(game.target_zoom==13. and game.focus.x==c.x and game.focus.z==c.y,"Visitar el impacto")
	# Move away after requesting a strike to check propagation by distance.
	w.choose(sim,w.CLEAR)
	w.choose(sim,w.STORM,c)
	game.focus.x+=55.
	game.paused=false
	var distant:=-1
	var rumble:=-1
	for i in 80:
		game._process(.04)
		await process_frame
		await RenderingServer.frame_post_draw
		if w.strikes==2 and distant<0: distant=i
		if mix.played.has("retumbo") and rumble<0: rumble=i
	print("Segundo rayo ",distant," · retumbo ",rumble)
	check(distant>0 and rumble-distant>thunder-bolt and rumble-distant<33,"Trueno lejano con mayor retardo")
	game.focus.x-=55.
	_menu()
	click(game.toolbar.items.weather_rain.get_center())
	game.paused=false
	game.guide.speed=5
	for i in 36:
		game._process(.04)
		await process_frame
		await RenderingServer.frame_post_draw
	_shot("lluvia")
	check(w.sky==w.RAIN and mix.wanted.has("lluvia") and not mix.wanted.has("aguacero"),"Lluvia normal a ×5")
	_menu()
	click(game.toolbar.items.weather_clear.get_center())
	for i in 24:
		game._process(.04)
		await process_frame
		await RenderingServer.frame_post_draw
	check(not game.weather_view.visible and not mix.wanted.has("lluvia"),"Despejado sin lluvia ni sonido residual")
	_menu()
	click(game.toolbar.items.weather_auto.get_center())
	check(w.mode==w.AUTO and w.until>sim.tick,"Regreso al ciclo automático")
	mix.reset()
	for i in 6: await process_frame
	print("ESCENA CLIMA | errores ",errors)
	quit(int(errors>0))
