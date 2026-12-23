extends "res://tests/strategic_war.gd"

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var s:=n.strategy
	if not r.court.active: r.court.start(n)
	r.sync(n.towns)
	check(r.pledge(1,0) and r.pledge(2,1),"Vasallaje en dos niveles")
	s._realign(n,[1,2])
	var king:int=r.king(0)
	check(king>=0 and r.chief(0)>=0 and king!=r.chief(0),"Corona y jefatura distintas")
	var target:=n.sovereignty.successor(n,0)
	var other:=2 if target==1 else 1
	check(target in [1,2] and n.sovereignty._buildings(n.towns[target])>=n.sovereignty._buildings(n.towns[other]),"Más edificios eligen la sede")
	var id:=s.declare(n,0,3,"Prueba de traslado",0,true,false)
	n.sovereignty.relocate(n,0,target)
	r.sync(n.towns)
	check(id>0 and s.enemies.get(r.pair(target,3))==id and not s.at_war(0),"El conflicto sigue a la corona")
	check(r.crown_of(other)==target and r.crown_of(target)==target and r._valid_lords(r.lords),"Capital válida, sin ciclo de vasallaje")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Recarga tras el traslado con guerra")
	n.sovereignty.extinguish(n,target)
	check(not s.wars.has(id) and not s.at_war(target),"Se archivan las guerras de una corona extinguida")
	check(State.restore(State.capture(sim))!=null,"Recarga tras el fin del conflicto")
	print("CAPITALES · errores ",errors)
	quit(int(errors>0))
