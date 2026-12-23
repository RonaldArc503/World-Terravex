extends "res://tests/strategic_war.gd"

func _initialize():
	var sim:=region()
	var n:=sim.routes
	if n.mode!=n.IDLE: n.interrupt_journey()
	var a:=n.towns[0]
	var b:=n.towns[1]
	var c:=n.towns[2]
	var other:=n.towns[3]
	check(n.realms.pledge(1,0) and n.realms.pledge(2,1),"Dos niveles de vasallaje")
	n.strategy._realign(n,[1,2])
	while a.living.size()+b.living.size()+c.living.size()<3999:
		if not sim.place(Sim.HUMAN,a.site.store):
			check(false,"Poblar hasta 3999")
			quit(1)
			return
	check(n.growth_room(0)==1 and n.growth_room(2)==1,"3999 vivos comparten una plaza")
	check(sim.can_place(Sim.HUMAN,c.site.store) and sim.place(Sim.HUMAN,c.site.store),"Admitir al humano 4000 en un vasallo indirecto")
	var before:=a.people.size()
	for t in [a,b,c]:
		check(sim.human_limit_reached(t.site.store) and not sim.can_place(Sim.HUMAN,t.site.store) and not sim.place(Sim.HUMAN,t.site.store),"Cerrar colocación en "+str(t.number))
	check(a.people.size()==before and n.census(0).total==4000,"4000 vivos, sin añadir registros rechazados")
	check(sim.place(Sim.HUMAN,other.site.store),"Otra corona puede crecer")
	check(sim.can_place(0,a.site.store),"La fauna conserva su colocación")
	check(a.family.growth_limit(a,0,0).contains("4000"),"La guía indica el límite del reino")
	check(n.migration_room(3,1)==0 and n.migration_room(1,2)>0,"Rechazar inmigración externa y permitir mudanzas internas")
	check(not n.realms.pledge(3,1) and n.realms.crown_of(3)==3,"No absorber otra corona por encima del límite")
	var restored:=State.restore(State.capture(sim))
	check(restored!=null,"Guardar y cargar en el límite")
	if restored:
		conquest(restored)
		foundations(restored)
	legacy(sim)
	natural(sim)
	print("LÍMITE DE POBLACIÓN · errores ",errors)
	quit(int(errors>0))

func conquest(sim:Sim):
	var n:=sim.routes
	var id:=n.strategy.incite(n,0,3)
	check(id>0,"Abrir guerra al alcanzar el límite")
	if not id: return
	n.strategy.transfer(n,n.strategy.wars[id],3,0)
	check(n.strategy.pending_annexations.get(3)==id and n.realms.crown_of(3)==3 and n.census(0).total==4000,"Ocupación sin rebasar el cupo")
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and copy.routes.strategy.pending_annexations.get(3)==id,"Recarga de la ocupación pendiente")
	if not copy: return
	var region:=copy.routes
	var t:=region.towns[0]
	for j in region.towns[3].living.size():
		t.retire(t.living.back())
		t.family.deaths+=1
	region.strategy.review(region)
	check(region.strategy.pending_annexations.is_empty() and region.realms.crown_of(3)==0 and region.census(0).total==4000,"Anexión automática al liberar cupo")
	check(State.restore(State.capture(copy))!=null,"Recarga de la anexión aplazada")

func foundations(sim:Sim):
	const Pioneers=preload("res://tests/pioneers.gd")
	var n:=sim.routes
	var a:=sim.town
	var pos:=Pioneers.far_cell(sim,false,true)
	if pos==Town.Site.NONE or not sim.place(Sim.HUMAN,pos):
		check(false,"Fundar otro reino desde el mapa")
		return
	var index:=n.towns.size()-1
	check(n.realms.crown_of(index)==index and n.growth_room(index)==3999,"Fundación independiente con su propio límite")
	var spot:=Pioneers.far_cell(sim,false,true)
	var site:=Sim.PioneerSite.survey(sim.eco,spot) if spot!=Town.Site.NONE else null
	if not site:
		check(false,"Encontrar espacio para una colonia")
		return
	# Exercise the final transfer of an expedition, with the origin at 4000.
	var target:=n._settlement(a,site)
	var group:Array[int]=[a.living[-1].id,a.living[-2].id,a.living[-3].id,a.living[-4].id]
	n._plan(n.FOUND,0,target.number,group)
	n._settle()
	check(target.living.size()==4 and n.census(0).total==4000 and n.realms.crown_of(target.number)==0,"Repartir los mismos habitantes al fundar una colonia")
	check(not sim.place(Sim.HUMAN,spot),"La colonia comparte el límite de su corona")

func legacy(sim:Sim):
	var a:=sim.town
	# Simulate a pre-limit save with one more adult than the current rules allow.
	var p:Town.Person=a.family._newcomer(a,true,24,0)
	a.family.arrivals+=1
	p.home=-1
	var restored:=State.restore(State.capture(sim))
	check(restored!=null and restored.routes.census(0).total==4001 and restored.town.people[p.id].alive,"Conservar los 4001 habitantes de una partida antigua")
	if restored:
		check(not restored.place(Sim.HUMAN,a.site.store),"Pausar el crecimiento del reino sobrepoblado")
		var n:=restored.routes
		var traveller:Town.Person=n.towns[3].living.back()
		var group:Array[int]=[traveller.id]
		n._plan(n.MOVE,3,1,group)
		n.leg=n.OUT
		n._settle()
		check(n.mode==n.IDLE and not traveller.booked and traveller.village==3 and n.towns[1].arrivals_due==0,"Cancelar una mudanza antigua sin perder a quien viajaba")
	a.retire(p)
	a.family.deaths+=1

func natural(sim:Sim):
	var n:=sim.routes
	var a:=n.towns[0]
	var b:=n.towns[1]
	var c:=n.towns[2]
	var f:=b.family
	var dead:Town.Person=a.living.back()
	a.retire(dead)
	a.family.deaths+=1
	check(n.growth_room(1)==1 and n.migration_room(3,1)==1 and sim.can_place(Sim.HUMAN,c.site.store),"Una baja libera exactamente una plaza")
	var group:Array[int]=[n.towns[3].living.back().id]
	n._plan(n.MOVE,3,2,group)
	check(not sim.place(Sim.HUMAN,a.site.store),"Una mudanza externa reserva la última plaza")
	n._finish()
	check(n.growth_room(0)==1,"Cancelar el viaje libera la reserva")
	# Start a new cohort in isolation from the archived pregnancies.
	for t in [a,b,c]:
		for p in t.living: p.due=0
		t.family.widows.clear()
	# Swap two newcomers for a fed, childless couple. A crowded archive
	# need not contain any pair that meets today's fertility conditions.
	for female in [true,false]:
		a.retire(a.living.back())
		a.family.deaths+=1
		var newcomer=f._newcomer(b,female,22,0)
		newcomer.appetite=0.
		f.arrivals+=1
	f._pair(b,b.living[-2],b.living[-1])
	check(n.growth_room(1)==1,"La pareja ocupa las mismas dos plazas")
	for step in 6:
		f._decide(b)
		if f.pending_births(b)>0: break
		f.clock+=60
	check(f.pending_births(b)==1 and n.growth_room(2,true)==0,"Sólo una gestación entre todas las aldeas")
	if not f.pending_births(b): return
	var mom:Town.Person=b.living.filter(func(p):return p.due>0)[0]
	check(sim.place(Sim.HUMAN,c.site.store),"Última plaza ocupada durante el embarazo")
	f.clock=mom.due-1
	var births:=f.births
	f.advance(b)
	check(f.births==births and mom.due>f.clock and n.census(0).total==4000,"Aplazar el nacimiento sin perder la gestación")
	c.retire(c.living.back())
	c.family.deaths+=1
	f.clock=mom.due-1
	f.advance(b)
	check(f.births==births+1 and not mom.due and n.census(0).total==4000,"Retomar el nacimiento tras una baja en otra aldea")
