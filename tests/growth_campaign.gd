extends "res://tests/court.gd"

func _initialize():
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var t:=n.towns[0]
	var s:=n.strategy
	var adults:=t.living.filter(func(p):return p.age>=18)
	while adults.size()<134:
		if not sim.place(Sim.HUMAN,t.site.store): break
		adults.append(t.people.back())
	t.guard.roster(t,n,true)
	print("Adultos ",adults.size()," soldados ",n.census(0).own_army)
	check(n.census(0).own_army==t.guard.limit(t,n),"Cupo de 134 adultos según la jefatura")
	var id:=s.incite(n,0,1)
	var donor:=n.towns[3]
	while donor.living.size()<70:
		if not sim.place(Sim.HUMAN,donor.site.store): break
	check(n.realms.pledge(3,0),"Una segunda aldea se une a la corona")
	s._realign(n,[3])
	var id2:=s.incite(n,0,2)
	var sent:={}
	var seen_ids:={}
	for f in s.fronts:
		if f.origin not in [0,3]: continue
		check(not sent.has(f.origin),"Una aldea, un objetivo")
		sent[f.origin]=f.dest
		for who in f.party:
			if seen_ids.has(who): check(false,"Duplicado")
			seen_ids[who]=true
	print("Reparto ",sent," enemigos ",n.census(1).army," / ",n.census(2).army," excedente ",s._food(t))
	check(id and id2 and sent.get(0)==1 and sent.get(3)==2,"El primer ejército mantiene su objetivo y el segundo atiende el otro frente")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Recarga tras reparto")
	var reached:={}
	for frame in 1350:
		sim.advance()
		for f in s.fronts:
			if f.origin in [0,3] and f.battle_at>=0: reached[f.dest]=true
		if reached.size()==2: break
	print("Llegada ",reached," tick ",sim.tick)
	check(reached.size()==2 and n.balanced(),"Ambos ejércitos llegan al combate")
	check(State.restore(State.capture(sim))!=null,"Recarga simultánea")
	birth_test()
	print("CRECIMIENTO Y CAMPAÑA | errores ",errors)
	quit(int(errors>0))

func birth_test():
	var sim:=fixture()
	var n:=sim.routes
	var t:=n.towns[3]
	var family:=t.family
	var moms:=[]
	for i in 250:
		var mom=family._newcomer(t,true,24,0)
		var dad=family._newcomer(t,false,24,0)
		family.arrivals+=2
		family._pair(t,mom,dad)
		moms.append(mom)
	family.house(t)
	var start:=family.births
	for step in 2*family.YEAR:
		sim.advance()
		if step==80:
			print("Gestaciones ",family.pending_births(t))
			check(State.restore(State.capture(sim))!=null,"Guardado de embarazos")
		if (step+1)%family.YEAR==0:
			var born:=0
			for p in moms: born+=p.children.size()
			print("Año ",(step+1)/family.YEAR," nacidos de 250 parejas ",born," total nacidos ",family.births-start," habitantes ",t.living.size())
			check(born>0 and born<120 if step<family.YEAR else born>=220 and born<=250,"Concepciones escalonadas en hogares compartidos")
	check(State.restore(State.capture(sim))!=null and n.balanced(),"Recarga con hijos y recursos")
