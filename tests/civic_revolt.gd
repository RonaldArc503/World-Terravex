extends "res://tests/strategic_war.gd"

const Rules=preload("res://simulation/civic_rules.gd")

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	if not r.court.active: r.court.start(n)
	var s:=n.strategy
	var c:=n.campaign
	var h:=n.heraldry
	var total:=n.total()
	var now:=sim.town.family.clock
	check(s.alliance(n,1,3),"Alianza de la corona anterior")
	check(s.alliance(n,0,3),"Pacto anterior del futuro rebelde")
	h.sync(n)
	var local_color:=h.original(0)
	for i in [0,2]:
		check(r.pledge(i,1),"Juramento de la aldea "+str(i))
		c.truce[i]=0
		c.autonomy[i]=100
	s._realign(n,[0,2])
	h.sync(n)
	var color:=h.visible(1)
	s.uprisings(n,[0,2])
	check(s.rebellions.is_empty() and c.loyalty(0)==0,"La lealtad cero todavía no permite la ruptura")
	var distance:=n.towns[0].site.store.distance_to(n.towns[1].site.store)
	var pressure:=c.domain_pressure(n,0,now)
	check(pressure==floori(distance/Rules.CAPITAL_DISTANCE)*Rules.DISTANCE_COST,"Penalización por distancia a la capital")
	s.occupations[0]=[0,1,now]
	check(c.domain_pressure(n,0,now)==pressure+Rules.RECENT_CONQUEST_COST,"La conquista reciente erosiona la lealtad")
	s.occupations.erase(0)
	for i in [0,2]: c.autonomy[i]=112
	var head:=r.chief(0)
	var saved:=State.restore(State.capture(sim))
	check(saved!=null and saved.routes.campaign.loyalty(2)==-12,"Lealtad negativa persistente")
	print("Distancia entre aldeas ",n.towns[0].site.store.distance_to(n.towns[2].site.store))
	s.uprisings(n,[0,2])
	check(r.king(0)==head and r.chief(0)!=head and r.chief(0)>=0,"El jefe dirige el alzamiento y entrega la jefatura")
	check(s.rebellions.size()==1 and s.rebellions.has(0) and r.crown_of(2)==0 and r.lord(2)==0,"Los vecinos forman un único reino")
	check(s.enemies.has(r.pair(0,1)) and not s.enemies.has(r.pair(1,2)) and r.king(2)==head,"Una guerra contra la anterior corona")
	check(h.original(0)!=local_color and h.visible(2)==h.visible(0) and h.visible(1)==color and h.same_alliance(1,3) and h.alliance_name(0).is_empty(),"El rebelde recibe color nuevo y el reino anterior mantiene su alianza")
	check(n.total()==total and n.balanced() and n.census(0).total+n.census(1).total+n.census(3).total==total,"Censos y recursos tras la rebelión")
	var snap:=State.capture(sim)
	var copy:=State.restore(snap)
	check(copy!=null and copy.routes.realms.king(0)==head and copy.routes.heraldry.visible(0)==h.visible(0),"Recarga de reino, guerra y color")
	if copy:
		for step in 15:
			sim.advance()
			copy.advance()
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(copy)),"Continuación determinista de la revolución")
	print("REBELIÓN · errores ",errors)
	quit(int(errors>0))
