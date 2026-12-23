extends "res://tests/culture_scene.gd"

func _example():
	var path:="res://build/lab/barrios/batalla.bin"
	var item:Array=bytes_to_var(FileAccess.get_file_as_bytes(path))
	var sim:=States.restore(item[1])
	var view:=States.capture_view(game)
	view.settlement=item[0]
	game._generate(sim,view)
	game.saves.active_id=game.saves.store.new_id()
	game.saves.title="Batalla"
	game.visit_town(item[0])
	game.follow_party()
	game.zoom=game.target_zoom
	game._process(0.)
	menu(game.toolbar.SETTINGS,KEY_F5)
	check(game.saves.flush(),"Guardar batalla")
	var slot:=game.saves.active_id
	check(DirAccess.copy_absolute(game.save_folder+"/"+slot+"/manual.sav",ProjectSettings.globalize_path(game.saves.BATTLE))==OK,"Ejemplo de arqueros")

func _run():
	folder="res://build/lab/ejercito/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=192
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/arqueros-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game.paused=true
	game._process(0.)
	if "--example" in OS.get_cmdline_user_args(): _example()
	var previous:=game.saves.active_id
	menu(game.toolbar.SETTINGS,KEY_MINUS)
	game._process(0.)
	var net:=game.sim.routes
	if net.campaign.battle_at<0:
		check(false,"Abrir partida de batalla")
		quit(1)
		return
	check(game.paused and previous!=game.saves.active_id,"Copia en pausa")
	var tags:=game.guide.tags
	var fx:=game.camp.battle
	await snap("arqueros")
	var pair:=PackedInt32Array([net.origin,net.dest])
	check(tags.fighting==pair and tags.labels.has(net.dest) and tags.labels.has(net.origin),"Ambos contendientes visibles")
	check(not game.guide.routes_open and not game.guide.realms_open,"Nombres sin rutas")
	for tick in 80:
		game.sim.advance()
		game._process(0.)
		if not fx.arrows.is_empty(): break
	check(not fx.arrows.is_empty(),"Flecha visible")
	var old:=fx.arrows.duplicate(true)
	game._process(.25)
	check(fx.arrows==old,"Pausa del vuelo")
	var baseline:=States.restore(States.capture(game.sim))
	var flashes:={}
	for frame in net.campaign.BATTLE:
		if net.leg==net.BACK: break
		game.sim.advance()
		baseline.advance()
		game._process(0.)
		for id in fx.hits:
			check(game.sim.town.people[id].village in [net.dest,net.origin],"Objetivo de una facción en guerra")
			if fx.hits[id]<1.:
				flashes[id]=true
				check(game.camp.figures[id].material_override.get_shader_parameter("impact")>.8,"Rojo al recibir daño")
		for id in fx.hits:
			var projectile:=game.sim.town.people[id].service.reaction==net.campaign.Combat.PIERCE
			if projectile and not done.has("impacto"): await snap("impacto")
			if not projectile and not done.has("golpe"): await snap("golpe")
		match frame:
			1: await snap("vuelo")
			10:
				await snap("espada")
				game.zoom=69.
				game.target_zoom=69.
				game._process(0.)
				check(fx.hits.is_empty() and fx.arrows.is_empty(),"Vista lejana")
				game.target_zoom=9.
				game.zoom=9.
				game._process(0.)
			19:
				game.show_routes(true)
				game.zoom=game.target_zoom
				await snap("disputa")
				check(tags.labels.size()==net.realms.seats.size() and tags.fighting==pair,"Nombres y espadas en Reinos")
				game.show_routes()
				game.zoom=game.target_zoom
				await snap("rutas")
				var center:=game.focus
				var angle:=game.yaw
				var distance:=game.zoom
				click(game.guide.route_panel.close.get_center())
				menu(game.toolbar.REALMS,KEY_F4)
				check(not game.guide.routes_open and not game.guide.camp_open,"Cerrar rutas desde el menú")
				# Compare both overlays from the same framing.
				game.focus=center
				game.yaw=angle
				game.zoom=distance
				game.target_zoom=distance
				await snap("nombres")
				check(tags.labels.size()==net.towns.size() and tags.fighting==pair,"Nombres sin activar rutas")
				for a in tags.labels:
					for b in tags.labels:
						if a!=b: check(not tags.labels[a].intersects(tags.labels[b]),"Separación de etiquetas")
	check(var_to_bytes(States.capture(baseline))==var_to_bytes(States.capture(game.sim)),"Resultado sin cambios")
	await snap("tregua")
	check(net.leg==net.BACK and tags.fighting.is_empty() and fx.hits.is_empty() and fx.arrows.is_empty(),"Sin ataques ni espadas tras la resolución")
	for figure in game.camp.figures.values():
		check(not figure.material_override.get_shader_parameter("impact"),"Sin destellos residuales")
	print("Personas alcanzadas ",flashes.size()," · ",net.campaign.last_result)
	check(done.has("impacto") and done.has("golpe"),"Daño de proyectil y contacto")
	check(flashes.size()>=4,"Varios objetivos")
	print("ESCENA DE BATALLA | errores ",errors)
	quit(1 if errors else 0)
