extends "res://tests/toolbar_scene.gd"

const Pioneers=preload("res://tests/pioneers.gd")
const World=States.Sim

func _run():
	folder="res://build/lab/barra/"
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=World.new(World.Basin.new(31415,{"size":192}),60,true)
	var net:=sim.routes
	var s:=net.strategy
	for i in 3:
		var place:=sim.town.site.store if i==0 else Pioneers.far_cell(sim,false,i==2)
		for j in [128,27,16][i]:
			if not sim.place(World.HUMAN,place):
				check(false,"Crear aldea %d %d %s"%[i,j,str(place)])
				quit(1)
				return
	print(net.links," aldeas ",net.towns.map(func(t):return t.living.size()))
	game._generate(sim,States.capture_view(game))
	game._overview()
	game.zoom=game.target_zoom
	game.paused=true
	game.hint=0.
	game.hour=.36
	var g:=game.guide
	var bar:=game.toolbar
	g.show_land=true
	g.show_names=true
	menu(bar.SPEED,5)
	menu(bar.REALMS,"wars_map")
	menu(bar.REALMS,"columns")
	for j in [1,2]:
		menu(bar.REALMS,"incite")
		for z in 8: await frame(1./30.)
		print("etiquetas ",g.tags.labels)
		if not g.tags.labels.has(0) or not g.tags.labels.has(j):
			check(false,"Etiquetas")
			quit(1)
			return
		click(g.tags.labels[0].get_center())
		click(g.tags.labels[j].get_center())
	check(s.wars.size()==2 and g.speed==5,"Dos órdenes a ×5")
	print("Columnas iniciales ",s.fronts.map(func(f):return [f.origin,f.dest,f.party.size()]))
	check(States.restore(States.capture(sim))!=null,"Guardar en la fundación")
	var marched:={}
	var contact:={}
	var both:=false
	key(KEY_SPACE)
	for i in 1800:
		await frame(1./15.)
		var marching:=0
		for f in s.fronts:
			if f.origin!=0: continue
			if f.phase==s.MARCH:
				marched[f.dest]=sim.tick
				marching+=1
			if f.battle_at>=0: contact[f.dest]=true
		if marching==2 and not both and sim.tick>=110:
			both=true
			await shot("dos_ejercitos")
			check(States.restore(States.capture(sim))!=null,"Recarga marchas ×5")
		if s.wars.is_empty() or sim.tick>=3000: break
	print("Marcha ",marched," combate ",contact," tick ",sim.tick," conquistas ",net.campaign.conquests)
	for w in s.archive: print(w.name," ",w.result," ",w.captures," bajas ",w.losses)
	for e in s.chronicle: print(e)
	check(both and marched.size()==2,"Dos rutas a la vez")
	check(contact.size()==2,"Ambos ejércitos entran en combate")
	check(net.balanced() and States.restore(States.capture(sim))!=null,"Recarga final ×5")
	print("CAMPAÑA ×5 | errores ",errors)
	quit(int(errors>0))
