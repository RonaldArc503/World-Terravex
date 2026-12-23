extends "res://tests/culture_scene.gd"

func open_sample(label:String) -> bool:
	var path:="res://build/lab/murallas/"+label+".bin"
	if not FileAccess.file_exists(path):
		check(false,"Falta "+label)
		return false
	var item:Array=bytes_to_var(FileAccess.get_file_as_bytes(path))
	var sim:=States.restore(item[1])
	if not sim:
		check(false,"Recuperar "+label)
		return false
	game.guide.clear()
	var view:=States.capture_view(game)
	view.settlement=item[0]
	game._generate(sim,view)
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Asedio"
	game.visit_town(item[0])
	game._process(0.)
	menu(game.toolbar.REALMS,KEY_BRACKETLEFT)
	check(game.guide.realm_panel.forts,"Menú Caminos y murallas")
	game.zoom=game.target_zoom
	game._process(0.)
	return true

func _run():
	folder="res://docs/pruebas/murallas/" if "--example" in OS.get_cmdline_user_args() else "res://build/lab/murallas-anterior/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/murallas-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	for phase in ["obra","madera","piedra","muralla"]:
		if open_sample(phase): await snap(phase)
	if not open_sample("asedio"):
		quit(1)
		return
	var panel:=game.guide.realm_panel
	var t:=game.guide.town
	var idx:=t.works.alarm
	check(idx>=0 and idx==panel.gate_index and game.camps[t.number].grilles[idx].visible,"Rastrillo cerrado al llegar el ejército")
	for i in 37: game.sim.advance()
	await snap("asedio")
	var slot:=game.saves.active_id
	var data:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardar")
	if "--example" in OS.get_cmdline_user_args():
		check(DirAccess.copy_absolute(game.save_folder+"/"+slot+"/manual.sav",ProjectSettings.globalize_path(game.saves.SIEGE))==OK,"Copiar ejemplo")
	for event in ["road","gate"+str(idx),"districts","forts"]:
		if panel.buttons.has(event):
			click(panel.buttons[event].get_center())
			game.zoom=game.target_zoom
			await snap(event)
		else: check(false,"Botón "+event)
	check(game.saves.load_slot(slot,"manual"),"Recuperar el asedio")
	game._process(0.)
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Estado idéntico")
	menu(game.toolbar.SETTINGS,KEY_EQUAL)
	game._process(0.)
	check(game.saves.active_id!=slot and game.paused and panel.forts,"Asedio independiente en pausa")
	var net:=game.sim.routes
	var defending:=net.towns[net.dest]
	for step in net.campaign.BATTLE:
		if net.leg==net.BACK: break
		game.sim.advance()
		if step==24: await snap("combate")
	check(net.leg==net.BACK and net.campaign.battle_at<0,"Retirada de la puerta")
	await snap("retirada")
	check(not game.camps[defending.number].grilles[idx].visible,"Apertura tras el asedio")
	var riders:=net.party.duplicate()
	for step in 1200:
		if net.mode==net.IDLE: break
		game.sim.advance()
	check(net.mode==net.IDLE and defending.works.alarm==-1 and net.balanced(),"Regreso y balance")
	print("Retirada ",riders," · ",net.campaign.last_result)
	if open_sample("reparacion"): await snap("reparacion")
	menu(game.toolbar.SETTINGS,KEY_EQUAL)
	game._process(0.)
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Perfil para reinicio")
	open_tab(game.toolbar.REALMS,"Desarrollo")
	await snap("menu")
	print("ESCENA DE MURALLAS | errores ",errors)
	quit(1 if errors else 0)
