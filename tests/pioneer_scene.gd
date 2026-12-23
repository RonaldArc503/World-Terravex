extends "res://tests/culture_scene.gd"

const Pioneer=preload("res://tests/pioneers.gd")

func _look(c:Vector2i) -> Vector2:
	game.follow=-1
	game.camp_view=false
	game.zoom_point=false
	game.yaw=.66
	game.focus=game.sim.town.point(c)
	game.zoom=13.
	game.target_zoom=13.
	game._process(0.)
	return game.camera.unproject_position(game.focus)

func _run():
	folder="res://docs/pruebas/pioneros/"
	game=Scene.new()
	game.founders=true
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/pioneros-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var land:=Pioneer.far_cell(game.sim,false,true)
	var target:=_look(land)
	var g:=game.guide
	var bar:=game.toolbar
	menu(bar.CREATURES,game.sim.HUMAN)
	check(g.ground_cell(target)==land,"Terreno apuntado")
	click(target)
	game._process(0.)
	if game.sim.routes.towns.size()!=2:
		check(false,"Fundar desde el menú")
		quit(1)
		return
	var t:=g.town
	check(t.number==1 and t.living.size()==1 and g.placed==1,"Primer clic funda")
	check(g.creature==game.sim.HUMAN,"Se puede seguir colocando")
	for i in 7: click(target)
	game._process(0.)
	check(t.living.size()==8 and g.placed==8 and game.sim.routes.towns.size()==2,"Ocho clics, ocho habitantes")
	click(g.cancel_placement.get_center())
	game.visit_town(t.number)
	game.zoom=game.target_zoom
	await snap("fundacion")
	check(t.inland() and game.camps[1].spring!=null,"Agua de manantial para el interior")
	var seen:=false
	var start:=t.family.clock
	var founder:=t.living[0]
	var initial:=founder.age
	for step in 9000:
		game.sim.advance()
		if not seen:
			for p in t.living:
				if p.task==Town.REST and not p.walking() and not p.sheltered:
					seen=true
					var art:=game.camp.art
					check(art.sprite(p,t.tick)==art.portrait(p),"Descansa de pie")
					game.follow=game.population+p.id
					game.camp_view=false
					game.zoom=9.
					game.target_zoom=9.
					await snap("descanso")
					game.follow=-1
					break
	check(seen,"Descanso al aire libre")
	check(t.family.clock==start+9000 and founder.age==initial+6,"25 años del mundo y seis cumpleaños del fundador")
	print("Calendario ",(t.family.clock-start)/Town.Family.YEAR," años · edad ",initial," a ",founder.age," · avances ",t.tech.progress)
	game.visit_town(t.number)
	game.zoom=game.target_zoom
	await snap("independiente")
	check(t.completed>=2 and t.harvested>1 and Array(t.tech.progress).max()>0,"Desarrollo de la aldea")
	var slot:=game.saves.active_id
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardar")
	check(game.saves.load_slot(slot,"manual") and g.town.number==1 and g.town.pioneer,"Recuperar la aldea")
	game._process(0.)
	menu(game.toolbar.SETTINGS,KEY_MINUS)
	game._process(0.)
	var site:=Pioneer.far_cell(game.sim,false,true)
	target=_look(site)
	menu(bar.CREATURES,game.sim.HUMAN)
	click(target)
	game._process(0.)
	check(g.town.number==4,"Quinta aldea durante la campaña")
	game.command(KEY_ESCAPE)
	game.show_routes()
	game.zoom=game.target_zoom
	await snap("quinta")
	check(g.route_panel.cards.has(4) and g.route_panel.pages.has(0),"Paginación de aldeas")
	if g.route_panel.pages.has(0):
		click(g.route_panel.pages[0].get_center())
		await process_frame
		await process_frame
		check(g.route_panel.cards.has(0),"Volver a la primera aldea")
	game.show_routes(true)
	game.zoom=game.target_zoom
	await snap("concejo")
	check(g.realm_panel.buttons.has(4) and g.realm_panel.buttons.has("relations"),"Reinos con cinco aldeas")
	if g.realm_panel.buttons.has("relations"):
		click(g.realm_panel.buttons.relations.get_center())
		check(g.realm_panel.relations_page==1,"Más relaciones")
	game.open_port(4)
	game.zoom=game.target_zoom
	await snap("interior")
	check(g.harbor.buttons.has(4),"Visita fluvial")
	game.atlas.selected=8
	game.atlas.open(game.sim,game.focus)
	await snap("territorios")
	game.atlas.close()
	print("ESCENA DE PIONEROS | errores ",errors)
	quit(1 if errors else 0)
