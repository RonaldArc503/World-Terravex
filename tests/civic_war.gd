extends "res://tests/civic_orders.gd"
const Civic=preload("res://simulation/civic_rules.gd")

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var s:=n.strategy
	if not r.court.active: r.court.start(n)
	_prepare(sim)
	for house in r.court.houses: house.prestige=60
	var a:=0
	var b:=1
	if n.census(a).army<n.census(b).army:
		a=1
		b=0
	var key:=r.pair(a,b)
	s.treaties.erase(key)
	r.court.accords.erase(key)
	r._change(key,sim.tick,-r.ties[key].score,"Neutral")
	check(not s.can_conquer(n,a,b),"No se ataca a un vecino neutral")
	r._change(key,sim.tick,Civic.BAD_OPINION,"Disputa")
	r.court.houses[a].prestige=49
	check(not s.can_conquer(n,a,b),"Con 49 de prestigio no se declara guerra")
	r.court.houses[a].prestige=50
	check(s.can_conquer(n,a,b),"Opinión, prestigio, fuerzas y ruta suficientes")
	check(s.alliance(n,b,2) and s.alliance(n,b,3),"Defensa común de tres coronas")
	check(s.strength_with_allies(n,b,a)>n.census(a).army and not s.can_conquer(n,a,b),"Los aliados cambian la decisión")
	var forced:=s.incite(n,a,b)
	check(forced>0,"El poder manual conserva su autoridad")
	if forced:
		var w:Dictionary=s.wars[forced]
		w.losses[a]=Civic.MUTUAL_LOSSES
		w.losses[b]=Civic.MUTUAL_LOSSES
		var original:=sim.town.family.clock
		sim.town.family.clock=original+Civic.MONTH-original%Civic.MONTH
		s.review(n)
		check(not s.enemies.has(key),"Paz por bajas mutuas")
	var world:=region()
	n=world.routes
	r=n.realms
	s=n.strategy
	if not r.court.active: r.court.start(n)
	_prepare(world)
	check(r.pledge(1,0) and r.pledge(2,1),"Tres aldeas bajo la misma corona")
	s._realign(n,[1,2])
	var id:=s.declare(n,3,0,"Campaña",0,true,false)
	s.transfer(n,s.wars[id],1,3)
	check(r.crown_of(1)==3 and r.crown_of(2)==0 and s.wars.has(id),"Solo se anexiona la aldea vencida")
	check(r.chief(1)>=0 and n.towns[1].living.all(func(p):return not p.service.unit or p.service.army==3),"Cambio de autoridad y ejército")
	check(State.restore(State.capture(world))!=null,"Recarga tras conquista de una vasalla")
	s.transfer(n,s.wars[id],0,3)
	check(r.crown_of(0)==3 and r.crown_of(2)==2 and s.enemies.get(r.pair(2,3))==id,"La caída de la capital no termina la guerra")
	check(State.restore(State.capture(world))!=null,"Recarga con nueva capital")
	s.transfer(n,s.wars[id],2,3)
	check(not s.wars.has(id) and not s.at_war(2) and r.crown_of(2)==3,"Fin al perder la última aldea")
	check(n.balanced() and State.restore(State.capture(world))!=null,"Balance y guardado final")
	print("DIPLOMACIA Y CONQUISTA · errores ",errors)
	quit(int(errors>0))
