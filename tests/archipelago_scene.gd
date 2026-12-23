extends "res://tests/toolbar_scene.gd"

# Replay the checkpoints produced by tests/archipelago.gd without touching
# the player's slots. Leave a real mid-crossing save for the packaged game.
func _run():
	folder="res://build/lab/archipielago/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"mundo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	for label in ["astillero","travesia","desembarco","regreso"]:
		var file:=FileAccess.open(folder+label+".bin",FileAccess.READ)
		var sim:=States.restore(file.get_var()) if file else null
		if not sim:
			check(false,"Falta la etapa "+label+" de tests/archipelago.gd")
			break
		game._generate(sim,States.capture_view(game))
		game.saves.active_id=game.saves.store.new_id()
		game.saves.title="Islas del Ámbar"
		game._free_camera()
		game.paused=true
		game.hint=0.
		game.hour=.36
		game._light()
		var g:=game.guide
		g.clear()
		g.camp_open=false
		g.opened=false
		g.show_names=false
		g.show_land=false
		g.timeout=0.
		var t:=sim.town
		var p:=t.port
		game.camp_view=true
		game.yaw=.35
		if label in ["astillero","travesia"]:
			game.open_port(0)
			if label=="travesia": game.view_boat()
			game.zoom=game.target_zoom
			await frame(.016)
			check(g.port_open and g.town==t and p.pier(t)!=t.site.water,"Muelle marítimo independiente del manantial")
			if label=="travesia":
				check(game.saves.checkpoint() and game.saves.load_slot(game.saves.active_id,"auto"),"Guardar y cargar desde el panel de navegación")
				var restored:=game.sim.town.port
				check(game.sim.tick==sim.tick and restored.crew==p.crew and restored.sample(game.sim.town,restored.fraction()).is_equal_approx(p.sample(t,p.fraction())),"Tripulación y posición de la travesía")
				print("Viaje de prueba ",game.saves.active_id," tick ",sim.tick)
				game.paused=true
				game.open_port(0)
				game.view_boat()
				game.zoom=game.target_zoom
				await frame(.016)
		else:
			var b:=sim.routes.towns[1]
			var land:=b.point(b.site.water)
			var pier:=p.sample(t,1.) if label=="desembarco" else b.point(b.site.store)
			game.focus=land.lerp(pier,.45)+Vector3.UP*.52
			game.zoom=12. if label=="desembarco" else 22.
			game.target_zoom=game.zoom
			await frame(.016)
		await shot(label)
		if label=="travesia":
			check(game.camps.size()==1,"Costa libre hasta la llegada")
			game.visit_town(1)
			var e:=game.sim.map.edits
			var coast:=game.sim.routes.towns[1].site.water
			var fill:={}
			for y in range(-3,4):
				for x in range(-3,4): fill[coast+Vector2i(x,y)]=1.
			e.begin()
			e.paint(game.sim,e.LAND,fill,1.)
			e.commit()
			await frame(.016)
			check(game.camps.size()==1 and game.sim.routes.towns.size()==1 and g.town==game.sim.town,"Sin aldea fantasma tras cerrar la costa")
		elif label=="desembarco":
			check(game.camps.size()==2,"La colonia aparece al desembarcar")
	print("ARCHIPIÉLAGO UI · errores ",errors)
	await finish_test()
