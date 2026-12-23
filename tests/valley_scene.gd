extends "res://tests/houses_scene.gd"

const Pioneer=preload("res://tests/pioneers.gd")
const Wild=preload("res://tests/wilderness.gd")
const Store=preload("res://persistence/save_store.gd")

func _load(sim:States.Sim):
	game._generate(sim,States.capture_view(game))
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.show_names=true
	game.hint=0.
	game.paused=true
	game.hour=0.
	game._light()

func _run():
	folder="res://docs/pruebas/1651/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/1651/ui")
	root.add_child(game)
	game.set_process(false)
	var sim:=States.restore(Store._read("res://examples/estrategia.sav",true).snapshot.world)
	for j in 12:
		var placed:=false
		for inland in [true,false]:
			for bank in [false,true]:
				var c:=Pioneer.far_cell(sim,bank,inland)
				if c!=Town.Site.NONE and sim.place(sim.HUMAN,c):
					placed=true
					break
			if placed: break
		if not placed: break
	_load(sim)
	var g:=game.guide
	g.show_land=true
	g.show_boundaries=true
	g.strategy_panel.layers.columns=true
	_zoom(Vector3.ZERO,sim.map.extent*2.65)
	await snap("mapa")
	_tags("Vista de mundo")
	var troops:=g.strategy_panel.troops
	check(g.tags.dense and g.tags.anchors.size()>=6,"Vista congestionada")
	for i in g.tags.labels:
		check(g.tags.labels[i].get_center().distance_to(g.tags.anchors[i])<44.,"Nombre junto al territorio")
	for box in troops.boxes:
		for other in g.tags.labels.values(): check(not box.intersects(other),"Bandera separada de cada reino")
		for other in troops.boxes:
			if other!=box: check(not box.intersects(other),"Banderas separadas")
	print("Capitales ",g.tags.anchors.size()," · nombres ",g.tags.captions.size()," · banderas ",troops.boxes.size())
	sim=States.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/1651/estates.bin")))
	if not sim:
		push_error("Ejecuta tests/estates.gd")
		quit(1)
		return
	_load(sim)
	g.show_land=false
	g.show_boundaries=false
	g.strategy_panel.layers.columns=false
	var t:=sim.town
	var origin:=t.point(t.site.store)
	_zoom(origin,15.)
	await snap("calles")
	var p:=t.living[0]
	for resident in t.living:
		if resident.age>=18 and not resident.service.unit and resident.task not in [Town.TRAIN,Town.MEET,Town.MARCH]:
			p=resident
			break
	var costumes:={}
	for era in 4: costumes[game.camp.art.sprite(p,t.tick,false,0,era).get_rid()]=true
	check(costumes.size()==4,"Vestimenta por época")
	menu(game.toolbar.REALMS,KEY_COMMA)
	for i in [3,4]:
		var landmark:String=t.mill.LANDMARKS[i]
		for j in 5: game._process(.25)
		await process_frame
		check(g.realm_panel.buttons.has(landmark),"Botón "+landmark)
		if g.realm_panel.buttons.has(landmark): click(g.realm_panel.buttons[landmark].get_center())
		for j in 8: game._process(.25)
		check(g.realm_panel.workshop_index==i,"Visita "+landmark)
		await snap(landmark)
	g.clear()
	_zoom(origin,12.)
	menu(game.toolbar.WORLD,KEY_N)
	await snap("noche")
	check(game.firelight.torches.visible and game.firelight.lights.size()>0 and game.firelight.lights.size()<=6,"Antorchas y luces compartidas")
	menu(game.toolbar.WORLD,KEY_N)
	var cell:=Wild.forest(sim)
	var tree:=sim.eco.trees[cell]
	_zoom(tree.point,12.)
	menu(game.toolbar.ARMS,KEY_F15)
	click(game.camera.unproject_position(tree.point+Vector3.UP*.6))
	check(sim.wild.fires.size()==1,"Encender desde Armas")
	for j in 70: sim.advance()
	await snap("incendio")
	var count:=sim.wild.fires.size()
	check(game.firelight.blaze.multimesh.instance_count>=count and count>=2,"Fuego en cadena visible")
	menu(game.toolbar.ARMS,KEY_F16)
	click(game.camera.unproject_position(tree.point+Vector3.UP*.6))
	check(sim.wild.fires.size()<count,"Apagar desde Armas")
	key(KEY_ESCAPE)
	check(g.fire_tool==0,"Cancelar la herramienta")
	print("VALLE | errores ",errors)
	quit(int(errors>0))
