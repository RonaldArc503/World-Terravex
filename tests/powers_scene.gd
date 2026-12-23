extends "res://tests/toolbar_scene.gd"

func _run():
	folder="res://build/lab/barra/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var world=Store._read("res://examples/molinos.sav",true).snapshot.world
	var movie:="--movie" in OS.get_cmdline_user_args()
	for code in [KEY_F19,KEY_F18,KEY_F20,KEY_F21]:
		var sim:=States.restore(world.duplicate(true))
		game._generate(sim,States.capture_view(game))
		game._free_camera()
		game.paused=true
		game.hint=0.
		game.hour=.36
		var g:=game.guide
		g.clear()
		g.camp_open=false
		g.opened=false
		g.show_names=false
		g.show_land=false
		game.focus=sim.town.point(sim.town.site.store)+Vector3.UP*1.15
		var kind:=Nature.KEYS.find(code)
		game.zoom=20. if kind==5 else (17. if kind in [6,7] else 29.)
		game.target_zoom=game.zoom
		game.yaw=.78
		for i in 4: await frame(1./30.)
		open_tab(game.toolbar.ARMS,"Poderes")
		for i in (25 if movie else 9): await frame(1./30.)
		if kind==5 and not movie: await shot("menu-fx")
		menu(game.toolbar.ARMS,code)
		var pt:=game.camera.unproject_position(game.focus)
		hover(pt)
		for i in (18 if movie else 4): await frame(1./30.)
		var preview:=g.preview
		if kind==5 and not movie:
			game.zoom=177.
			game.target_zoom=game.zoom
			await shot("radio-zar")
			game.zoom=20.
			game.target_zoom=game.zoom
			await frame(1./30.)
			hover(pt)
			preview=g.preview
		click(pt)
		check(sim.powers.events.size()==1 and sim.powers.events[0].cell==preview,"Lanzar "+str(kind))
		hover(Vector2(5,110))
		key(KEY_ESCAPE)
		var before:=sim.town.living.size()
		var close:=game.zoom
		var wide:=65. if kind==5 else 30.
		var fps:=30. if movie else 10.
		var duration:float=sim.powers.WINDUP[kind]+sim.powers.DURATION[kind]+.65
		var minimum:=(262 if kind==6 else 170) if movie else 97
		for i in maxi(ceili(duration*fps),minimum):
			if kind in [5,6]:
				var time:=float(i)/fps
				game.zoom=lerpf(close,wide,smoothstep(1.36,3.54,time))
				game.target_zoom=game.zoom
			await frame(1./fps)
			if not movie and i in [6,12,18,22,25,32,39,53,79]:
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path(folder+"efecto-%d-%d.png"%[kind,i]))
		print("Poder ",kind," · suelo ",sim.eco.ash.size())
		print("Actores ",game.power_view.after.stats," audio ",game.soundscape.played)
		check(sim.eco.ash.is_empty() if kind==7 else not sim.eco.ash.is_empty(),"Huella del impacto")
		if kind==7: check(sim.town.living.size()<before,"Desintegración")
		if kind==5 or kind==6:
			check(game.soundscape.played.has("descenso") and game.soundscape.played.has("detonacion"),"Audio de bomba")
			check(sim.powers.events.is_empty() and game.power_view.sequences.is_empty(),"Fin de la explosión")
		if movie and kind==5:
			game.paused=false
			for frame_index in 126:
				for step in 20: sim.advance()
				g.notify("Recuperación acelerada · %.1f años"%(float(frame_index+1)/18.))
				await frame(0.)
			check(sim.eco.ash.is_empty(),"El suelo vuelve a verde")
	if movie: await _bonus(world)
	print("PODERES · errores ",errors)
	quit(int(errors>0))

func _bonus(world):
	var sim:=States.restore(world.duplicate(true))
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.guide.clear()
	game.guide.show_land=false
	game.guide.show_names=false
	game.hint=0.
	game.hour=.36
	var origin:=sim.town.site.store
	var center:=sim.town.point(origin)
	var victim
	for p in sim.town.living:
		if p.service.joined<0 and p.current.distance_to(center)<10.:
			victim=p
			if p.current.distance_to(center)>4.: break
	var at:Vector3=victim.current
	game.focus=at+Vector3.UP*.65
	game.zoom=10.
	game.target_zoom=game.zoom
	game.guide.notify("Rayo · impacto cercano")
	for i in 109:
		if i in [22,39]: Nature.cast(sim,at,true)
		await frame(1./30.)
	check(not victim.alive,"Baja por rayo")
	for i in 42:
		var u:=smoothstep(0.,41.,i)
		game.focus=at.lerp(center,u)
		game.zoom=lerpf(10.,58.,u)
		game.target_zoom=game.zoom
		await frame(1./30.)
	game.guide.notify("Agujero negro y dos bombas simultáneas")
	sim.powers.cast(sim,5,origin)
	sim.powers.cast(sim,6,origin+Vector2i(-24,-4))
	sim.powers.cast(sim,4,origin+Vector2i(18,4))
	for i in ceili((sim.powers.WINDUP[5]+sim.powers.DURATION[5]+.65)*30.): await frame(1./30.)
	check(sim.powers.events.is_empty(),"Fin de los tres impactos")
