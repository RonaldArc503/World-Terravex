extends "res://tests/toolbar_scene.gd"

func _run():
	var args:=OS.get_cmdline_user_args()
	var mode:="despues" if args.is_empty() else args[0]
	folder="res://build/lab/ruinas/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	root.add_child(game)
	game.set_process(false)
	var sim:=States.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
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
	var t:=sim.town
	var cell:=t.site.store
	game.focus=t.point(cell)+Vector3.UP*1.15
	game.zoom=33.
	game.target_zoom=game.zoom
	game.yaw=.32
	if mode=="video":
		for i in 372:
			if i==39: sim.powers.cast(sim,5,cell)
			game._process(1./30.)
			await process_frame
		quit()
		return
	print("CIUDAD ",cell," personas ",t.living.size()," edificios ",t.damage.targets(t,true).size()," obras ",t.huts.size()-t.completed," molinos en obras ",t.mill.sites.size()-t.mill.completed)
	await shot(mode+"-ciudad")
	sim.powers.cast(sim,5,cell)
	for i in 103:
		await frame(.1)
		if i==42: print("ONDA ",sim.powers.events[0].get("counts"))
	await shot(mode+"-impacto")
	if mode!="antes": _check_city()
	game.zoom=17.
	game.target_zoom=game.zoom
	await shot(mode+"-detalle")
	if mode!="antes":
		game.zoom=86.
		game.target_zoom=game.zoom
		await shot(mode+"-lejos")
		_check_city()
		game.zoom=33.
		game.target_zoom=game.zoom
		game.hour=PI
		game._light()
		await shot(mode+"-noche")
		_check_city()
		check(game.firelight.lamps.is_empty() and game.firelight.torches.multimesh.instance_count==0,"Sin faroles nocturnos")
		var copy:=States.restore(States.capture(sim))
		check(copy!=null,"Recarga con la ciudad arrasada")
		if copy:
			game._generate(copy,States.capture_view(game))
			game._free_camera()
			game.hour=.36
			game._light()
			game.paused=true
			game.focus=copy.town.point(cell)+Vector3.UP*1.15
			game.zoom=33.
			game.target_zoom=game.zoom
			game.yaw=.32
			await shot(mode+"-recarga")
			_check_city()
			for i in 2100: copy.advance()
			await shot(mode+"-regeneracion")
			check(copy.eco.ash.is_empty(),"Terreno regenerado")
			_check_city()
	print("Primer impacto ",t.damage.sites.size()," solares afectados. Segundo impacto ",sim.powers.impact(sim,5,cell))
	print("CIUDAD · errores ",errors)
	game.soundscape.reset()
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	quit(int(errors>0))

func _check_city():
	var c:=game.camp
	var visible:=0
	var total:=0
	for group in c._structures()+[c.grilles,[c.sails,c.vessel,c.spring,c.basket]]:
		for obj in group:
			if obj:
				total+=1
				if obj.is_visible_in_tree(): visible+=1
	print("Zoom ",game.zoom," · visibles ",visible," de ",total," · fragmentos ",c.rubble.visible_instance_count if c.rubble else 0)
	check(total>=35 and visible==0,"Ciudad arrasada")
	check(c.rubble!=null and c.rubble.visible_instance_count<20,"Restos dispersos")
