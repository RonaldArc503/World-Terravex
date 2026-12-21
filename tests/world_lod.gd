extends SceneTree

const Scene=preload("res://main.gd")
const FOLDER:="res://build/lab/mundo/"
var game:Scene
var errors:=0

func _initialize():
	call_deferred("_run")

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func sample(label:String) -> Vector2i:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	check(image.save_png(ProjectSettings.globalize_path(FOLDER+label+".png"))==OK,label)
	var result:=Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	print("Zoom ",game.zoom," · ",result.x," llamadas · ",result.y," primitivas")
	return result

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	game=Scene.new()
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	game.hint=0.
	game.guide.camp_open=false
	game._process(0.)
	check(game.map.extent*2==384 and game.map.stride==385,"Mundo 384 × 384")
	check(game.sim.nav.windows.is_empty(),"Ventanas de rutas bajo demanda")
	await sample("cerca")
	var state:=var_to_bytes(Scene.States.capture(game.sim))
	game.focus=Vector3(game.map.center(0.),game.map.water(0.)+1.,0.)
	game.yaw=.35
	game.zoom=128.
	game.target_zoom=128.
	game._process(0.)
	check(game.forest.panorama.visible and game.terrain.panorama.visible and not game.sun.shadow_enabled,"Panorama activo")
	var reduced:=await sample("lejano")
	# Compare the exact same view and lighting. Draw the detailed meshes only
	# for this measurement, without advancing the world or moving the camera.
	game.terrain.set_zoom(32.)
	game.forest.set_zoom(32.)
	var detailed:=await sample("detalle")
	check(reduced.x>0 and reduced.x*2<detailed.x and reduced.y*2<detailed.y,"Menos llamadas y geometría")
	game._process(0.)
	game.zoom=15.
	game.target_zoom=15.
	game._process(0.)
	check(game.forest.detail.visible and game.terrain.detail.visible and game.sun.shadow_enabled,"Regreso al detalle")
	check(state==var_to_bytes(Scene.States.capture(game.sim)),"Mismo estado tras alternar detalle")
	await sample("rio")
	print("PANORAMA | errores ",errors)
	quit(1 if errors else 0)
