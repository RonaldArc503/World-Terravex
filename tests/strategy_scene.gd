extends "res://tests/realm_scene.gd"

func option(label:String):
	menu(game.toolbar.REALMS,label)

func _run():
	folder="res://docs/pruebas/estrategia/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/estrategia-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var source:="res://build/lab/estrategia/Combate.bin"
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes(source)))
	if not sim:
		quit(1)
		return
	var n:=sim.routes
	var s=n.strategy
	# The coordinated assault fixture now starts with both houses sworn to Olmeda.
	# Release their columns before testing a separate war between them.
	for house in [0,3]:
		if n.realms.seats[house].capital!=house:
			s._release_oaths(n,[house])
			n.campaign._breakaway(n.realms,house,sim.town.family.clock)
			s._realign(n,[house])
	var id:int=s.declare(n,0,3,"Disputa por los pasos")
	check(id>0 and s.mobilize(n,0,3,3),"Dos guerras")
	var t:=n.towns[1]
	t.damage.strike(t,Vector2i(t.Damage.HOUSE,t.lodge),56,true)
	Town.Evac.rehouse(n,t)
	for i in 46: sim.advance()
	game._generate(sim,States.capture_view(game))
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Los pasos del río"
	game.follow=-1
	game.camp_view=false
	game.zoom=24.
	game.target_zoom=24.
	game.focus=t.huts[t.lodge].base+Vector3.UP
	game.guide.clear()
	game.guide.camp_open=false
	game.paused=true
	var tick:=sim.tick
	await snap("asedio")
	click(game.toolbar.headers[game.toolbar.REALMS].get_center())
	await snap("reinos")
	click(game.toolbar.items.wars.get_center())
	await snap("guerras")
	var panel:=game.guide.strategy_panel
	var state:=States.capture_view(game)
	check(States.valid_view(state,game.sim) and state.get("strategy_ui",[""])[0]=="wars","Panel persistente")
	check(panel.count==2 and panel.tab=="wars","Panel de dos guerras")
	click(panel.origin+Vector2(278,54))
	await snap("segundo-frente")
	check(panel.cursor==1,"Segunda guerra")
	click(panel.origin+Vector2(120,20))
	await snap("diplomacia")
	check(panel.tab=="relations","Diplomacia")
	click(panel.origin+Vector2(280,19))
	for key in ["land","enemies","disputed","columns","wars_map","allies"]: option(key)
	game.zoom=118.
	game.target_zoom=118.
	game.focus=Vector3.ZERO
	await snap("mapa")
	check(game.guide.show_land and not game.guide.routes_open,"Capas sin rutas")
	check(sim.tick==tick,"Pausa")
	for key in ["enemies","disputed","columns","wars_map","allies"]: option(key)
	option("wars")
	await snap("lista")
	for rect:Rect2 in panel.buttons:
		var action:Array=panel.buttons[rect]
		if not action.is_empty() and action[0]=="unit":
			click(rect.get_center())
			break
	check(game.follow>=game.population,"Localizar una columna")
	game.zoom=game.target_zoom
	await snap("columna")
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardado con dos guerras")
	if "--example" in OS.get_cmdline_user_args():
		var manual:=game.save_folder+"/"+game.saves.active_id+"/manual.sav"
		check(DirAccess.copy_absolute(manual,ProjectSettings.globalize_path("res://examples/estrategia.sav"))==OK,"Ejemplo reproducible")
	var data:=States.capture(sim)
	var copy:=States.restore(data)
	check(copy!=null and copy.routes.strategy.wars.size()==2,"Restauración de dos guerras")
	var local=game.camps[1]
	var mesh=local.meshes[t.lodge].mesh
	var w:Dictionary=s.wars[1]
	var houses:=t.huts.size()
	game.follow=-1
	game.guide.clear()
	game.guide.camp_open=false
	game.focus=t.huts[t.lodge].base+Vector3.UP
	game.zoom=27.
	game.target_zoom=27.
	await snap("antes-bandera")
	s.transfer(n,w,1,2)
	await snap("despues-bandera")
	check(t.huts.size()==houses and mesh==local.meshes[t.lodge].mesh and local.meshes[t.lodge].get_instance_shader_parameter("banner")==n.territory.colors[2],"Cambio de material sin sustituir la malla")
	option("wars")
	await snap("paz-parcial")
	click(panel.origin+Vector2(224,18))
	await snap("cronica")
	check(panel.history and panel.count==1,"Archivo independiente")
	if "--example" not in OS.get_cmdline_user_args():
		menu(game.toolbar.SETTINGS,KEY_F13)
		check(game.sim.routes.strategy.wars.size()==2 and game.paused,"Ejemplo accesible desde Configuración")
		await snap("dos-guerras")
	print("ESCENA ESTRATÉGICA | errores ",errors)
	quit(int(errors>0))
