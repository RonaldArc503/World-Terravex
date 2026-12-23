extends "res://tests/strategic_war.gd"

const Rules=preload("res://simulation/civic_rules.gd")
const Sea=preload("res://tests/archipelago.gd")

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var t:=sim.town
	if n.mode!=n.IDLE: n.interrupt_journey()
	var count:=0
	var king:=t.people[r.king(0)]
	for p in t.living:
		if p==king: continue
		p.age=23 if count<Rules.COLONY_ADULTS-2 else 17
		count+=1
	king.age=30
	while count<Rules.COLONY_ADULTS-2:
		var adult:Town.Person=t.family._newcomer(t,false,23,0)
		t.family.arrivals+=1
		count+=1
	check(not n.colony_authorized(t),"Con 29 adultos no bastan los menores restantes")
	t.family._newcomer(t,false,23,0)
	t.family.arrivals+=1
	check(n.colony_authorized(t),"Treinta adultos y rey adulto en paz")
	var other:=t.living[-1]
	other.age=23
	king.age=17
	t.family._newcomer(t,false,23,0)
	check(not n.colony_authorized(t),"La regencia impide colonizar aun con suficientes adultos")
	king.age=30
	check(n.strategy.declare(n,0,1,"Prueba de colonización",0,true,false)>0 and not n.colony_authorized(t),"En guerra se suspende el envío")
	n.strategy.peace(n,0,1)
	check(n.colony_authorized(t),"La paz permite volver a explorar")
	var islands:=Sea.islands(Rules.COLONY_ADULTS)
	check(islands!=null and islands.routes.colony_authorized(islands.town),"La misma regla admite una expedición del océano editado")
	if islands:
		islands.routes.realms.seats[0].leader=-1
		check(not islands.routes.colony_authorized(islands.town),"Sin rey no hay expedición marítima")
	print("COLONIAS · errores ",errors)
	quit(int(errors>0))
