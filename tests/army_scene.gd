extends "res://tests/realm_scene.gd"

func _run():
	folder="res://docs/pruebas/ejercito/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/ejercito-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	menu(game.toolbar.SETTINGS,KEY_MINUS)
	game._process(0.)
	var net:=game.sim.routes
	var g:=game.guide
	var fx:=game.camp.battle
	var panel:=g.realm_panel
	var saved:=false
	var flashes:={}
	var air:=0
	var strikes:=0
	var blocks:=0
	var pose:={}
	var before:=States.restore(States.capture(game.sim))
	check(before!=null,"Copia independiente")
	if not before:
		quit(1)
		return
	game.follow=-1
	game.camp_view=false
	game.zoom=10.
	game.target_zoom=10.
	game.focus=game._arena()+Vector3.UP
	game.yaw=1.18
	game.guide.clear()
	game.guide.camp_open=false
	game.paused=false
	for j in 151:
		game.sim.advance()
		before.advance()
		game._process(0.)
		if net.campaign.battle_at<0: break
		for id in fx.fighters:
			var p:=game.sim.town.people[id]
			if game.sim.tick==p.service.strike: pose[p.service.style]=true
		if not fx.arrows.is_empty(): air+=1
		if not fx.sparks.is_empty(): blocks+=1
		for id in fx.hits:
			if fx.hits[id]>=1.: continue
			flashes[id]=true
			strikes+=1
			check(game.camp.figures[id].material_override.get_shader_parameter("impact")>.8,"Impacto en rojo")
		if j<22: continue
		game.paused=true
		if not fx.arrows.is_empty() and not saved and net.campaign.shots.any(func(shot): return shot[7]==3 and shot[2].distance_to(shot[3])>=4. and game.sim.tick-shot[4]==1):
			var arrow:=fx.arrows.duplicate(true)
			var center:=game.focus
			var angle:=game.yaw
			for shot in net.campaign.shots:
				if shot[7]!=3 or shot[2].distance_to(shot[3])<4. or game.sim.tick-shot[4]!=1: continue
				var line:Vector3=shot[3]-shot[2]
				game.yaw=atan2(-line.z,line.x)+.22
				game.focus=shot[2].lerp(shot[3],.5)
				game.zoom=8.
				game.target_zoom=8.
				break
			await snap("vuelo")
			check(arrow==fx.arrows,"La pausa congela el vuelo")
			menu(game.toolbar.SETTINGS,KEY_F5)
			check(game.saves.flush(),"Guardar proyectil")
			var slot:=game.saves.active_id
			var path:=game.save_folder+"/"+slot+"/manual.sav"
			var snap_data=game.saves.store._read(path,true)
			check(not snap_data.is_empty(),"Abrir guardado")
			if not snap_data.is_empty():
				var copy:=States.restore(snap_data.snapshot.world)
				check(copy!=null and var_to_bytes(States.capture(game.sim))==var_to_bytes(States.capture(copy)),"Vuelve a cargar el vuelo")
			saved=true
			game.focus=center
			game.yaw=angle
			game.zoom=10.
			game.target_zoom=10.
		if not fx.sparks.is_empty() and not done.has("bloqueo"): await snap("bloqueo")
		if not fx.hits.is_empty() and not done.has("impacto"): await snap("impacto")
		if j==48:
			game.guide.select_town(net.dest)
			game.guide.camp_open=true
			game.focus=net.towns[net.dest].center()+game.camera.basis.x*5.
			game.zoom=32.
			game.target_zoom=32.
			await snap("refugios")
			game.guide.select_town(net.origin)
		if j==56:
			menu(game.toolbar.REALMS,KEY_BRACKETRIGHT)
			game.zoom=game.target_zoom
			await snap("ejercito")
			check(g.realms_open and panel.roster and panel.military,"Ejército desde Reinos")
			if panel.buttons.has("next"):
				click(panel.buttons.next.get_center())
				await snap("segunda")
				check(panel.squad==1,"Segunda página")
			var selected:=-1
			for action in panel.buttons:
				if action is String and action.begins_with("unit"):
					selected=int(action.trim_prefix("unit"))
					click(panel.buttons[action].get_center())
					break
			game.zoom=game.target_zoom
			await snap("seguimiento")
			check(selected>=0 and game.follow==game.population+selected and not g.routes_open,"Seguir soldado sin rutas")
			if selected>=0:
				var target:Vector3=game.camp.figures[selected].position+Vector3.UP*.85
				check(game.focus.distance_to(target)<1.2,"Cámara sobre el soldado")
			game.follow=-1
			game.zoom=70.
			game.target_zoom=70.
			game._process(0.)
			check(fx.hits.is_empty() and fx.arrows.is_empty(),"Sin efectos a gran distancia")
			game.zoom=10.
			game.target_zoom=10.
		game.paused=false
	check(var_to_bytes(States.capture(before))==var_to_bytes(States.capture(game.sim)),"La cámara y el sonido no alteran la batalla")
	game.paused=true
	await snap("tregua")
	check(net.leg==net.BACK and fx.hits.is_empty() and fx.arrows.is_empty() and g.tags.fighting.is_empty(),"Tregua sin efectos")
	check(saved and air>0 and blocks>0 and strikes>0 and fx.sound.emitted>0,"Proyectiles, bloqueos, heridas y audio")
	print("Pasos con flecha ",air," · bloqueos ",blocks," · heridas ",strikes," · afectados ",flashes.size()," · ataques ",pose.keys()," · sonidos iniciados ",fx.sound.emitted)
	print(net.campaign.last_result)
	print("ESCENA MILITAR | errores ",errors)
	# Let the audio mixer release the last attack and ambient streams.
	game.set_process(false)
	for voice in fx.sound.pool:
		voice.stop()
		voice.stream=null
	if game.soundscape.available: game.soundscape.reset()
	await create_timer(.3).timeout
	quit(1 if errors else 0)
