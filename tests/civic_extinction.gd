extends "res://tests/route_scene.gd"

const Store=preload("res://persistence/save_store.gd")

func _run():
	var snapshot:Dictionary=Store._read("res://examples/culturas.sav",true).snapshot
	var sim:=States.restore(snapshot.world)
	if not sim or sim.routes.towns.size()<2:
		push_error("Se requiere el ejemplo de culturas con dos aldeas")
		quit(2)
		return
	game=Scene.new()
	game.options.size=144
	root.add_child(game)
	game.set_process(false)
	game._generate(sim,snapshot.view)
	game.paused=true
	game.follow=-1
	game.zoom=38.
	game.target_zoom=38.
	var g:=game.guide
	g.clear()
	g.show_land=true
	g.show_names=true
	game._process(0.)
	var tested_bridge:=false
	for local in game.camps:
		if local!=game.camp and not local.bridge: continue
		var t:=local.town
		var id:=t.number
		var point:=t.site.store
		var pixel:=point-sim.nav.area.position
		var lot:=t.huts[0].origin+Vector2i.ONE*sim.map.extent
		var mesh:=local.meshes[0].mesh
		var bridge:=local.bridge
		var other:=game.camps[1 if id==0 else 0]
		check(local.meshes[0].visible and not local.deserted,"La aldea empieza habitada")
		check(game.political_view.image.get_pixelv(pixel).a>0.,"La plaza tiene territorio")
		game.inspect_house(id)
		for resident in t.living.duplicate(): t.retire(resident)
		game._process(0.)
		check(local.deserted and not local.basket.visible,"Desaparecen los elementos de la plaza")
		check(not g.realms_open and g.town!=t,"Se cierra el censo de la aldea vacía")
		for group in local._structures():
			for node in group:
				if node and node!=bridge: check(not node.visible,"Sin estructuras fantasma "+str(node.name))
		check(local.paths.get_pixelv(lot).g<.5,"Sin huella de casa")
		check(other.meshes[0].visible and game.camp.visible,"La otra aldea conserva sus estructuras")
		check(g.tags.caption(sim.routes,id).is_empty(),"Se oculta el nombre")
		check(game.political_view.image.get_pixelv(pixel).a==0.,"Se retira el territorio visual sin esperar al siguiente ciclo")
		game.atlas.open(sim,game.focus)
		check(game.atlas._realm(point)==-1,"El atlas no muestra el título abandonado")
		game.atlas.close()
		if bridge:
			tested_bridge=true
			check(bridge.visible and bridge.mesh!=null,"El puente fluvial sigue en pie")
		local.set_far(true)
		local.sync(0.,Vector3.RIGHT)
		check(not local.meshes[0].visible,"La vista lejana tampoco dibuja ruinas intactas")
		local.set_far(false)
		check(sim.place(sim.HUMAN,point),"El jugador puede volver a poblar el mismo lugar")
		game._process(0.)
		check(not local.deserted and local.meshes[0].visible and local.meshes[0].mesh==mesh,"Reocupación sin reconstruir la casa")
		check(local.paths.get_pixelv(lot).g>=.5 and game.political_view.image.get_pixelv(pixel).a>0.,"Recuperación de parcela y territorio")
	check(tested_bridge,"Se comprobó un puente")
	print("EXTINCIÓN VISUAL · errores ",errors)
	quit(int(errors>0))
