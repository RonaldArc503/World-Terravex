extends "res://tests/toolbar_scene.gd"

func _roundtrip(label:String):
	var sim:=game.sim
	var saved:=States.restore(States.capture(sim),sim.map)
	check(saved!=null and saved.routes.total()==sim.routes.total() and saved.routes.balanced() and States.valid_view(States.capture_view(game),saved),label)
	print(label," · ",sim.routes.total()," personas, carga ",saved!=null)

func _run():
	folder="res://build/lab/barra/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"vacio-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	game.hint=0.
	var sim:=game.sim
	var g:=game.guide
	for i in 64: sim.advance()
	for i in 4: await frame(.033)
	check(not sim.town and sim.routes.towns.is_empty() and not game.has_camp() and g.tags.labels.is_empty(),"Nuevo mundo sin fundadores")
	_roundtrip("Sin habitantes")
	var first_id:=game.saves.active_id
	check(game.saves.checkpoint(),"Guardar en disco el valle vacío")
	await shot("inicio-vacio")
	var c:=Vector2i.ZERO
	for at in sim.nav.area.get_area():
		var cell:=sim.nav.area.position+Vector2i(at%sim.nav.area.size.x,at/sim.nav.area.size.x)
		if cell.length()<33. and sim.can_place(sim.HUMAN,cell) and sim.map.distance_to_bank(cell.x,cell.y)>6. and sim.nav.grade_at[at]<.1:
			c=cell
			break
	game.focus=Vector3(c.x,sim.nav.heights[sim.nav.index(c)],c.y)
	game.zoom=25.
	game.target_zoom=25.
	await frame(.03)
	menu(game.toolbar.CREATURES,sim.HUMAN)
	var pt:=game.camera.unproject_position(game.focus)
	hover(pt)
	click(pt)
	for i in 4: await frame(.033)
	check(sim.routes.total()==1 and g.tags.labels.has(0) and game.camp.town==sim.town and game.has_camp(),"Primer habitante por menú")
	if not sim.town:
		print(g.message," · ",c)
		quit(1)
		return
	_roundtrip("Primer humano")
	await shot("aldea-inicial")
	for i in 5: click(pt)
	key(KEY_ESCAPE)
	for i in 20: sim.advance()
	for i in 4: await frame(.033)
	check(sim.routes.total()==6,"Un humano por clic")
	_roundtrip("Aldea manual")
	game.zoom=60.
	game.target_zoom=60.
	game.toggle_politics("land")
	await frame(.03)
	print("Antes ",g.tags.captions)
	check(g.tags.labels.has(0),"Reino poblado")
	game.atlas.open(sim,game.focus)
	check(game.atlas._realm(c)==0,"Dominio en el Atlas")
	game.atlas.close()
	sim.powers.cast(sim,5,c)
	for i in 103: await frame(.1)
	print("Después ",g.tags.captions)
	check(not game.has_camp() and sim.routes.total()==0 and not game.political_view.visible,"Extinción")
	for zoom in [10.,25.,60.,125.]:
		game.zoom=zoom
		game.target_zoom=zoom
		await frame(.033)
		check(g.tags.labels.is_empty() and g.tags.anchors.is_empty() and g.tags.captions.is_empty(),"Sin etiquetas a zoom "+str(zoom))
	await shot("sin-reino")
	game.atlas.open(sim,game.focus)
	game.atlas._layer(8)
	while game.atlas.image: game.atlas.pump()
	await frame(.033)
	check(game.atlas._realm(c)==-1,"Sin corona en el Atlas")
	await shot("atlas-sin-reino")
	game.atlas.close()
	_roundtrip("Tras extinción")
	check(game.saves.checkpoint() and game.saves.load_slot(first_id,"auto"),"Reabrir el valle despoblado")
	sim=game.sim
	await frame(.033)
	check(sim.routes.total()==0 and g.tags.labels.is_empty(),"Persistencia de la extinción")
	check(sim.place(sim.HUMAN,c),"Repoblar el lugar")
	for i in 3: await frame(.033)
	check(sim.routes.total()==1 and game.has_camp() and g.tags.labels.has(0),"Reaparece al repoblar")
	_roundtrip("Repoblación")
	check(game.saves.new_world("Valle sin fundadores",48135,game.options),"Nueva partida")
	for i in 3: await frame(.033)
	check(not game.sim.town and not game.has_camp() and g.tags.labels.is_empty(),"Segundo mundo vacío")
	_roundtrip("Nueva partida")
	var next_id:=game.saves.active_id
	check(game.saves.load_slot(first_id,"auto") and game.sim.routes.total()==1,"Reabrir el mundo repoblado")
	check(game.saves.load_slot(next_id,"auto") and not game.sim.town,"Reabrir un mundo sin fundar")
	check(game.saves.new_world("Nuevo valle",48136) and not game.sim.town,"Creación rápida sin fundadores")
	print("MUNDO VACÍO · errores ",errors)
	quit(int(errors>0))
