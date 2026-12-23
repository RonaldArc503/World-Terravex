extends "res://tests/strategy_scene.gd"
const Contact=preload("res://simulation/skirmish.gd")
const Setup=preload("res://tests/strategic_war.gd")
func _run():
	folder="res://build/lab/1647/"
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path(folder+"mapa"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	var setup:=Setup.new()
	var sim:=setup.region()
	setup.free()
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	r._change(r.pair(0,2),sim.town.family.clock,60,"pacto")
	r._change(r.pair(0,3),sim.town.family.clock,-33,"rival")
	game._generate(sim,States.capture_view(game))
	game.follow=-1
	game.camp_view=false
	game.focus=Vector3.ZERO
	game.zoom=170.
	game.target_zoom=170.
	var g:=game.guide
	var panel:=g.strategy_panel
	g.clear()
	g.camp_open=false
	game._process(0.)
	var colors:=n.territory.colors.duplicate()
	var id:=s.declare(n,0,1,"Prueba de frontera")
	check(id>0 and s.mobilize(n,0,1,2),"Ejército real")
	await snap("declaracion")
	check(panel.announcements.has(0) and panel.announcements.has(1),"Aviso de declaración")
	option("allies")
	await snap("elegir")
	click(g.tags.labels[0].get_center())
	check(panel.selected==0,"Selección por nombre")
	for step in 6:
		game._process(.5)
		check(is_equal_approx(panel.pulse(),1. if step%2==0 else 0.),"Pulso "+str(step))
	await snap("aliados")
	check(panel.palette.colors[0]==panel.palette.SKY and panel.palette.colors[2]==panel.palette.SKY and panel.palette.contacts.size()==1,"Solo alianza directa")
	check(panel.palette.colors[1]!=panel.palette.SKY and panel.palette.colors[3]!=panel.palette.SKY and panel.pulse()==0.,"Neutrales y fin de pulsos")
	click(g.tags.labels[3].get_center())
	check("Sin aliados" in panel.lines,"Sin aliados")
	var t:=n.towns[0]
	var point:=g.camera.unproject_position(t.point(t.site.store))
	click(point)
	check(panel.selected==0,"Selección territorial")
	option("enemies")
	await snap("enemigos")
	check(panel.palette.colors[1]==panel.palette.FOE and panel.palette.colors[3]!=panel.palette.FOE and panel.palette.contacts.size()==1,"Solo guerra activa")
	check(g.tags.fighting.size()==2 and 0 in g.tags.fighting and 1 in g.tags.fighting,"Solo dos beligerantes")
	option("enemies")
	game._process(.1)
	check(n.territory.colors==colors and game.political_view.colors==colors,"Restauración de colores")
	# Hold the other powers neutral while testing the fate of this column.
	r._change(r.pair(0,2),sim.town.family.clock,-60,"fin del pacto")
	r._change(r.pair(0,3),sim.town.family.clock,33,"normalización")
	var attackers:Array=s.fronts[0].party.duplicate()
	option("columns")
	await snap("tropas")
	var m:=panel.troops
	print("Marcadores ",m.groups.size()," · visibles ",m.boxes.size()," · soldados ",m.total)
	check(m.groups.size()>=5 and not m.boxes.is_empty(),"Guardias locales y columna")
	var start:=m.total
	var first:Vector3=Vector3.ZERO
	for group in m.groups.values():
		if group.role=="party": first=group.at
	for tick in 600:
		sim.advance()
		if s.fronts.size() and s.fronts[0].phase==s.MARCH and sim.tick-s.fronts[0].since>=75: break
	game.zoom=63.
	game.target_zoom=63.
	game.focus=first
	await snap("marcha")
	var moved:=0.
	for group in m.groups.values():
		if group.role=="party": moved=first.distance_to(group.at)
	check(moved>1.,"Marcador en marcha")
	for tick in 600:
		sim.advance()
		if s.fronts.size() and s.fronts[0].battle_at>=0: break
	game.focus=n.towns[1].point(n.towns[1].site.store)
	game.zoom=24.
	game.target_zoom=24.
	await snap("choque")
	if m.boxes.size():
		click(m.boxes.keys()[0].get_center())
		await snap("grupo")
	check(not m.details.is_empty(),"Estadísticas por clic")
	var initial:=t.tech.fallen.size()
	var changed:=false
	var gone:=false
	var impact:=false
	for tick in 1300:
		var hp:={}
		if not impact:
			for who in s.deployed: hp[who]=t.people[who].service.health
		sim.advance()
		if not impact:
			for who in s.deployed:
				var action:=t.people[who].service
				var target:=action.target
				if not hp.has(target) or action.style>=Contact.BOW or t.tick-action.strike!=Contact.CONTACT[action.style]: continue
				var victim:=t.people[target]
				if not victim.alive or victim.service.hit!=t.tick or victim.service.health>=hp[target] or victim.service.reaction!=Contact.HURT: continue
				game.focus=victim.service.position
				await snap("impacto")
				var battle:=game.camp.battle
				impact=battle.hits.has(target) and who in battle.fighters and target in battle.fighters
				print("Contacto en ",t.tick," · ",who," golpea a ",target," · salud ",hp[target]," → ",victim.service.health," · destello ",impact)
				if impact: break
		if t.tech.fallen.size()>initial:
			m.refresh(n)
			var count:=0
			for j in r.seats.size(): count+=n.census(j).own_army
			check(m.total==count,"Total vivo tras baja")
			changed=true
			initial=t.tech.fallen.size()
		if attackers.all(func(who): return not t.people[who].alive):
			m.refresh(n)
			gone=not m.groups.values().any(func(row): return row.ids.any(func(who): return who in attackers))
			break
	print("Movimiento ",moved," m · soldados ",start," → ",m.total," · eliminado ",gone)
	check(impact,"El contacto, la pérdida de salud y el efecto visual coinciden")
	check(changed and gone,"Se retira el marcador destruido")
	for pair in s.enemies.keys(): s.peace(n,pair.x,pair.y)
	option("columns")
	await snap("paz")
	check(panel.truces.has(0) and g.tags.fighting.is_empty() and s.relation(n,0,1)!="Alianza","Paz sin alianza")
	option("journal")
	await snap("anales")
	check(panel.tab=="journal" and panel.rows.size()>0,"Anales visibles")
	var recent:String=panel.rows[0][0]
	click(panel.origin+Vector2(245,357))
	await snap("pagina")
	check(panel.page==1 and not panel.rows.is_empty() and panel.rows[0][0]!=recent,"Historial paginado")
	menu(game.toolbar.REALMS,KEY_L)
	await snap("familias")
	check(panel.tab=="" and game.guide.family_open and game.guide.family_town==game.guide.town and game.guide.family_counts.w==game.guide.town.family.pending_births(game.guide.town),"Resumen familiar")
	print("MAPA | errores ",errors)
	# Let the audio server release the last menu click before removing its bus.
	game.soundscape.reset()
	await create_timer(.15).timeout
	game.queue_free()
	await process_frame
	quit(int(errors>0))
