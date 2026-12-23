extends "res://tests/court.gd"

func _initialize():
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	var c:=r.court
	var home:=n.towns[1]
	var grain:=mini(24,n._space(home,Town.GRAIN))
	home.grain+=grain
	home.harvested+=grain
	print(s._assess(n),n.links)
	var k:=r.pair(0,1)
	check(s.alliance(n,1,2),"Alianza defensora")
	check(c.agree(n,0,1,c.SAFE),"Tratado")
	s.treaties[k]=sim.town.family.clock+8*r.YEAR
	check(not s.declare(n,0,1,"Ataque normal"),"Respeta el tratado")
	var id:=s.incite(n,0,1)
	check(id>0 and s.enemies.get(k)==id and not c.accords.has(k) and not s.treaties.has(k),"Rompe la paz")
	check(not s.incite(n,1,0) and not s.incite(n,0,0),"Duplicada o mismo reino")
	check(s.enemies.get(r.pair(0,2))==id and not s.enemies.has(r.pair(1,2)),"Auxilio contra el agresor")
	s.settle(n,id)
	check(s.wars.has(id),"Sin paz prematura")
	var paths:=[]
	for f in s.fronts: paths.append(Vector2i(f.origin,f.dest))
	print("marchas ",paths)
	check(Vector2i(0,1) in paths and s.objective(n,1)==1 and s.objective(n,2)==1,"El objetivo atacado y su aliado defienden la plaza")
	check(State.restore(State.capture(sim))!=null,"Carga inicial")
	var clash:=false
	var defense:={}
	for step in 24*r.YEAR:
		sim.advance()
		for f in s.fronts:
			for who in f.defenders: defense[sim.town.people[who].village]=true
			if f.battle_at>=0 and not clash:
				clash=true
				check(State.restore(State.capture(sim))!=null,"Carga de batalla")
		if not s.wars.has(id): break
	check(clash and defense.has(1) and defense.has(2),"Ambas guarniciones defienden")
	check(n.balanced(),"Recursos conservados")
	check(not s.wars.has(id) and not s.enemies.has(k),"Final")
	for w in s.archive:
		if w.id==id:
			print(w.result," batallas ",w.battles," bajas ",w.losses)
			check(w.get("winner") in [0,1] or w.result in ["Guerra estancada","Bajas en ambos bandos"],"Victoria o paz negociada")
	check(State.restore(State.capture(sim))!=null,"Carga final")
	var stale:=fixture()
	var routes:=stale.routes
	var war:=routes.strategy
	var duel:=war.incite(routes,3,0)
	check(war.wars[duel].attacks[Vector2i(0,3)]==3,"Dirección independiente del orden de las coronas")
	war.wars[duel].start-=6*r.YEAR
	war.advance(routes)
	check(war.wars.has(duel) and not war.wars[duel].has("winner"),"Sin victoria por puntos a los seis años")
	var other:=war.incite(routes,3,2)
	war.transfer(routes,war.wars[duel],3,0)
	check(not war.wars.has(other) and not war.at_war(3) and not war.enemies.has(Vector2i(0,2)),"La extinción no transfiere enemistades al vencedor")
	check(State.restore(State.capture(stale))!=null,"Guardar la sucesión de un frente")
	var natural:=fixture()
	var area:=natural.routes
	var court:=area.realms.court
	for i in 100: natural.place(Sim.HUMAN,area.towns[3].site.store)
	area.towns[3].guard.roster(area.towns[3],area,true)
	area.realms._change(area.realms.pair(3,0),natural.town.family.clock,-80,"Rivalidad")
	court.houses[3].prestige=80
	court.houses[2].prestige=80
	check(court.agree(area,0,2,court.SHIELD),"Pacto de defensa")
	var conflict:=area.strategy.declare(area,3,0,"Incursión")
	check(area.strategy.enemies.get(Vector2i(2,3))==conflict and area.strategy.partners(area.realms,0,2),"Defensa conjunta inmediata en guerra autónoma")
	check(area.strategy.fronts.any(func(f):return f.origin==2 and f.dest==3),"El aliado moviliza sin esperar al consejo")
	area.strategy.settle(area,conflict)
	check(not area.strategy.wars.has(conflict),"La guerra ordinaria conserva su diplomacia")
	print("INCITAR | errores ",errors)
	quit(int(errors>0))
