extends SceneTree
# Run with a window for the three visual checks or --headless for the simulation.
const Scene=preload("res://main.gd")
const States=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")

func _initialize():
	call_deferred("_run")

func digest(bytes:PackedByteArray) -> String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

func layer(game:Scene,k:int) -> String:
	var atlas:=game.atlas
	atlas._layer(k)
	for n in 1000:
		if atlas.layers.has(k): break
		atlas.pump()
	if not atlas.layers.has(k): return ""
	return digest(atlas.layers[k].get_image().get_data())

func _run():
	var path:="res://examples/batalla.sav"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture="): path=arg.trim_prefix("--fixture=")
	var item:=Store._read(path,true)
	if not item.has("snapshot"):
		quit(1)
		return
	var sim:=States.restore(item.snapshot.world)
	if not sim or not States.valid_view(item.snapshot.view,sim):
		quit(1)
		return
	var game:=Scene.new()
	game.options.size=192
	root.add_child(game)
	game.set_process(false)
	game._generate(sim,item.snapshot.view)
	game.hint=0.
	game.stats=false
	game.paused=true
	game.follow=-1
	game.camp_view=false
	var village=sim.routes.towns[0]
	for t in sim.routes.towns:
		if t.living.size()>village.living.size(): village=t
	print("Inicio ",sim.tick," habitantes ",sim.routes.total()," arboles ",sim.eco.trees.size())
	var ok:=true
	var initial:=""
	if DisplayServer.get_name()!="headless":
		for i in 3:
			game.focus=village.center() if i!=1 else sim.routes.towns[0].center()
			game.yaw=[.62,2.85,.62][i]
			game.zoom=[22.,38.,22.][i]
			game.target_zoom=game.zoom
			game._process(0.)
			for n in 4: await RenderingServer.frame_post_draw
			var frame:=digest(root.get_texture().get_image().get_data())
			print("Imagen ",i," ",frame)
			if i==0: initial=frame
			if i==2: ok=ok and initial==frame
		game.zoom=96.
		game.target_zoom=96.
		game._process(0.)
		for n in 3: await RenderingServer.frame_post_draw
		game.zoom=22.
		game.target_zoom=22.
		game._process(0.)
		for n in 4: await RenderingServer.frame_post_draw
		var close_again:=digest(root.get_texture().get_image().get_data())
		ok=ok and initial==close_again
		print("Regreso del panorama ",close_again)
	var atlas:=game.atlas
	atlas.open(sim,game.focus)
	atlas._layer(8)
	atlas.pump()
	atlas.close()
	atlas.open(sim,game.focus)
	for k in 9:
		var pixels:=layer(game,k)
		print("Capa ",k," ",pixels)
		ok=ok and not pixels.is_empty()
	var cached:Texture2D=atlas.layers[1]
	atlas.close()
	var base:=digest(var_to_bytes(States.capture(sim)))
	var batch:=States.ForestCapture.new()
	var snapshot:=States.capture(sim,batch)
	var finished:=false
	for i in 1200:
		sim.advance()
		if not finished and batch.step(Time.get_ticks_usec()+500):
			finished=true
			var exact:=base==digest(var_to_bytes(snapshot))
			print("Captura repartida tras ",i+1," pasos, identidad exacta ",exact)
			ok=ok and exact and not sim.eco.freezing
		if i%200==199:
			ok=ok and sim.routes.balanced()
			print("Paso ",i+1," ",digest(var_to_bytes(States.capture(sim)))," balance ",sim.routes.balanced())
	atlas.open(sim,game.focus)
	ok=ok and finished and atlas.layers[1]==cached
	var refreshed:={}
	for k in [7,8]:
		refreshed[k]=layer(game,k)
		print("Cambio ",k," ",refreshed[k])
	atlas.reset()
	atlas.open(sim,game.focus)
	for k in [7,8]:
		var full:=layer(game,k)
		ok=ok and not full.is_empty() and refreshed[k]==full
	print("Comparacion de estado, imagen y capas ",ok)
	quit(0 if ok else 1)
