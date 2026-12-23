extends "res://tests/court.gd"

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/165"))
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	var s:=n.strategy
	var key:=r.pair(0,1)
	check(c.agree(n,0,1,c.SAFE) and s.declare(n,0,1,"Inválida")==0,"No agresión")
	c.cancel(n,key,1)
	check(c.claims.get(key)=="Tratado incumplido" and r.ties[key].score<0,"Ruptura y reclamación")
	check(c.agree(n,0,1,c.MARKET) and c.trades(key) and r.priority(key)==1,"Preferencia comercial")
	c.cancel(n,key,1)
	check(c.claims.get(key)=="Conflicto comercial","Incumplimiento comercial")
	var paid:=n.towns[0].grain
	var received:=n.towns[1].grain
	check(c.agree(n,0,1,c.TAX),"Tributo a cambio de seguridad")
	c.treaties(n)
	check(n.towns[0].grain==paid-2 and n.towns[1].grain==received+2 and n.balanced(),"Traspaso exacto de dos unidades")
	c.accords[key].until=n.towns[0].family.clock
	c.treaties(n)
	check(not c.protected(key),"Vencimiento del tributo")
	check(c.agree(n,0,2,c.PROTECT),"Sauceda amenaza a Ámbar y Olmeda la protege")
	var w:=s.declare(n,1,0,"Incursión",0,true)
	s._council(n,s._assess(n))
	check(w>0 and s.enemies.has(r.pair(1,2)) and aided(n,2,0,1),"Intervención del protector")
	s.peace(n,1,0,"Paz",true)
	check(s.relation(n,0,1)=="Tregua" and not s.declare(n,1,0,"Inválida"),"Alto el fuego")
	for kind in [c.SHIELD,c.MILITARY]:
		var battle:=fixture()
		var net:=battle.routes
		var court:=net.realms.court
		var war:=net.strategy
		for h in court.houses: h.prestige=net.realms.Rules.PRESTIGE_CREATE
		check(court.agree(net,0,2,kind),kind)
		var id:=war.declare(net,0,1,"Ofensiva propia",0,true,false)
		war._council(net,war._assess(net))
		check(id>0 and war.enemies.has(Vector2i(1,2))==(kind==court.MILITARY),"Ofensiva voluntaria y "+kind)
	var crisis:=fixture()
	var area:=crisis.routes
	var seats:=area.realms
	var civil:=area.strategy
	var ruler:int=seats.king(1)
	var h:Dictionary=seats.court.houses[1]
	var rival:int=h.council[1]
	h.rival=rival
	check(seats.court.agree(area,0,1,c.OATH),"Casa subordinada en crisis")
	var head:=seats.chief(0)
	area.campaign.autonomy[0]=112
	area.campaign.truce[0]=0
	civil.uprisings(area,[0])
	check(not civil.wars.is_empty() and not civil.fronts.is_empty(),"Partidarios movilizados")
	if not civil.wars.is_empty():
		var contest:Dictionary=civil.wars.values()[0]
		check(seats.king(0)==head and seats.king(1)==ruler and not contest.objective.is_empty(),"El jefe rebelde asume el mando sin usurpar la corona rival")
		civil.transfer(area,contest,1,0)
		check(seats.crown_of(1)==0 and seats.king(0)==head and civil.wars.is_empty(),"La conquista preserva al jefe coronado")
		roundtrip(crisis,"pretendiente")
	print("ACUERDOS | errores ",errors)
	quit(int(errors>0))
