extends "res://tests/toolbar_scene.gd"

# In-memory staging for the four eras. The control shots use the unmodified
# saved town, including its foot traffic and completed public works.
func _run():
	var args:=OS.get_cmdline_user_args()
	var mode:="final" if args.is_empty() else args[0]
	folder="res://build/lab/adoquin/"+mode+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"perfil")
	root.add_child(game)
	game.set_process(false)
	for name in ["molinos","barrios","asedio","estrategia","casas","navegacion"]:
		if args.size()>1 and name not in args: continue
		var world:Dictionary=Store._read("res://examples/"+name+".sav",true).snapshot.world
		var sim:=States.restore(world)
		var t:=sim.town
		var roads:=t.nav.paved.duplicate()
		var steps:=t.steps.duplicate()
		_place(sim,t)
		await shot(name)
		game.zoom=39.
		game.target_zoom=game.zoom
		await shot(name+"-barrio")
		if name=="asedio":
			game.zoom=103.
			game.target_zoom=game.zoom
			await shot("reinos")
		if name=="molinos":
			game.zoom=11.
			game.target_zoom=game.zoom
			await shot("detalle")
		check(sim.routes.balanced(),"Balance "+name)
		check(t.nav.paved==roads and t.steps==steps,"Se mantienen las obras y las pisadas")
		if mode!="antes": _check_lots(sim)
		if name!="molinos" or mode=="antes": continue
		var staged:=States.restore(world)
		var local:=staged.town
		var tech:=local.tech
		tech.progress.fill(0)
		_place(staged,local)
		var previous:=-1
		for stage in [0,100,150,200,250,300]:
			tech.progress[tech.FLINT]=mini(stage,100)
			tech.progress[tech.LAMELLAR]=clampi(stage-100,0,100)
			tech.progress[tech.DRILL]=maxi(stage-200,0)
			local.tick+=1
			game.paused_camps.clear()
			check(tech.era()==stage/100,"Era "+str(stage))
			if stage%100==0: await shot("era-"+str(tech.era()))
			else: await frame()
			var paved:=0
			for c in game.camp.ground_cover.finish:
				var pixel:=game.camp.paths.get_pixelv(c+Vector2i.ONE*staged.map.extent)
				if pixel.b>.46: paved+=1
			print(tech.ERAS[tech.era()]," · avance ",stage," · piedra ",paved)
			check(paved>previous and (stage>0 or paved==0),"El empedrado se extiende con la investigación")
			previous=paved
	print("SUELO DE ALDEAS · errores ",errors)
	quit(int(errors>0))

func _check_lots(sim:States.Sim):
	var offset:=Vector2i.ONE*sim.map.extent
	for t in sim.routes.towns:
		var cover=game.camps[t.number].ground_cover
		check(cover.progress/100==t.tech.era(),"Tecnología independiente de la aldea "+str(t.number))
		for f in t.fields:
			if t.damage.leveled(Town.Damage.CROP,t.fields.find(f)): continue
			var center:=game.camp.paths.get_pixelv(f.origin+offset+Vector2i(1,1))
			check(center.g>.5 and center.b==0.,"Cultivo sin adoquines")
		for h in t.huts:
			var entry:=game.camp.paths.get_pixelv(h.door+offset)
			check(entry.g>.39 or entry.a>0.,"Césped en el entorno de la vivienda")
	for c in sim.nav.paved:
		check(game.camp.paths.get_pixelv(c+offset).b>.99,"Camino entre aldeas conservado")

func _place(sim:States.Sim,t:Town):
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
	game.focus=t.point(t.site.store)+Vector3.UP*.8
	game.yaw=.35
	game.zoom=19.
	game.target_zoom=game.zoom
