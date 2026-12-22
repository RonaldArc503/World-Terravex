extends "res://tests/royal_family.gd"

func succession_laws(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	var t:=n.towns[2]
	var h:Dictionary=c.houses[2]
	var dad:=resident(t,false,54)
	var mom:=resident(t,true,48)
	t.family._pair(t,dad,mom)
	enthrone(r,t,dad)
	t.family._birth(t,mom)
	t.family._birth(t,mom)
	var daughter:=t.people[dad.children[0]]
	var son:=t.people[dad.children[1]]
	if not daughter.female:
		var swap:=son
		son=daughter
		daughter=swap
	daughter.age=25
	son.age=22
	c.nobles[son.id].traits[c.LEAD]=100
	c.nobles[daughter.id].traits[c.LEAD]=0
	h.law=0
	c.councillors(r,t)
	check(h.heir==daughter.id,"Primogenitura · la hija mayor es heredera")
	h.law=1
	c.councillors(r,t)
	check(h.heir==son.id,"Preferencia masculina · el hijo pasa primero")
	h.law=2
	c.councillors(r,t)
	check(h.heir==son.id,"Elección familiar · prevalece el liderazgo")
	h.law=0
	retire(r,n,t,dad)
	check(r.seats[2].leader==daughter.id and h.rival==son.id,"La segunda candidatura disputa la coronación")
	retire(r,n,t,daughter)
	check(r.seats[2].leader==son.id and h.dynasty==dad.id,"Sucesión colateral al hermano")

func compare_policies(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	# Compare both cabinets after the archived campaign's truce expires.
	n.campaign.truce.fill(0)
	var t:=n.towns[0]
	while t.living.size()<72:
		if not sim.place(Sim.HUMAN,t.site.store): break
	t.guard.roster(t,n,true)
	var stock:=maxi(0,n._space(t,Town.GRAIN)-3)
	t.grain+=stock
	t.harvested+=stock
	traits(n,0,{c.AMBITION:10,c.AGGRESSION:0,c.EXPANSION:0,c.COURAGE:20,c.CAUTION:100,c.DIPLOMACY:100,c.GIVING:100})
	c.measure(n,0)
	var cautious:=c._offensive(n,0,1,c.cabinet(r,t))
	var peace:=State.restore(bytes_to_var(var_to_bytes(State.capture(sim))))
	if peace:
		peace.routes.realms.court.houses[0].next=0
		peace.routes.realms.court.decide(peace.routes,0)
	check(peace!=null and peace.routes.strategy.fronts.is_empty() and cautious==0.,"El mismo reino con gobierno pacífico evita la invasión")
	traits(n,0,{c.AMBITION:100,c.AGGRESSION:100,c.COURAGE:95,c.STRATEGY:95,c.EXPANSION:100,c.CAUTION:10,c.DIPLOMACY:8})
	var aggressive:=c._offensive(n,0,1,c.cabinet(r,t))
	print("Peso ofensivo · prudente ",cautious," · conquistador ",aggressive)
	check(aggressive>cautious,"La personalidad cambia la evaluación militar")
	var admin:int=c.houses[0].council[2]
	var stats:PackedByteArray=c.nobles[admin].traits
	stats[c.ADMIN]=0
	var first:=c.cabinet(r,t)[c.ADMIN]
	stats[c.ADMIN]=100
	check(c.cabinet(r,t)[c.ADMIN]>first,"Un administrador competente compensa al gobernante")

func _initialize():
	base=var_to_bytes(State.capture(region()))
	var a:=fixture()
	var b:=fixture()
	check(var_to_bytes(a.routes.realms.court.capture())==var_to_bytes(b.routes.realms.court.capture()),"Reproducibilidad de las cortes")
	succession_laws(a)
	compare_policies(b)
	print("LEYES | errores ",errors)
	quit(int(errors>0))
