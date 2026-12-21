extends "res://tests/strategic_war.gd"

func _pursuit(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var a:=n.towns[0]
	var b:=n.towns[2]
	var w:=s.declare(n,0,2,"Incursión")
	check(w>0 and s.mobilize(n,0,2,2),"Pareja de incursión")
	var f:Dictionary=s.fronts[0]
	var ids:Array=f.party.duplicate()
	var contacted:=false
	var defeated:=false
	var counter:=false
	var min_health:=100
	for step in 3200:
		sim.advance()
		if not defeated:
			var survivors:=0
			for id in ids:
				var p:=a.people[id]
				if not p.alive or p.service.health<=0: continue
				survivors+=1
				min_health=mini(min_health,p.service.health)
				if p.service.joined>=0:
					contacted=true
					if p.service.alert==Army.RALLY: check(false,"Retirada táctica")
			if f not in s.fronts or f.phase==s.RETURN:
				check(contacted and survivors==0,"La pareja combate hasta la última baja")
				check(not s.districts.has(2) and n.territory.control.is_empty(),"Recuperación de barrios")
				defeated=true
				print("Defensa · paso ",sim.tick," salud mínima ",min_health," · orden ",s.counters)
		for event in s.chronicle:
			if "Contraofensiva" in event[2]: counter=true
		if counter and not s.siege(0).is_empty() and s.siege(0).phase==s.MARCH: break
	for event in s.chronicle: print(event)
	check(defeated and counter and not s.siege(0).is_empty(),"Contraofensiva decidida por los supervivientes")
	check(n.balanced(),"Conservación de víveres")
	if not s.siege(0).is_empty():
		var march:=s.siege(0)
		check(march.party.size()>=3 and march.party.size()<n.census(2).own_army,"Contingente organizado con reserva")
	s.peace(n,0,2)
	check(not s.enemies.has(Vector2i(0,2)) and s.siege(0).is_empty(),"La paz cancela ataques y proyectiles")

func _chase(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var a:=n.towns[0]
	var b:=n.towns[2]
	s.declare(n,0,2,"Persecución")
	s.mobilize(n,0,2,2)
	var f:Dictionary=s.fronts[0]
	var field:=s.Theatre.new(n,f)
	var p:=a.people[f.party[0]]
	var q:=b.people[n.campaign.recruits(b,1)[0]]
	p.gear=8
	p.service.health=12
	p.service.morale=1
	p.energy=.01
	for v in [p,q]:
		v.service.joined=a.tick
		v.service.alert=Army.ENGAGE
	var base:=b.site.store
	var dir:=Vector2i.RIGHT
	for offset in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
		if b.nav.walkable(base+offset*5) and b.nav.walkable(base+offset*6): dir=offset
	p.service.position=b.point(base)
	q.service.position=b.point(base+dir*4)
	p.service.target=q.id
	var steps:=0
	var initial:=q.service.health
	for j in 100:
		a.tick+=1
		b.tick=a.tick
		if j==6: q.service.position=b.point(base+dir*6)
		var before:=p.service.position
		Combat._fight(field,a,p,[p],[q],[],Vector3.RIGHT,j)
		if p.service.position!=before: steps+=1
		if q.service.health<initial: break
	check(p.service.alert==Army.ENGAGE and steps>6 and q.service.health<initial,"Herido persigue a un superviviente que se aleja y vuelve a golpear")
	a.tick+=30
	q.service.position=p.service.position+Vector3.RIGHT*40.
	Combat._fight(field,a,p,[p],[q],[],Vector3.RIGHT,100)
	check(p.service.target<0,"Fin de una persecución fuera del radio de combate")

func _initialize():
	var sim:=region()
	_chase(State.restore(State.capture(sim)))
	_pursuit(sim)
	print("PERSECUCIÓN | errores ",errors)
	quit(int(errors>0))
