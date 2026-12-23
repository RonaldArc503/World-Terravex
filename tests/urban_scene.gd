extends "res://tests/realm_scene.gd"

func _run():
	folder="res://docs/pruebas/culturas/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/urbano-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/poblacion/urbana.bin")))
	if not sim:
		push_error("Prepara el ensayo con population.gd -- --wide --snapshot")
		quit(1)
		return
	game._generate(sim,States.capture_view(game))
	game.visit_town(0)
	game.zoom=game.target_zoom
	await snap("barrio")
	var t:=sim.town
	check(t.living.size()>24 and t.huts.size()>8 and t.fields.size()>9,"Barrio grande")
	for i in range(5,t.huts.size()):
		menu(game.toolbar.REALMS,KEY_U)
		check(game.guide.hut_id==i,"Elegir la casa %d"%i)
	game.zoom=game.target_zoom
	await snap("vivienda")
	for i in t.fields.size():
		menu(game.toolbar.REALMS,KEY_J)
		check(game.guide.field_id==i,"Elegir el campo %d"%i)
	game.zoom=game.target_zoom
	await snap("parcela")
	menu(game.toolbar.REALMS,KEY_B)
	game.zoom=game.target_zoom
	game._process(0.)
	menu(game.toolbar.CREATURES,sim.HUMAN)
	var before:=t.living.size()
	for y in range(105,320,7):
		var target:=Vector2(356,y)
		if not sim.host(game.guide.ground_cell(target)): continue
		for j in 10: click(target)
		break
	print("Clics válidos con Humano · ",t.living.size()-before," · habitantes ",t.living.size()," · plazas ",t.family.beds(t))
	check(t.living.size()==before+10,"Un adulto por clic aunque se agoten las camas")
	menu(game.toolbar.REALMS,KEY_B)
	game.zoom=game.target_zoom
	await snap("espera")
	print("BARRIO | errores ",errors)
	quit(1 if errors else 0)
