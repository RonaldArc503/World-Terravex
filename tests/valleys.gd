extends SceneTree
const Scene=preload("res://main.gd")
var game:Scene
func _initialize(): call_deferred("_run")

func snap(tag:String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://docs/pruebas/geografia/"+tag+".png"))
	print(tag," ",image.get_size())

func look(tag:String,x:float,z:float,span:float,angle:float):
	var m:=game.map
	game.focus=Vector3(x,m.height(x,z)+1.,z)
	game.camp_view=true
	game.zoom=span
	game.target_zoom=span
	game.yaw=angle
	game._process(0.)
	await snap(tag)

func _run():
	game=Scene.new()
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	var m:=game.map
	print("Semilla ",m.world_seed," caídas ",m.falls," lagos ",m.channels[0].lakes)
	var prefix:=str(m.world_seed)
	await snap(prefix+"-campamento")
	game.guide.camp_open=false
	await look(prefix+"-valle",0.,0.,(m.extent-15.)*.85,.34)
	if not m.falls.is_empty():
		var f:=m.falls[0]
		await look(prefix+"-cascada",m.center(f),f,19.,.51)
	if not m.channels[0].lakes.is_empty():
		var z:=m.channels[0].lakes[0]
		await look(prefix+"-lago",m.center(z),z,35.,.54)
	await look(prefix+"-pradera",m.grassland.x,m.grassland.y,41.,.4)
	var peak:=m.elevation.find(Array(m.elevation).max())
	await look(prefix+"-sierra",clampf(peak%m.stride-m.extent,-m.extent+43.,m.extent-43.),clampf(peak/m.stride-m.extent,-m.extent+40.,m.extent-40.),40.,.73)
	if m.world_seed==31415:
		for i in game.sim.animals.size():
			if game.sim.animals[i].kind==game.sim.DEER:
				game.follow=i
				game.zoom=6.5
				game.target_zoom=6.5
				game._process(0.)
				await snap("ciervo")
				break
	quit()
