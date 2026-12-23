extends "res://tests/court.gd"

func _initialize():
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var t:=sim.town
	var b:=n.towns[1]
	var c:=n.towns[2]
	n.realms.pledge(1,0)
	n.realms.pledge(2,0)
	n.strategy._realign(n,[1,2])
	while t.living.size()<3523:
		var mom=t.family._newcomer(t,true,24,0)
		var dad=t.family._newcomer(t,false,25,0)
		t.family.arrivals+=2
		t.family._pair(t,mom,dad)
		t.family._birth(t,mom)
	t.family.house(t)
	t.guard.roster(t,n,true)
	var initial:=t.living.size()
	print("Capital ",initial," provincias ",b.living.size()," · ",c.living.size())
	var original:=t.huts.size()
	var zero:=n.migrants
	var chosen:={}
	for i in 2200:
		sim.advance()
		if n.mode==n.MOVE and n.dest not in chosen:
			chosen[n.dest]=n.party.size()
			print("Partida ",n.dest," grupo ",n.party.size()," paso ",i)
			if chosen.size()==1: check(State.restore(State.capture(sim))!=null,"Recarga de familias con bebés")
		if i%250==249: print(i," · ",t.living.size()," · ",b.living.size()," · ",c.living.size()," obras ",t.completed,"/",t.huts.size())
		if chosen.size()>=2 and n.mode==n.IDLE: break
	print("Destinos ",chosen," trasladados ",n.migrants-zero," capital ",t.living.size()," provincias ",b.living.size()," / ",c.living.size())
	check(chosen.has(1) and chosen.has(2) and n.migrants-zero>500,"Alivio efectivo de la metrópoli")
	var far:=0.
	for i in range(original,t.huts.size()): far=maxf(far,t.huts[i].door.distance_to(t.site.store))
	print("Nuevas casas ",t.huts.size()-original," · alcance ",far)
	check(far>20.,"Barrios exteriores")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Recarga y balance regional")
	print("DENSIDAD · errores ",errors)
	quit(int(errors>0))
