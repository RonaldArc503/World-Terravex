extends "res://tests/court.gd"

func _prepare(sim:Sim):
	var n:=sim.routes
	for t in n.towns:
		while t.living.size()<45:
			if not sim.place(Sim.HUMAN,t.site.store): break
		t.guard.roster(t,n,true)
		var food:=maxi(0,n._space(t,Town.GRAIN)-3)
		t.grain+=food
		t.harvested+=food

func _allies(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	check(s.alliance(n,0,3),"Pacto con un reino vecino")
	var id:=s.declare(n,2,0,"Amenaza común",0,true,false)
	check(id!=0 and s.declare(n,3,2,"Socorro",id,true,false)==id,"Dos reinos combaten a un enemigo común")
	check(s.declare(n,3,1,"Otro frente",0,true,false)!=0 and s.mobilize(n,3,1,4),"Ofensiva inicial contra otro rival")
	check(s.mobilize(n,2,0,4),"Ataque a la capital aliada")
	s._relief_orders(n)
	var f:=s.siege(0)
	check(s.objective(n,3)==0 and s.siege(1).is_empty(),"Socorrer al aliado precede a la ofensiva")
	check(f.get("defenders",[]).any(func(who):return n.towns[0].people[who].village==3),"El aliado camina hacia la plaza sitiada")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Recarga del auxilio internacional")
	s.peace(n,2,3,"Retirada del aliado",true)
	s.normalize_orders(n)
	check(s.objective(n,3)==3 and f.get("defenders",[]).is_empty(),"La paz parcial retira a los auxiliares")

func _initialize():
	var sim:=region()
	var n:=sim.routes
	if not n.realms.court.active: n.realms.court.start(n)
	_prepare(sim)
	var s:=n.strategy
	var r:=n.realms
	_allies(State.restore(State.capture(sim)))
	check(r.pledge(1,0),"Aldea de la primera corona")
	s._realign(n,[1])
	var id:=s.declare(n,0,2,"Ensayo",0,true,false)
	var second:=s.declare(n,0,3,"Ensayo",0,true,false)
	check(id>0 and second>0,"Dos amenazas distintas")
	check(s.mobilize(n,0,2,4) and not s.mobilize(n,0,3,4),"No se divide un ejército al abrir otra guerra")
	check(s.mobilize(n,1,3,4) and s.objective(n,0)==2 and s.objective(n,1)==3,"Una corona, dos aldeas y dos objetivos simultáneos")
	if s.fronts.size()<2:
		quit(1)
		return
	for f in s.fronts:
		check(f.banner==n.towns[f.origin].guard.captain and f.party[0]==f.banner,"El capitán encabeza su propia unidad")
		var before:Array=f.party.duplicate()
		s.normalize_orders(n)
		check(f.party==before,"Una orden válida permanece sin reasignaciones")
	var data:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(data))
	check(copy!=null and data==var_to_bytes(State.capture(copy)),"Objetivos y formaciones sobreviven al guardado")
	# Once a front closes, its troops return home. A new attack on the
	# capital forces the other village to recall its own offensive.
	s.withdraw(n,s.fronts[0],"Fin del primer avance")
	check(s.mobilize(n,2,0,4),"Amenaza contra la capital")
	s._relief_orders(n)
	check(s.objective(n,1)==0 and s.siege(3).is_empty(),"La capital tiene prioridad sobre el ataque")
	var home:=s.siege(0)
	if not home.is_empty():
		check(home.defenders.any(func(i):return n.towns[0].people[i].village==1),"La aldea envía refuerzos a la capital")
		check(State.restore(State.capture(sim))!=null,"Guardado en pleno auxilio")
	check(s.mobilize(n,3,1,4),"Amenaza local")
	s._relief_orders(n)
	check(s.objective(n,1)==1 and not home.get("defenders",[]).any(func(i):return n.towns[0].people[i].village==1),"La defensa local prevalece sobre la capital")
	check(n.balanced() and State.restore(State.capture(sim))!=null,"Sin pérdidas al cambiar de orden")
	s.settle(n,id,-1)
	s.settle(n,second,-1)
	check(s.fronts.is_empty() and s.deployed.is_empty(),"Las tropas dejan su puesto al firmar la paz")
	print("ÓRDENES · errores ",errors)
	quit(int(errors>0))
