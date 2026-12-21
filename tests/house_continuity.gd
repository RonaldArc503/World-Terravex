extends "res://tests/army.gd"

func _initialize():
	var sim:=load_war("casas")
	var n:=sim.routes
	var start:=sim.tick
	var audits:=0
	var restarts:=0
	for step in 3600:
		sim.advance()
		if step%160!=0: continue
		var actual:=Vector2i.ZERO
		var counted:=Vector2i.ZERO
		for t in n.towns:
			if t.number<n.realms.seats.size() and n.realms.lord(t.number)==t.number:
				var report:=n.census(t.number)
				counted+=Vector2i(report.total,report.army)
			for p in t.living:
				if p.service.health>0:
					actual.x+=1
					if p.service.unit: actual.y+=1
		if counted!=actual or not n.balanced():
			check(false,"Censo en %d · %s frente a %s"%[sim.tick,counted,actual])
			break
		audits+=1
		if step%640==0:
			var bytes:=var_to_bytes(State.capture(sim))
			var twin:=State.restore(bytes_to_var(bytes))
			if twin==null or var_to_bytes(State.capture(twin))!=bytes:
				check(false,"Reapertura en "+str(sim.tick))
				break
			restarts+=1
			print("Paso ",sim.tick," · ciudadanos ",actual.x," · soldados ",actual.y," · guerras ",n.strategy.wars.size())
	check(audits==23 and restarts==6,"Censos, soldados, recursos y guardados durante diez años del mundo")
	print("CONTINUIDAD DE CASAS | ",sim.tick-start," pasos · errores ",errors)
	quit(int(errors>0))
