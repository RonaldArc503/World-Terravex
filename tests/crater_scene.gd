extends "res://tests/toolbar_scene.gd"

# Record the real simulation in pause so the inrush can be examined separately
# from seasonal regrowth. Movie Maker and stills use the same impact clock.
func _run():
	var args:=OS.get_cmdline_user_args()
	var movie:="--movie" in args
	folder="res://build/lab/cuenca/vistas/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"perfil")
	root.add_child(game)
	game.set_process(false)
	for scenario in ["reino","rio","lago","seco","cauce"]:
		if args.size()>int(movie) and scenario not in args: continue
		var sim:States.Sim
		var hit:=Vector2i.ZERO
		if scenario in ["reino","rio","cauce"]:
			var file:="asedio" if scenario=="reino" else "molinos"
			sim=States.restore(Store._read("res://examples/"+file+".sav",true).snapshot.world)
			hit=sim.town.site.store
			if scenario=="cauce": hit.x=roundi(sim.map.center(hit.y))
		else:
			var map:=States.Basin.new(421,{"size":144,"layout":1,"rivers":0,"lakes":int(scenario=="lago"),"plains":100,"rolling":0,"hills":0,"mountains":0})
			sim=States.Sim.new(map,12,false)
			if scenario=="lago":
				var lake:=map.ponds[0]
				hit=Vector2i(roundi(lake.x+lake.z)+6,roundi(lake.y))
		_place(sim,hit,scenario)
		for i in (36 if movie else 5): await frame(1./30.)
		if not movie: await _photo(scenario,"antes")
		sim.powers.cast(sim,sim.powers.TSAR,hit)
		var event:Dictionary=sim.powers.events[0]
		var step:=1 if movie else 3
		for i in range(step,343,step):
			var sec:=float(i)/30.-2.1
			if movie and scenario=="reino":
				game.zoom=110.+49.*smoothstep(-.4,2.6,sec)-98.*smoothstep(4.25,8.4,sec)
				game.target_zoom=game.zoom
			await frame(float(step)/30.)
			if not movie and i in [108,138,168,204,246,330]:
				await _photo(scenario,str(i-63))
		var cuts=sim.map.craters
		print(scenario," · centro ",hit," · edificios ",event.counts.y," · casillas ",sim.eco.ash.size()," · inundadas ",cuts.flood.size())
		check(sim.powers.events.is_empty() and sim.routes.balanced(),"Secuencia terminada "+scenario)
		check((scenario=="seco")==cuts.flood.is_empty(),"Conexión con el agua "+scenario)
		if not movie:
			var copy:=States.restore(States.capture(sim),sim.map)
			check(copy!=null,"Restaurar "+scenario)
			if copy:
				_place(copy,hit,scenario)
				for i in 6: await frame(1./30.)
				await _photo(scenario,"recarga")
	print("RÍOS Y CRÁTERES · errores ",errors)
	quit(int(errors>0))

func _place(sim:States.Sim,hit:Vector2i,scenario:String):
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.cycling=false
	game.hint=0.
	game.hour=.36
	game._light()
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.guide.show_boundaries=false
	game.focus=Vector3(hit.x,2.5,hit.y)
	game.zoom=110. if scenario in ["reino","cauce"] else 55.
	game.target_zoom=game.zoom
	game.yaw=.32 if scenario!="lago" else -.29

func _photo(scenario:String,phase:String):
	var file:=folder+scenario+"-"+phase+".png"
	check(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))==OK,file)
