extends "res://tests/court.gd"

func _initialize():
	base=var_to_bytes(State.capture(region()))
	for size in [501,3500]:
		var sim:=fixture()
		var net:=sim.routes
		var t:=sim.town
		var initial:=[]
		for index in size-t.people.filter(func(p):return p.alive).size():
			var town:=net.towns[t.people.size()%net.towns.size()]
			town.family._newcomer(town,index%8<4,24,0)
			town.family.arrivals+=1
		for town in net.towns:
			town.family.house(town)
			town.guard.roster(town,net,true)
			initial.append(town.living.size())
		net.strategy.incite(net,0,1)
		var buildings:=var_to_bytes(net.towns.map(func(a):return a.damage.sites))
		var trees:=sim.eco.trees.size()
		var fauna:=sim.living()
		var start:=Time.get_ticks_usec()
		sim.powers.cast(sim,7,t.site.store)
		var high:=0
		for i in 158:
			var before:=Time.get_ticks_usec()
			var message:=sim.powers.update(sim,1./30.)
			high=maxi(high,Time.get_ticks_usec()-before)
			if message!="": print(message)
			if i==64:
				var saved:=State.restore(State.capture(sim))
				check(saved!=null,"Recarga durante la desintegración")
				if saved: sim=saved
		net=sim.routes
		var living:=sim.town.people.filter(func(p):return p.alive).size()
		print("Antes ",initial," después ",net.towns.map(func(a):return a.living.size())," vivo ",living," máximo ms ",high*.001," duración ",.001*(Time.get_ticks_usec()-start))
		check(living==size-size/2,"Mitad de la población mundial")
		check(trees==sim.eco.trees.size() and fauna==sim.living() and sim.eco.ash.is_empty(),"Bosque, fauna y terreno intactos")
		check(buildings==var_to_bytes(net.towns.map(func(a):return a.damage.sites)),"Construcciones intactas")
		check(net.balanced() and State.restore(State.capture(sim))!=null,"Recarga y recursos tras chasquido")
		for i in 12: sim.advance()
		check(net.balanced() and State.restore(State.capture(sim))!=null,"Simulación posterior")
	for label in ["batalla","asedio","guerra","territorios"]:
		var legacy:=load_war(label)
		var before:=legacy.town.people.filter(func(p):return p.alive and p.service.health>0).size()
		print(label," · ",legacy.powers.impact(legacy,7,legacy.town.site.store))
		var after:=legacy.town.people.filter(func(p):return p.alive and p.service.health>0).size()
		check(after==before-before/2 and legacy.routes.balanced() and State.restore(State.capture(legacy))!=null,"Campaña heredada "+label)
	print("ECLIPSE · errores ",errors)
	quit(int(errors>0))
