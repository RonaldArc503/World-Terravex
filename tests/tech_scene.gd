extends "res://tests/realm_scene.gd"

func load_state(label:String):
	var file:="res://build/lab/"+label+".bin"
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes(file)))
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Tecnología"
	game.paused=true
	game.hint=0.
	game.visit_town(sim.routes.origin if sim.routes.mode==sim.routes.WAR else 0)
	game._process(0.)
	menu(game.toolbar.REALMS,KEY_I)
	game.zoom=game.target_zoom
	game._process(0.)

func _run():
	folder="res://docs/pruebas/tecnologia/" if "--example" in OS.get_cmdline_user_args() else "res://build/lab/tecnologia-anterior/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/tecnologia-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	load_state("taller")
	await snap("taller")
	var panel:=game.guide.realm_panel
	check(panel.technology and game.guide.town.tech.order>=0,"Trabajo en curso")
	var workshop:=game.guide.town
	var amount:=workshop.tech.made
	for k in 300:
		game.sim.advance()
		if workshop.tech.made!=amount: break
	check(workshop.tech.made.x==amount.x+1 and game.sim.routes.balanced(),"Lanza terminada con coste real")
	load_state("tecnologia")
	await snap("arsenal")
	var sim:=game.sim
	var net:=sim.routes
	var a:=net.towns[net.origin]
	var b:=net.towns[net.dest]
	check(a.tech.total(0)>0 and a.tech.total(1)>0 and not a.tech.armor.is_empty(),"Arsenal en uso")
	click(panel.buttons[net.dest].get_center())
	await snap("defensa")
	check(panel.technology and game.guide.town==b,"Tecnología por aldea")
	click(panel.buttons[net.origin].get_center())
	await process_frame
	var saved:=var_to_bytes([States.capture(sim),States.capture_view(game)])
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardar tecnología")
	var slot:=game.saves.active_id
	if "--example" in OS.get_cmdline_user_args():
		var path:=game.save_folder+"/"+slot+"/manual.sav"
		check(DirAccess.copy_absolute(path,ProjectSettings.globalize_path("res://examples/tecnologia.sav"))==OK,"Ejemplo")
	click(panel.buttons.military.get_center())
	await snap("campana")
	check(panel.military and not panel.technology,"Ejército")
	click(panel.buttons.follow.get_center())
	game.zoom=7.
	game.target_zoom=7.
	await snap("marcha")
	var prior:=a.tech.fallen.size()+b.tech.fallen.size()
	for step in 1600:
		sim.advance()
		if net.campaign.battle_at>=0 and sim.tick-net.campaign.battle_at==50: break
	check(net.campaign.battle_at>=0,"Batalla")
	await snap("batalla")
	for step in net.campaign.BATTLE:
		sim.advance()
		if net.leg==net.BACK: break
	game._process(0.)
	var fallen:=a.tech.fallen.size()+b.tech.fallen.size()-prior
	print("Paso ",sim.tick," · ",net.campaign.last_result," · ",a.tech.fallen," / ",b.tech.fallen)
	check(fallen>0 and net.balanced(),"Bajas y balance")
	for t in [a,b]:
		for id in t.tech.fallen:
			check(not game.camp.figures.has(id),"Retirada del caído")
	menu(game.toolbar.REALMS,KEY_K)
	game.zoom=game.target_zoom
	await snap("cronica")
	click(panel.buttons.military.get_center())
	await snap("resultado")
	check(game.saves.load_slot(slot,"manual"),"Reanudar")
	await snap("restaurado")
	check(saved==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Estado y pestaña restaurados")
	menu(game.toolbar.SETTINGS,KEY_F10)
	check(game.saves.active_id!=slot and game.guide.realm_panel.technology and game.paused and game.sim.routes.mode==net.WAR,"Ejemplo desde menú")
	print("ESCENA DE TECNOLOGÍA | errores ",errors)
	quit(1 if errors else 0)
