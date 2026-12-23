extends "res://tests/court.gd"

func resident(t:Town,female:bool,age:int) -> Town.Person:
	var p:Town.Person=t.family._newcomer(t,female,age,0)
	t.family.arrivals+=1
	t.family.house(t)
	return p

func enthrone(r,t:Town,p:Town.Person):
	var s:Dictionary=r.seats[t.number]
	var old:int=s.leader
	s.leader=p.id
	s.since=t.family.clock
	r.court.install(r,t,old,"elección de la casa")
	r.court.houses[t.number].law=0

func retire(r,n,t:Town,p:Town.Person):
	t.guard.interrupt(t,p)
	t.retire(p)
	t.family.deaths+=1
	t.family.house(t)
	r.sync(n.towns)
	await_crown(n,t.number)

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	c.start(n)
	var a:=n.towns[0]
	var b:=n.towns[1]
	for t in n.towns:
		print(t.number," · plazas libres ",t.family.beds(t)-t.family.expected(t))
		if t!=a and t.family.beds(t)-t.family.expected(t)>b.family.beds(b)-b.family.expected(b): b=t
	var j:=b.number
	var dad:=resident(a,false,54)
	var mom:=resident(a,true,46)
	a.family._pair(a,dad,mom)
	enthrone(r,a,dad)
	a.family._birth(a,mom)
	var traveller:Town.Person=a.people.back()
	traveller.age=22
	traveller.born=a.family.clock-22*c.YEAR
	traveller.birthday=a.family.clock+a.family.interval(22)
	var spouse:=resident(b,not traveller.female,23)
	enthrone(r,b,spouse)
	var k:=r.pair(0,j)
	r._change(k,a.family.clock,24-r.ties[k].score,"embajada")
	print("Destino ",j," · estado ",n.mode," · vía ",n.road(0,j)," · plazas ",b.family.beds(b)-b.family.expected(b))
	check(c.agree(n,0,j,c.WEDDING),"Compromiso entre adultos")
	if c.promise.x<0: quit(1);return
	check(c.promise==Vector2i(traveller.id,spouse.id),"Prometidos identificados")
	for tick in 500:
		sim.advance()
		if n.leg==n.OUT or c.promise.x<0: break
	roundtrip(sim,"viaje nupcial")
	for tick in 1200:
		sim.advance()
		if c.promise.x<0: break
	print(c.houses[j].log.slice(-3))
	check(traveller.village==j and traveller.partner==spouse.id and c.pact_name(k)==c.WEDDING,"Boda después del recorrido")
	check(r.seats[j].capital==j and r.seats[0].capital==0,"Dos coronas independientes")
	if traveller.partner!=spouse.id: quit(1);return
	b.family._birth(b,traveller if traveller.female else spouse)
	var child:Town.Person=b.people.back()
	var h:Dictionary=c.houses[j]
	var dynasty:int=h.dynasty
	check(h.heir==child.id and c.nobles[child.id].dynasty==dynasty,"Nacimiento e identidad del heredero")
	for step in 360:
		if not spouse.booked and spouse.cargo==Town.EMPTY and spouse.task==Town.IDLE: break
		sim.advance()
	check(spouse.cargo==Town.EMPTY and not spouse.booked,"El progenitor ha terminado el trabajo")
	retire(r,n,b,spouse)
	check(r.seats[j].leader==child.id and h.regent>=0,"Minoría de edad y regencia")
	roundtrip(sim,"regencia")
	child.age=17
	child.birthday=b.family.clock+1
	sim.advance()
	check(h.regent<0 and child.age==18,"El heredero asume el gobierno al cumplir 18")
	c.councillors(r,a)
	var rival:=State.restore(bytes_to_var(var_to_bytes(State.capture(sim))))
	if rival:
		var other:=rival.routes.realms.court
		other.houses[j].law=2
		other._heritage(rival.routes,j)
		check(other.claims.has(Vector2i(j,0)) and rival.routes.realms.seats[0].capital==0,"La ley electiva deja una reclamación")
	else: check(false,"Herencia pendiente")
	h.legitimacy=78
	c.houses[0].stability=75
	r._change(k,a.family.clock,66-r.ties[k].score,"aceptación",true)
	c._heritage(n,j)
	check(r.seats[0].capital==j,"Unión por herencia legítima y aceptada")
	roundtrip(sim,"unión por herencia")
	print("FAMILIA REAL | errores ",errors)
	quit(int(errors>0))
