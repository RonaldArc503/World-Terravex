extends "res://tests/toolbar_scene.gd"

# Compare both powers with the same camera, terrain, simulation and timing.
const LAB="res://build/lab/zar/"
const SHOTS:=[1,4,7,12,18,23,26,34,44,46,52,62,68,84,108,140,178,219,246]

func _run():
	var args:=OS.get_cmdline_user_args()
	var mode:="nuevo" if args.is_empty() else args[0]
	var video:=mode.begins_with("video")
	folder=LAB+mode+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"perfil")
	root.add_child(game)
	game.set_process(false)
	var world:Dictionary=Store._read("res://examples/molinos.sav",true).snapshot.world
	for kind in [5,6]:
		if args.size()>1 and args[1]!=str(kind): continue
		var sim:=States.restore(world.duplicate(true))
		game._generate(sim,States.capture_view(game))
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
		var cell:=sim.town.site.store
		game.focus=sim.town.point(cell)+Vector3.UP*(3.1 if kind==5 else 1.5)
		game.zoom=49. if kind==5 else 23.
		if mode=="cerca": game.zoom*=.46
		if mode=="lejos": game.zoom*=2.3
		game.target_zoom=game.zoom
		game.yaw=.32 if kind==5 else .78
		for i in (30 if video else 3):
			game._process(1./30.)
			await process_frame
		sim.powers.cast(sim,kind,cell)
		var event:Dictionary=sim.powers.events[0]
		var last_time:float=event.time
		var end:=maxi(247 if kind==5 else 179,ceili(sim.powers.DURATION[kind]*30.)+7)
		for i in range(-62,end):
			if not video and i%3!=0 and i not in SHOTS: continue
			var dt:=1./30. if video else float(i)/30.-last_time
			last_time=float(i)/30.
			if video and i>100:
				game.zoom=(49. if kind==5 else 23.)*(1.-.31*smoothstep(100.,217.,float(i)))
				game.target_zoom=game.zoom
			game._process(dt)
			await process_frame
			if not video and i in SHOTS:
				await RenderingServer.frame_post_draw
				var file:=folder+str(kind)+"-"+str(i)+".png"
				check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))==OK,file)
		print("Poder ",kind," · bajas, edificios y árboles ",event.counts," · casillas ",sim.eco.ash.size())
		check(sim.powers.events.is_empty() and game.power_view.sequences.is_empty(),"Fin de la secuencia")
		check(event.counts.y>0 and sim.routes.balanced(),"Daño y contabilidad")
		check(game.soundscape.played.has("descenso") and game.soundscape.played.has("detonacion"),"Efectos de sonido")
	print("ARTE DE EXPLOSIONES · errores ",errors)
	if not video:
		game.soundscape.reset()
		await create_timer(.15).timeout
		game.queue_free()
		await process_frame
	quit(int(errors>0))
