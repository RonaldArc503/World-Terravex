extends "res://tests/army.gd"

func region() -> Sim:
	var sim:=load_war("territorios")
	var n:=sim.routes
	while n.mode==n.WAR: sim.advance()
	# The archived assault may now succeed. This fixture needs four
	# independent banners before assigning its own diplomatic relationships.
	for t in n.towns:
		if n.realms.seats[t.number].capital!=t.number:
			n.campaign._breakaway(n.realms,t.number,t.family.clock)
			n.strategy._realign(n,[t.number])
		t.guard.roster(t,n,true)
	for k in n.realms.ties:
		n.realms._change(k,sim.town.family.clock,-n.realms.ties[k].score,"prueba")
	return sim

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/estrategia"))
	var sim:=region()
	var n:=sim.routes
	var s=n.strategy
	print("pre ",sim.tick," ",s._assess(n))
	# Exercise a coordinated invasion and a real transfer against a full garrison.
	n.realms.pledge(0,2)
	n.realms.pledge(3,2)
	s._realign(n,[0,3])
	var id:int=s.declare(n,2,1,"Control del valle")
	s._orders(n,s._assess(n))
	check(id>0 and s.fronts.size()>=2,"Varias casas coordinan la ofensiva")
	var before:=n.campaign.conquests
	var prev:=""
	for i in 7600:
		if seen.has("Cambio") and pending.is_empty(): break
		sim.advance()
		validate(sim)
		var stamp:=""
		for f in s.fronts: stamp+=" %d→%d %s %d/%d"%[f.origin,f.dest,s.PHASE[f.phase],f.party.size(),f.defenders.size()]
		if prev!=stamp:
			print(sim.tick,stamp," balance ",n.balanced())
			prev=stamp
			if not stamp.is_empty():
				for front in s.fronts:
					var phase:String=s.PHASE[front.phase]
					if not seen.has(phase) or (phase=="Combate" and not seen.has("Flecha") and front.shots.size()):
						var snap:=State.capture(sim)
						var f:=FileAccess.open("res://build/lab/estrategia/"+phase+".bin",FileAccess.WRITE)
						f.store_buffer(var_to_bytes(snap))
						f.close()
						compare(sim,phase)
		if not seen.has("Flecha"):
			for front in s.fronts:
				if front.shots.size(): compare(sim,"Flecha")
		if n.campaign.conquests>before and not seen.has("Cambio"): compare(sim,"Cambio")
	for event in s.chronicle: print(event)
	check(n.campaign.conquests>before,"Conquista y final")
	check(seen.has("Flecha"),"Proyectil")
	print("GUERRA | errores ",errors)
	print(s._assess(n))
	quit(int(errors>0))
