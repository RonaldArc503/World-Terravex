extends "res://tests/army.gd"

func _initialize():
	for label in ["batalla","asedio","guerra","territorios"]:
		var sim:=load_war(label)
		var n:=sim.routes
		var r:=n.realms
		print(label," mode=",n.mode," leg=",n.leg," ",n.origin," -> ",n.dest," cap ",r.seats.map(func(seat):return seat.capital))
		if n.mode!=n.WAR: continue
		var first:=r.pair(r.seats[n.origin].capital,r.seats[n.dest].capital)
		var count:=n.party.size()
		var id:=0
		for k:Vector2i in r.ties:
			if k==first: continue
			id=n.strategy.incite(n,k.y,k.x)
			if id: break
		if not id: continue
		check(n.balanced() and n.strategy.fronts[0].party.size()==count,"Conserva la columna y sus recursos")
		check(State.restore(State.capture(sim))!=null,"Carga "+label)
		for j in 90: sim.advance()
		check(n.balanced() and State.restore(State.capture(sim))!=null,"Continuidad "+label)
	print("GUERRA HEREDADA | errores ",errors)
	quit(int(errors>0))
