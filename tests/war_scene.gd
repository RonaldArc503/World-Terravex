extends "res://tests/realm_scene.gd"

func creatures():
	var sim:=game.sim
	var bar:=game.toolbar
	var count:=sim.animals.size()
	var people:=sim.routes.total()
	var places:Array[Vector2]=[]
	var wet:=Vector2.ZERO
	for y in range(92,349,20):
		for x in range(95,690,26):
			var pt:=Vector2(x,y)
			var cell:=game.guide.ground_cell(pt)
			if not sim.nav.walkable(cell):
				wet=pt
				continue
			if not sim.can_place(sim.HUMAN,cell): continue
			if places.is_empty() or places[-1].distance_to(pt)>40: places.append(pt)
	check(places.size()>=12 and wet!=Vector2.ZERO,"Lugares de prueba")
	if places.size()<12: return
	click(bar.headers[bar.CREATURES].get_center())
	await snap("criaturas")
	check(bar.items.size()==7,"Siete opciones")
	for kind in sim.SPECIES.size():
		if kind>0: click(bar.headers[bar.CREATURES].get_center())
		click(bar.items[kind].get_center())
		var pos:=places[(kind+1)*places.size()/9]
		var expected:=game.guide.ground_cell(pos)
		click(pos)
		check(sim.animals.size()==count+kind+1 and sim.animals[-1].kind==kind and sim.animals[-1].cell==expected,"Una criatura por clic "+str(kind))
	var point:=places[places.size()/2]
	for n in 4: click(point)
	check(sim.animals.size()==count+10 and game.guide.placed==5,"Clic repetido")
	click(wet)
	check(sim.animals.size()==count+10,"Rechazo de terreno")
	var motion:=InputEventMouseMotion.new()
	motion.position=places[3]
	root.push_input(motion,true)
	await snap("colocar")
	check(game.forest.slots_fauna.size()==count+10 and game.population==count+10,"Lotes gráficos y contador")
	click(game.guide.placement_box().get_center())
	check(sim.animals.size()==count+10,"La barra no coloca fauna")
	click(game.guide.cancel_placement.get_center())
	check(game.guide.creature==-1,"Cancelar")
	menu(bar.CREATURES,sim.HUMAN)
	click(places[0])
	check(sim.routes.total()==people+1 and sim.town.people[-1].cell==game.guide.ground_cell(places[0]),"Recién llegado con identidad")
	key(KEY_ESCAPE)
	game._process(0.)
	check(game.camp.figures.size()==people+1,"Persona visible en pausa")
	var born:=0
	for t in sim.routes.towns: born+=t.family.births
	print("Después de los clics · fauna ",sim.animals.size()," · habitantes ",sim.routes.total()," · nacimientos ",born)
	var copy:=States.restore(States.capture(sim))
	check(copy!=null and var_to_bytes(States.capture(copy))==var_to_bytes(States.capture(sim)),"Guardar fauna y humano")
	if copy:
		for i in 250:
			sim.advance()
			copy.advance()
		check(var_to_bytes(States.capture(copy))==var_to_bytes(States.capture(sim)) and sim.routes.balanced(),"250 pasos posteriores")
	var births:=0
	for t in sim.routes.towns: births+=t.family.births
	print("Tras 250 pasos · fauna ",sim.animals.size()," · habitantes ",sim.routes.total()," · nuevos nacimientos ",births-born)

func _run():
	folder="res://docs/pruebas/guerras/"
	game=Scene.new()
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/guerras-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	menu(5,KEY_F7)
	game._process(0.)
	key(KEY_B)
	game.zoom=game.target_zoom
	game._process(0.)
	await creatures()
	var creatures_saved:=var_to_bytes(States.capture(game.sim))
	var old:=game.saves.active_id
	var sample:="res://build/lab/campana.bin"
	var sim:=States.restore(bytes_to_var(FileAccess.get_file_as_bytes(sample)))
	var r:=sim.routes
	var second:="res://build/lab/segunda.bin"
	if FileAccess.file_exists(second) and "--review" in OS.get_cmdline_user_args():
		sim=States.restore(bytes_to_var(FileAccess.get_file_as_bytes(second)))
		r=sim.routes
	else:
		while sim.tick<54000:
			sim.advance()
			if r.mode==r.WAR and r.campaign.wars==2 and r.leg==r.OUT:
				var leader:=sim.town.people[r.party[0]]
				if leader.waypoint>=leader.path.size()/2: break
		var cache:=FileAccess.open(second,FileAccess.WRITE)
		cache.store_buffer(var_to_bytes(States.capture(sim)))
		cache.close()
	check(r.mode==r.WAR and r.leg==r.OUT,"Campaña real")
	if r.mode!=r.WAR:
		quit(1)
		return
	check(game.saves.checkpoint(),"Conservar criaturas")
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Guerra"
	game._generate(sim,States.capture_view(game))
	game.visit_town(r.origin)
	click(game.toolbar.headers[2].get_center())
	game.zoom=game.target_zoom
	await snap("gobierno")
	var panel:=game.guide.realm_panel
	click(panel.buttons.military.get_center())
	await snap("campana")
	check(panel.military,"Panel militar")
	var data:=var_to_bytes([States.capture(sim),States.capture_view(game)])
	menu(5,KEY_F5)
	check(game.saves.flush(),"Guardar la marcha")
	var id:=game.saves.active_id
	if "--example" in OS.get_cmdline_user_args():
		var from:=game.save_folder+"/"+id+"/manual.sav"
		check(DirAccess.copy_absolute(from,ProjectSettings.globalize_path("res://examples/guerra.sav"))==OK,"Muestra")
	click(panel.buttons.territory.get_center())
	await snap("antes")
	click(game.atlas.origin+Vector2(602,27))
	click(panel.buttons.follow.get_center())
	check(game.follow==game.population+r.party[0],"Seguir ejército")
	game.zoom=game.target_zoom
	await snap("marcha")
	for step in 1800:
		sim.advance()
		if r.campaign.battle_at>=0 and sim.tick-r.campaign.battle_at==48: break
	check(r.campaign.battle_at>=0,"Enfrentamiento")
	await snap("batalla")
	for step in 150:
		sim.advance()
		if r.leg==r.BACK: break
	check(r.campaign.conquests>0 and r.realms.seats[r.dest].capital==r.origin,"Cambio de control")
	print(r.campaign.last_result," en ",sim.tick)
	click(game.toolbar.headers[2].get_center())
	game.zoom=game.target_zoom
	await snap("conquista")
	click(panel.buttons.territory.get_center())
	await snap("despues")
	click(game.atlas.origin+Vector2(602,27))
	check(game.saves.load_slot(id,"manual"),"Volver a la marcha")
	await snap("restaurado")
	check(data==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Modelo y vista en disco")
	var a:=Image.load_from_file(folder+"campana.png")
	var b:=Image.load_from_file(folder+"restaurado.png")
	check(a.get_data()==b.get_data(),"Píxeles de la marcha")
	menu(5,KEY_F6)
	check(game.saves.active_id!=id and game.sim.routes.mode==r.WAR and panel.military,"Ejemplo jugable")
	check(game.saves.load_slot(old,"auto") and game.sim.animals.size()==70 and var_to_bytes(States.capture(game.sim))==creatures_saved,"Reabrir criaturas")
	print("ESCENA DE GUERRAS | errores ",errors)
	quit(1 if errors else 0)
