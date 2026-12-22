extends "res://tests/strategic_war.gd"
func _initialize():
	var sim:=region()
	var net:=sim.routes
	var s:=net.strategy
	var r:=net.realms
	var a:=net.towns[0]
	var b:=net.towns[1]
	for t in [a,b]:
		while t.living.size()<100:
			if not sim.place(Sim.HUMAN,t.site.store):
				quit(1)
				return
		t.guard.roster(t,net,true)
		net.campaign.truce[t.number]=0
		var supply:=maxi(0,net._space(t,t.GRAIN)-4)
		t.grain+=supply
		t.harvested+=supply
		print("Casa ",t.number," · ",net.census(t.number))
		check(net.census(t.number).own==100,"100 residentes")
	var initial:=a.tech.fallen.size()+b.tech.fallen.size()
	var start_year:=1+a.family.clock/a.family.YEAR
	var duo:=r.pair(0,1)
	r._change(duo,a.family.clock,-62,"frontera")
	check(not s.at_war(0),"Rivalidad sin espadas")
	s._council(net,s._assess(net))
	check(s.enemies.has(duo) and not s.fronts.is_empty(),"El consejo inicia guerra con columna")
	if s.fronts.is_empty(): quit(1);return
	var id:int=s.enemies[duo]
	var w:Dictionary=s.wars[id]
	check(not s.declare(net,0,1,"Duplicada"),"Declaración única")
	var led:=false
	var wounds:=false
	var last:=0
	var dead:=0
	var walked:=0.
	var control:=0
	var counter:=false
	var stable:=true
	var live:=true
	var snap:=false
	var previous:=net.campaign.conquests
	for step in 4400:
		if s.counters.has(1) and a.tick%90==89: print("Consejo ",a.tick," ",s._assess(net).slice(0,2))
		if s.counters.has(1) and step%30==0:
			var resupply:=maxi(0,net._space(b,b.GRAIN)-4)
			b.grain+=resupply
			b.harvested+=resupply
		sim.advance()
		if w.end<0 and (not s.at_war(0) or not s.at_war(1)): stable=false
		for f in s.fronts:
			if f.war!=id: continue
			if f.phase==s.MARCH:
				var t:=net.towns[f.origin]
				for who in f.party:
					walked=maxf(walked,t.people[who].current.distance_to(t.point(t.site.store)))
			if f.battle_at>=0:
				led=true
				control=maxi(control,f.control)
				for who in f.party+f.defenders:
					var p:=a.people[who]
					if p.service.hit>=a.tick-1 and p.service.health<100: wounds=true
		dead=a.tech.fallen.size()+b.tech.fallen.size()-initial
		if dead!=last:
			for t in [a,b]:
				if net.census(t.number).own!=t.living.size():
					print("Error de censo ",t.number," ",net.census(t.number)," ",t.living.size())
					live=false
			if w.losses[0]+w.losses[1]!=dead: live=false
			if not snap:
				snap=true
				check(State.restore(State.capture(sim))!=null,"Recarga tras primer contacto mortal")
			last=dead
		for event in s.chronicle:
			if event[1]==id and "Contraofensiva" in event[2]: counter=true
		if w.end>=0 or counter or (dead and step>2300): break
	print("contacto ",led," heridos ",wounds," censo ",live)
	print("Guerra ",id," · marcha ",walked," m · combates ",w.battles," · bajas ",dead," · pérdidas ",w.losses," · civiles ",w.civil," · control ",control," · conquistas ",net.campaign.conquests-previous," · contraofensiva ",counter)
	for event in s.chronicle:
		if event[1]==id: print(event)
	check(led and walked>10. and wounds and dead>0 and live,"Marcha, impactos, retirada de bajas y censo")
	check(counter and s.fronts.any(func(f): return f.get("counter",false)),"Contraofensiva movilizada")
	var listed:=0
	for entry in r.history:
		if " · Bajas militares " in entry and entry.get_slice("  ·  ",0).to_int()>=start_year:
			listed+=entry.get_slice("Bajas militares ",1).to_int()
	print("Bajas en anales ",listed)
	check(listed==dead,"Las bajas en los anales coinciden con las entidades")
	check(stable,"Estado estable hasta su resolución")
	if s.enemies.has(duo): s.peace(net,0,1)
	check(not s.enemies.has(duo) and not s.fronts.any(func(f): return f.pair==duo and f.phase!=s.RETURN),"Paz detiene los dos bandos")
	print("GUERRA 100 | errores ",errors)
	quit(int(errors>0))
