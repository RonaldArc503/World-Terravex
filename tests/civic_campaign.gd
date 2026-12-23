extends "res://tests/court.gd"

# El ejemplo contiene una tregua anterior. Aislamos un escenario con
# superioridad militar y rivalidad. El consejo decide si abrir un frente.
func _initialize():
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var r:=n.realms
	var s:=n.strategy
	var t:=n.towns[0]
	for i in 44: sim.place(Sim.HUMAN,t.site.store)
	t.guard.roster(t,n,true)
	var free:=maxi(0,n._space(t,Town.GRAIN)-3)
	t.grain+=free
	t.harvested+=free
	var c:=r.court
	c.houses[0].prestige=85
	c.houses[0].stability=90
	var k:=r.pair(0,3)
	n.campaign.truce.fill(0)
	r._change(k,t.family.clock,-90-r.ties[k].score,"Disputa")
	traits(n,0,{c.AMBITION:100,c.AGGRESSION:100,c.COURAGE:95,c.STRATEGY:95,c.EXPANSION:100,c.CAUTION:10,c.DIPLOMACY:8})
	c.measure(n,0)
	check(s.can_conquer(n,0,3),"El consejo dispone de ruta, prestigio y fuerza")
	for j in 5:
		c.houses[0].next=0
		c.decide(n,0)
		if not s.fronts.is_empty(): break
		for step in 90: sim.advance()
	check(not s.fronts.is_empty(),"El consejo decide atacar por sí solo")
	var start:=n.campaign.conquests
	var reached:=false
	for step in 3600:
		if s.wars.is_empty() or n.campaign.conquests>start: break
		sim.advance()
		if not reached and s.fronts.any(func(f):return f.dest==3 and f.battle_at>=0): reached=true
	check(reached,"El ejército entra en combate sin intervención manual")
	check(n.campaign.conquests>start and r.crown_of(3)==0,"Victoria tras el avance real de tropas")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Recarga tras conquista autónoma")
	print("CAMPAÑA AUTÓNOMA · errores ",errors)
	quit(int(errors>0))
