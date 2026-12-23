extends "res://tests/toolbar_scene.gd"

# Aim and fire at the same point through the real guide. A wide, unpopulated
# map leaves all sides of the ring visible and clear of the world boundary.
func _run():
	folder="res://build/lab/adoquin/zar/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"perfil")
	root.add_child(game)
	game.set_process(false)
	var map:=States.Basin.new(421,{"size":384,"layout":1,"rivers":1,"lakes":1,"plains":80,"rolling":20,"hills":0,"mountains":0})
	var sim:=States.Sim.new(map,12,false)
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.cycling=false
	game.hint=0.
	game.hour=.36
	game._light()
	var guide:=game.guide
	guide.clear()
	guide.camp_open=false
	guide.opened=false
	guide.show_names=false
	guide.timeout=0.
	# A lake connected to the river is its widest cross-section.
	var y:=0
	var widest:=0.
	for z in range(-86,87):
		var width:=map.shoreline(100.,z)-map.shoreline(-100.,z)
		if width>widest:
			widest=width
			y=z
	var x:=clampi(roundi(map.shoreline(-100.,y))-3,-86,86)
	game.focus=Vector3(x,map.height(x,y),y)
	game.yaw=.36
	game.zoom=224.
	game.target_zoom=game.zoom
	guide.pointer=root.get_visible_rect().size*.5
	guide.fire_tool=sim.powers.TSAR
	await shot("alcance")
	var hit:=guide.preview
	check(hit==Vector2i(x,y),"La guía apunta al lugar previsto")
	guide.fire_at(guide.pointer)
	guide.fire_tool=0
	var event:Dictionary=sim.powers.events[0]
	check(event.radius==77 and event.cell==hit,"La Zar usa el mismo centro y alcance al disparar")
	for i in range(1,112):
		await frame(.1)
		if i==60: await shot("onda")
	await shot("huella")
	var edge:=hit+Vector2i.RIGHT*77
	check(sim.eco.ash.has(edge) and not sim.eco.ash.has(edge+Vector2i.RIGHT),"El daño termina en 77")
	check(sim.powers.events.is_empty(),"Terminó la expansión")
	print("ZAR · blanco ",hit," · radio ",event.radius," · cráter ",map.craters.RADIUS," · afectadas ",sim.eco.ash.size()," · inundadas ",map.craters.flood.size()," · errores ",errors)
	quit(int(errors>0))
