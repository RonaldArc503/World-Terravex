extends "res://tests/war_save.gd"
func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),30,true)
	var net:=sim.routes
	var a:=sim.town
	while a.living.size()<26: sim.place(Sim.HUMAN,a.site.store)
	var prev:=""
	var walked:=0.
	var moved:=0.
	var founded:=false
	var spread:=0
	var high:=0
	var close:=0
	var directed:=false
	var initial:int=net.territory.sizes[0]
	for tick in 20000:
		if tick%60==0 and not founded and (not directed or (pending.is_empty() and net.leg==net.GATHER)):
			if a.depot>=0:
				var materials:=Vector2i(maxi(0,26-a.stock.x-a.incoming(a.WOOD,a.depot)),maxi(0,13-a.stock.y-a.incoming(a.STONE,a.depot)))
				a.stock+=materials
				sim.eco.logged+=materials.x
				sim.eco.quarried+=materials.y
			if a.granary>=0:
				var food:=maxi(0,net._space(a,a.GRAIN)-6)
				a.grain+=food
				a.harvested+=food
		sim.advance()
		validate(sim)
		if tick%90==0 and tick<6000 and net.territory.sizes[0]>high:
			high=net.territory.sizes[0]
			spread+=1
		var now:=str([net.mode,net.leg,net.scouting,net.by_river(),net.surveyed])
		if now!=prev:
			print(tick," ",now," · grupo ",net.party," candidatos ",net.charter.shortlist.size()," · recursos ",a.stock," ",a.grain," hogares ",a.completed)
			prev=now
		if net.mode==net.FOUND and net.scouting:
			var p:=a.people[net.party[0]]
			if net.surveyed!=a.Site.NONE and p.walking():
				walked=maxf(walked,p.current.distance_to(a.point(a.site.store)))
				if walked>10 and not directed:
					directed=true
					compare(sim,"Explorador en ruta")
		elif net.mode==net.FOUND and net.leg==net.OUT:
			var p:=a.people[net.party[0]]
			moved=maxf(moved,p.current.distance_to(a.point(a.site.store)))
			if moved>10: compare(sim,"Convoy fundador")
		if net.settlers>0:
			if not founded:
				compare(sim,"Fundación")
				close=tick
				founded=true
			if tick-close>3000 and net.towns[1].completed>=2: break

	print("Exploración ",walked," m · colonos ",net.settlers," camino ",moved," m · superficie ",initial," → ",high," en ",spread," avances")
	check(walked>20 and moved>20,"Desplazamiento físico")
	check(founded and net.settlers>=4 and net.towns[1].completed>=2,"Colonia con refugios")
	check(spread>3 and high>initial and net.realms.seats.size()>1 and net.realms.seats[1].capital==0 and net.territory.sizes[1]>0,"Expansión y bandera")
	check(net.balanced(),"Recursos")
	print("EXPLORACIÓN | errores ",errors)
	quit(int(errors>0))
