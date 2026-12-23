extends "res://tests/civic_orders.gd"

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var s:=n.strategy
	if not r.court.active: r.court.start(n)
	_prepare(sim)
	var h:=n.heraldry
	h.sync(n)
	var first:=h.original(0)
	var second:=h.original(1)
	check(first!=second and h.visible(0)==first,"Colores fundacionales separados")
	check(s.alliance(n,0,1),"Alianza voluntaria")
	h.sync(n)
	var shared:=h.visible(0)
	var name:=h.alliance_name(0)
	check(shared!=first and shared!=second and shared==h.visible(1) and not name.is_empty() and name==h.alliance_name(1),"Nombre y color propios de alianza")
	check(not h.sync(n),"Consulta repetida sin cambio de revisión")
	h.show_original=true
	h.sync(n)
	check(h.visible(0)==first and h.visible(1)==second,"Vista original")
	h.show_original=false
	h.sync(n)
	check(h.visible(1)==shared,"Volver a vista de alianza")
	var snap:=State.capture(sim)
	var resumed:=State.restore(snap)
	check(resumed!=null and resumed.routes.heraldry.visible(1)==shared and resumed.routes.heraldry.alliance_name(0)==name,"Identidad persistente")
	var id:=s.incite(n,2,3)
	check(id>0 and s.alliance(n,0,2) and s.alliance(n,0,3),"Tratados cruzados admitidos")
	h.sync(n)
	check(h.visible(2)!=h.visible(3) and h.visible(0)==shared,"Los enemigos de un aliado común no comparten bloque")
	for i in [2,3,1]:
		var k:=r.pair(0,i)
		r.court.cancel(n,k)
		h.sync(n)
	check(h.visible(0)==first and h.visible(1)==second and h.alliance_name(0).is_empty(),"Disolución y recuperación exacta")
	snap.region.heraldry.colors[1]=snap.region.heraldry.colors[0]
	check(State.restore(snap)==null,"Rechazar colores fundacionales duplicados")
	if resumed:
		n=resumed.routes
		r=n.realms
		h=n.heraldry
		r.pledge(2,0)
		n.strategy._realign(n,[2])
		n.sovereignty.relocate(n,0,2)
		h.sync(n)
		check(h.original(2)==first and h.visible(2)==shared and h.alliance_name(2)==name,"La alianza y el color siguen a la nueva sede")
	print("HERÁLDICA · errores ",errors)
	quit(int(errors>0))
