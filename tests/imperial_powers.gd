extends "res://tests/court.gd"

func _initialize():
	base=var_to_bytes(State.capture(region()))
	for kind in range(4,7):
		var sim:=fixture()
		var t:=sim.town
		var center:=t.site.store
		var before:=t.living.size()
		var forest:=Sim.new(preload("res://world/basin.gd").new(31415+kind),40,true)
		sim.powers.cast(sim,kind,center)
		check(State.restore(State.capture(sim))!=null,"Guardar lanzamiento")
		for frame in 135: sim.powers.update(sim,1./30.)
		check(t.living.size()<before and not t.damage.sites.is_empty() ,"Impacto "+str(kind))
		check(sim.routes.balanced() and State.restore(State.capture(sim))!=null,"Guardar ruinas "+str(kind))
		for i in 30: sim.advance()
		check(State.restore(State.capture(sim))!=null,"Recarga posterior "+str(kind))
		var tree:Vector2i=forest.eco.trees.keys()[0]
		var count:=forest.eco.trees.size()
		print(forest.powers.impact(forest,kind,tree))
		check(count>forest.eco.trees.size() and State.restore(State.capture(forest))!=null,"Pérdida de bosque y guardado")
		var sprouts:=forest.eco.born
		for i in 70:
			forest.tick+=30
			forest.powers.advance(forest)
		check(forest.eco.ash.is_empty() and forest.eco.born>sprouts,"Regeneración "+str(kind))
	migration()
	battle()
	print("IMPERIO Y PODERES · errores ",errors)
	quit(int(errors>0))

func battle():
	var sim:=fixture()
	var n:=sim.routes
	var id:=n.strategy.incite(n,0,1)
	check(id>0 and not n.strategy.fronts.is_empty(),"Guerra con tropas desplegadas")
	for i in 900:
		sim.advance()
		if n.strategy.fronts.any(func(f):return f.battle_at>=0): break
	print(sim.powers.impact(sim,5,n.towns[1].site.store))
	check(State.restore(State.capture(sim))!=null and n.balanced(),"Impacto en un asedio")
	for i in 80: sim.advance()
	check(State.restore(State.capture(sim))!=null and n.balanced(),"Continuar tras impacto en asedio")

func migration():
	var sim:=fixture()
	var n:=sim.routes
	var a:=sim.town
	var b:=n.towns[1]
	n.realms.pledge(1,0)
	n.strategy._realign(n,[1])
	while a.living.size()<160:
		if not sim.place(Sim.HUMAN,a.site.store): break
	a.guard.roster(a,n,true)
	var before:=b.living.size()
	print("Rutas ",n.mode," · ",a.living.size()," → ",before," casas ",a.completed," · ",b.completed)
	if n.mode!=n.IDLE: n.interrupt_journey()
	check(n._resettle() and n.party.size()>6,"Caravana imperial")
	print("Migrantes ",n.party.size())
	check(State.restore(State.capture(sim))!=null,"Guardar reunión")
	var road:=false
	for i in 1250:
		sim.advance()
		if not road and n.mode==n.MOVE and n.leg==n.OUT:
			road=true
			check(State.restore(State.capture(sim))!=null,"Guardar marcha")
		if b.living.size()>before+6 and n.mode==n.IDLE: break
	print("Llegada ",a.living.size()," → ",b.living.size()," · ",n.mode," · ",n.leg)
	check(road and b.living.size()>before+6 and n.balanced(),"Familias llegan")
	check(State.restore(State.capture(sim))!=null,"Recarga imperial")
