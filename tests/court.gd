extends "res://tests/strategic_war.gd"

var base:PackedByteArray

func fixture() -> Sim:
	var sim:=State.restore(bytes_to_var(base))
	var net:=sim.routes
	net.realms.court.start(net)
	for i in net.realms.seats.size(): net.realms.court.measure(net,i)
	return sim

func traits(net,i:int,values:Dictionary,level:=50):
	var r=net.realms
	var stats:PackedByteArray=r.court.nobles[r.seats[i].leader].traits
	stats.fill(level)
	for k in values: stats[k]=values[k]

func await_crown(n,i:int):
	var r=n.realms
	if not r.vacancies.has(i):
		check(false,"Debe existir un interregno")
		return
	var end:int=r.vacancies[i].y
	var t:Town=n.towns[i]
	var initial:=t.family.clock
	check(end-initial>=r.Rules.MONTH*r.Rules.MIN_MONTHS and end-initial<=r.Rules.MONTH*r.Rules.MAX_MONTHS,"Plazo de sucesión")
	# Isolate the succession clock from campaigns and economic updates.
	# Advance dates in the fixture without changing the simulation clock.
	r.vacancies[i]=Vector2i(r.vacancies[i].x,initial)
	r.sync(n.towns)
	# The normal regional tick refreshes the levy after the change of office.
	t.guard.enforce(t,n,true)

func aided(n:Routes,who:int,friend:int,foe:int) -> bool:
	for f in n.strategy.fronts:
		if f.phase==n.strategy.RETURN: continue
		if f.origin==who and f.dest==foe: return true
		if f.dest==friend and f.defenders.any(func(id):return n.towns[0].people[id].village==who): return true
	return false

func roundtrip(sim:Sim,label:String):
	var data:=var_to_bytes(State.capture(sim))
	FileAccess.open("res://build/lab/165/"+label+".bin",FileAccess.WRITE).store_buffer(data)
	var copy:=State.restore(bytes_to_var(data))
	check(copy!=null and var_to_bytes(State.capture(copy))==data,"H · "+label)
	if not copy: return
	for step in 20:
		sim.advance()
		copy.advance()
	check(var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)) and sim.routes.balanced(),"H · continuidad de "+label)

func conquest(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	traits(n,0,{c.AMBITION:100,c.AGGRESSION:100,c.COURAGE:95,c.STRATEGY:95,c.EXPANSION:100,c.CAUTION:10,c.DIPLOMACY:8})
	var t:=n.towns[0]
	while t.living.size()<72:
		if not sim.place(Sim.HUMAN,t.site.store): break
	t.guard.roster(t,n,true)
	var stock:=maxi(0,n._space(t,Town.GRAIN)-3)
	t.grain+=stock
	t.harvested+=stock
	c.houses[0].prestige=r.Rules.PRESTIGE_WAR
	for j in [1,2,3]:
		var k:=r.pair(0,j)
		r._change(k,t.family.clock,-70-r.ties[k].score,"rivalidad")
	c.measure(n,0)
	for j in 5:
		c.houses[0].next=0
		c.decide(n,0)
		if not n.strategy.fronts.is_empty(): break
		for step in 90: sim.advance()
	check(n.strategy.fronts.size()>0,"A · conquista con una columna real")
	if n.strategy.fronts.is_empty(): return
	var f:Dictionary=n.strategy.fronts[0]
	var w:Dictionary=n.strategy.wars[f.war]
	print("A · ",w.name," · ",w.objective," · movilizados ",w.mustered)
	check(w.initiator==0 and w.mustered>=2 and f.party.size()==w.mustered,"A · iniciador y combatientes")
	roundtrip(sim,"campaña")
	var start:=n.towns[0].people[f.party[0]].current
	for step in 580:
		sim.advance()
		if f.phase==n.strategy.MARCH and n.towns[0].people[f.party[0]].current.distance_to(start)>6.: break
	check(f.phase==n.strategy.MARCH,"A · las tropas marchan")
	var bad:=State.capture(sim)
	bad.region.realms.court.nobles[r.seats[0].leader].traits[0]=101
	check(State.restore(bad)==null,"H · rechaza rasgos corruptos")

func coalition(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	for i in [0,1,2,3]:
		traits(n,i,{c.DIPLOMACY:100,c.HONOUR:100,c.FIDELITY:95,c.CAUTION:100,c.AGGRESSION:0})
		c.houses[i].influence=95 if i==0 else 28
		c.houses[i].power=50 if i==0 else 8
		c.houses[i].prestige=r.Rules.PRESTIGE_CREATE
		c.houses[i].next=0
	c.decide(n,1)
	check(not c.accords.is_empty(),"B · la casa amenazada solicita ayuda")
	for i in [2,3]:
		c.houses[i].next=0
		c.decide(n,i)
	var defenders:=[]
	for k in c.accords:
		if c.accords[k].kind==c.SHIELD: defenders.append(k)
	print("C · pactos ",defenders)
	check(defenders.size()>=2,"C · coalición por amenaza compartida")
	if defenders.is_empty(): return
	var k:Vector2i=defenders[0]
	check(n.strategy.declare(n,k.x,k.y,"Ruptura inválida")==0,"C · respeto del pacto")
	var war:=n.strategy.declare(n,0,k.x,"Ataque a un aliado",0,true)
	if war:
		n.strategy._council(n,n.strategy._assess(n))
		check(n.strategy.enemies.has(r.pair(0,k.y)) and aided(n,k.y,k.x,0),"C · auxilio militar ante agresión")
	else: check(false,"C · agresión de control")
	roundtrip(sim,"coalición")

func succession(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	var t:=n.towns[0]
	var prior:Town.Person
	for p in t.living:
		if p.booked or p.service.alert or p.cargo!=t.EMPTY or p.female or p.due or p.service.unit: continue
		if p.age>=24 and not p.children.is_empty(): prior=p;break
	if not prior:
		check(false,"D · falta un progenitor")
		return
	var seat:Dictionary=r.seats[0]
	var old:int=seat.leader
	seat.leader=prior.id
	seat.since=t.family.clock
	c.install(r,t,old,"elección")
	traits(n,0,{c.AGGRESSION:0,c.GIVING:100,c.DIPLOMACY:100,c.CAUTION:100})
	var h:Dictionary=c.houses[0]
	h.law=0
	c.govern(n,0)
	var prior_tax:int=h.tax
	var list:=c.successors(t,prior.id,true)
	if list.is_empty(): check(false,"D · falta heredero");return
	var heir:=t.people[list[0].y]
	c._identity(t,heir.id,h.dynasty,0)
	var v:PackedByteArray=c.nobles[heir.id].traits
	for k in [c.AGGRESSION,c.EXPANSION,c.AMBITION]: v[k]=100
	v[c.CONTROL]=100
	v[c.GREED]=85
	v[c.GIVING]=10
	print("D · ",prior.first_name," → ",heir.first_name," · edad ",heir.age)
	var lineage:int=h.dynasty
	t.guard.interrupt(t,prior)
	t.retire(prior)
	t.family.deaths+=1
	t.family.house(t)
	r.sync(n.towns)
	await_crown(n,0)
	check(seat.leader==heir.id and h.dynasty==lineage and "Agresión" in c.personality(v),"D · herencia y cambio de personalidad")
	if heir.age<18: check(h.regent>=0,"D · regencia")
	check(h.log.any(func(event):return event[1]==prior.id and event[2].begins_with("Fallece")),"D · la crónica identifica al fallecido")
	check(h.tax==prior_tax,"D · se conserva la política hasta la audiencia")
	roundtrip(sim,"sucesión")
	for step in 360:
		sim.advance()
		if h.tax!=prior_tax: break
	print("D · tasa de tributo ",prior_tax," → ",h.tax)
	check(h.tax>prior_tax and t.priority==h.goal,"D · el heredero modifica la política en la audiencia")

func generations(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	var t:=n.towns[1]
	var h:Dictionary=c.houses[1]
	var id:int=h.dynasty
	var rulers:=[]
	for era in 2:
		var p:=t.people[r.seats[1].leader]
		rulers.append(p.first_name)
		if p.cargo!=Town.EMPTY or p.booked or p.due or p.service.alert: break
		t.guard.interrupt(t,p)
		t.retire(p)
		t.family.deaths+=1
		t.family.house(t)
		r.sync(n.towns)
		await_crown(n,1)
		c.measure(n,1)
		c.govern(n,1)
		if not h.empire: break
	rulers.append(t.people[r.seats[1].leader].first_name)
	print("F · gobernantes ",rulers," · dinastía ",h.dynasty," / ",id)
	check(h.reigns.size()>=3 and h.empire and h.reigns[-2].end>=0 and h.dynasty==id,"F · transición de tres gobernantes en el imperio")
	roundtrip(sim,"corona imperial")

func empire(sim:Sim):
	var n:=sim.routes
	var r:=n.realms
	var c:=r.court
	traits(n,1,{c.AMBITION:95,c.EXPANSION:85,c.ADMIN:100,c.LEAD:99,c.GIVING:80})
	for i in [0,2,3]:
		check(c.agree(n,i,1,c.OATH),"F · vasallaje voluntario de "+str(i))
		n.campaign.truce[i]=0
	c.measure(n,1)
	c.govern(n,1)
	var h:Dictionary=c.houses[1]
	print("F · territorio ",h.land," · influencia ",h.influence," · reconocimiento ",h.recognized)
	check(h.empire and n.total()==n.census(1).total,"F · imperio reconocido por sus casas")
	FileAccess.open("res://build/lab/165/imperio.bin",FileAccess.WRITE).store_buffer(var_to_bytes(State.capture(sim)))
	var dynasty:=State.restore(bytes_to_var(var_to_bytes(State.capture(sim))))
	if dynasty: generations(dynasty)
	else: check(false,"F · lectura del imperio")
	var tax:=c._pay(n,0,1,2)
	check(tax>0 and n.balanced(),"F · tributo real y balance")
	h.stability=8
	h.legitimacy=12
	for i in [0,2]: n.campaign.autonomy[i]=112
	c.govern(n,1)
	check(not h.empire,"F · caída por crisis")
	while sim.tick%360: sim.advance()
	check(n.strategy.rebellions.has(0) and r.crown_of(2)==0 and n.strategy.enemies.has(r.pair(0,1)),"E · dos casas rebeldes en un mismo reino y guerra")
	check(n.strategy.fronts.size()>=2,"E · ejércitos de la guerra civil")
	roundtrip(sim,"rebelión")

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/165"))
	var sim:=region()
	var n:=sim.routes
	for i in n.towns.size():
		n.campaign.truce[i]=0
		var t:=n.towns[i]
		print(i," · ",t.living.size()," personas · grano ",t.grain," · caben ",n._space(t,Town.GRAIN)," · soldados ",n.census(i).army)
	n.territory._politics(n)
	base=var_to_bytes(State.capture(sim))
	check(State.restore(bytes_to_var(base))!=null,"H · base anterior")
	coalition(fixture())
	empire(fixture())
	succession(fixture())
	conquest(fixture())
	print("CORTES | errores ",errors)
	quit(int(errors>0))
