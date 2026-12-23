extends "res://tests/war_save.gd"
const Rules=preload("res://simulation/civic_rules.gd")

func _initialize():
	var sim:=Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var n:=sim.routes
	var t:=sim.town
	var g:=t.guard
	sim.advance()
	check(Rules.quota(100,100,-1)==35 and Rules.quota(100,100,5)==46,"35 sin jefe y 46 con guerra 5")
	while t.living.size()<15: sim.place(Sim.HUMAN,t.site.store)
	g.roster(t,n,true)
	check(n.census(0).army==0,"Una urgencia no supera el umbral de quince")
	while t.living.size()<100: sim.place(Sim.HUMAN,t.site.store)
	g.roster(t,n,true)
	var size:=n.census(0).army as int
	check(size==g.limit(t,n) and size>0 and g.captain>=0,"Leva y capitán con cien adultos")
	# Model an old save whose draft predates both the cap and captain.
	for p in t.living:
		if not p.service.unit and not n.has_office(0,p.id):
			g.interrupt(t,p)
			g.enlist(p,0)
	var data:=State.capture(sim)
	data.region.army.erase("captains")
	check(n.census(0).army>size,"El caso antiguo realmente excede el cupo")
	var loaded:=State.restore(data)
	check(loaded!=null,"Cargar el ejército antiguo")
	if loaded:
		var b:=loaded.town
		check(b.living.size()==100 and loaded.routes.census(0).army==size,"Licenciar sin borrar residentes")
		check(loaded.routes.balanced() and State.restore(State.capture(loaded))!=null,"Guardar tras la migración")
	var first:=t.people[g.captain]
	var other:State.Town.Person=t.living.back()
	for p in t.living:
		if p!=first and p.service.unit:
			p.current=Vector3(9,0,0)
			other=p
	first.current=Vector3.ZERO
	other.current=Vector3(.1,0,0)
	t.retire(first)
	check(g.captain==other.id,"El soldado más cercano sustituye al capitán caído")
	print("RECLUTAMIENTO · errores ",errors)
	quit(int(errors>0))

