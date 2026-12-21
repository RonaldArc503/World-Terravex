extends "res://tests/army.gd"

const View=preload("res://render/battle.gd")

func _nearby(sim:Sim):
	var net:=sim.routes
	var f:Dictionary=net.strategy.fronts[0]
	var field=net.strategy.Theatre.new(net,f)
	var t:=net.towns[f.dest]
	var p:=t.people[f.party[0]]
	var q:=t.people[f.defenders[0]]
	for unit in [p,q]:
		unit.service.reset()
		unit.service.health=100
		unit.service.alert=Army.ENGAGE
		unit.service.joined=t.tick-60
		unit.service.position=t.point(t.site.store)
		unit.energy=1.
	q.service.position+=Vector3.RIGHT*.65
	# Simulate a soldier whose decisions recur on a non-zero remainder,
	# as in a large column. Neither manoeuvre may eat the attack order.
	for gear in [8,4]:
		p.gear=gear
		p.service.strike=-100
		Combat._fight(field,t,p,[p],[q],[],Vector3.LEFT,31,false)
		check(p.service.strike==t.tick and p.service.target==q.id,"Contacto inmediato a corta distancia · "+("arco" if gear==4 else "espada"))
	var bins:=Combat.Neighbours.new([q])
	check(bins.nearest(p,2).has(q),"El rival cercano está disponible")
	q.service.alert=Army.DOWN
	check(Combat.Neighbours.new([q]).nearest(p,2).is_empty(),"Los caídos no ocultan a un rival vivo")
	var before:=sim.nav.occupied.duplicate()
	var original:=p.cell
	var c:=t.wards._neighbour(t,original,p.id)
	check(c!=t.Site.NONE and not p.walking(),"Combatiente a pie con una casilla de salida")
	if c==t.Site.NONE: return
	p.service.position=t.point(c)
	Combat.land(t,p)
	check(p.cell==c and p.current==p.service.position and original!=c,"La retirada parte de la posición de combate")
	before[t.nav.index(original)]-=1
	before[t.nav.index(c)]+=1
	check(before==sim.nav.occupied,"Una sola reserva de suelo por soldado")

func _initialize():
	var sim:=load_war("estrategia")
	var n:=sim.routes
	var largest:=0.
	var steps:=0
	var strikes:=0
	var returns:=0
	var stationary:={}
	var longest:=0
	for step in 520:
		var positions:={}
		for id in n.strategy.deployed:
			var p:=sim.town.people[id]
			var s:=p.service
			var pos:=View.location(p,sim.tick+.999,INF)
			positions[id]=[pos,s.joined]
			if s.strike==sim.tick: strikes+=1
			var close:=false
			if s.alert==Army.ENGAGE and sim.tick-s.strike>Combat.RECOVER[s.style]:
				var f:Dictionary=n.strategy.deployed[id]
				for other in (f.party if p.village==f.dest else f.defenders):
					var q:=sim.town.people[other]
					if q.service.alert==Army.ENGAGE and pos.distance_to(View.location(q,sim.tick+.999,INF))<1.62:
						close=true
						break
			stationary[id]=stationary.get(id,0)+1 if close else 0
			longest=maxi(longest,stationary[id])
		sim.advance()
		for id in positions:
			var p:=sim.town.people[id]
			if not p.alive: continue
			if positions[id][1]>=0 and p.service.joined<0: returns+=1
			var now:=View.location(p,sim.tick+.999,INF)
			largest=maxf(largest,now.distance_to(positions[id][0]))
			steps+=1
	print("%d movimientos · máximo %.3f m por paso · %d ataques · %d salidas · espera máxima a alcance %d pasos"%[steps,largest,strikes,returns,longest])
	check(returns>0 and largest<1.5,"Continúa a pie al dejar el combate")
	check(strikes>0 and longest<15,"Combate activo con un adversario al alcance")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Guardado y recursos tras la retirada")
	_nearby(load_war("estrategia"))
	print("MOVIMIENTO | errores ",errors)
	quit(int(errors>0))
