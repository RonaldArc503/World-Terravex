extends "res://tests/strategic_war.gd"

func _sum(n) -> int:
	var residents:=0
	for i in n.realms.seats.size():
		if n.realms.lord(i)==i: residents+=n.census(i).total
	return residents

func _copy(sim:Sim,label:String) -> Sim:
	var data:=var_to_bytes(State.capture(sim))
	var other:=State.restore(bytes_to_var(data))
	check(other!=null and data==var_to_bytes(State.capture(other)) and other.routes.balanced(),label)
	return other

func _oath(n,house:int,cap:int):
	n.realms.pledge(house,cap)
	n.strategy._realign(n,n.realms.branch(house))

func _hierarchy(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	var original:=n.total()
	var identity:=[r.seats[2].leader,n.towns[2].stock,n.towns[2].culture.group,n.territory.colors[2]]
	_oath(n,3,2)
	var old:=n.census(2).total as int
	var own:=n.census(0).own as int
	var id:=s.declare(n,0,2,"Conquista")
	s.transfer(n,s.wars[id],2,0)
	check(n.census(0).total==own+old and n.census(2).total==old and n.census(0).houses==2 and _sum(n)==original,"Anexión de dos niveles sin duplicación")
	check(r.lord(3)==2 and r.seats[3].capital==0 and n.campaign.loyalty(2)<60 and identity==[r.seats[2].leader,n.towns[2].stock,n.towns[2].culture.group,n.territory.colors[2]],"Identidad, liderazgo y recursos")
	check(n.census(0).army==n.census(0).own_army+n.census(2).army and n.census(0).army<n.census(0).total,"Civiles y soldados separados")
	_copy(sim,"Árbol de casas y ocupación persistentes")
	var bad:=State.capture(sim)
	bad.region.realms.lords[2]=3
	check(State.restore(bad)==null,"Rechazo de ciclo de vasallaje")
	s.declare(n,0,1,"Leva")
	n.campaign.autonomy[2]=85
	r.revision+=1
	check(not s.mobilize(n,2,1,4) and not s.mobilize(n,3,1,3) and n.census(0).capacity<=n.census(0).own_army,"Una rama desleal rechaza la leva")
	n.campaign.autonomy[2]=14
	r.revision+=1
	check(s.mobilize(n,2,1,4) and s.fronts[0].crown==0 and s.fronts[0].origin==2,"Leva leal bajo la corona y con identidad local")
	_copy(sim,"Leva sin duplicar residentes")
	s.peace(n,0,1)
	check(s.fronts.is_empty() and s.deployed.is_empty(),"La paz deshace una reunión sin combate")
	n.campaign._breakaway(r,2,n.towns[0].family.clock)
	s._realign(n,[2,3])
	check(n.census(0).total==own and n.census(2).total==old and _sum(n)==original,"Separación con sus tierras y censo íntegro")
	var t:=n.towns[2]
	var p:=t.new_resident(0)
	check(n.census(2).total==old+1,"Alta en el censo local y agregado")
	t.retire(p)
	check(n.census(2).total==old,"Baja inmediata")

func civil(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	for i in [0,2,3]:
		_oath(n,i,1)
		n.campaign.autonomy[i]=99 if i!=3 else 0
		n.campaign.truce[i]=0
	check(n.census(1).total==n.total(),"Un solo reino con cuatro casas")
	while sim.tick%360!=0: sim.advance()
	print("Lealtad y frentes ",n.campaign.autonomy," ",s.rebellions," ",s._assess(n))
	check(s.rebellions.has(0) and s.rebellions.has(2) and s.rebellions[0][2]==s.rebellions[2][2],"Dos casas se alzan en la misma guerra civil")
	check(s.relation(n,0,2)=="Alianza" and r.lord(3)==1 and not s.enemies.has(Vector2i(0,2)),"Pacto rebelde y casa fiel")
	check(_sum(n)==n.total() and n.territory.crowns[0]==0 and n.territory.crowns[2]==2,"Rebeldes con color propio y sin tributo")
	return sim

func _civil(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	civil(sim)
	if s.rebellions.size()<2: return
	var copy:=_copy(sim,"Restauración de la guerra civil y de los juramentos")
	if not copy: return
	var f:=FileAccess.open("res://build/lab/casas/civil.bin",FileAccess.WRITE)
	f.store_buffer(var_to_bytes(State.capture(sim)))
	f.close()
	var bad:=State.capture(sim)
	bad.region.strategy.rebellions[0][0]=3
	check(State.restore(bad)==null,"Rechazo de rebelión ajena a la guerra")
	var civil_id:int=s.rebellions[0][2]
	var color:=n.territory.colors[0]
	s.peace(n,0,1,"Independencia reconocida")
	check(r.lord(0)==0 and not s.rebellions.has(0) and s.rebellions.has(2) and n.territory.colors[0]==color,"Independencia de una casa sin cerrar la otra guerra")
	s.transfer(n,s.wars[civil_id],2,1)
	check(not s.rebellions.has(2) and r.lord(2)==1 and _sum(n)==n.total(),"Rebelión sofocada con recuento de supervivientes")
	_copy(sim,"Reapertura tras una separación y una rendición")
	var m:=copy.routes
	m.strategy.transfer(m,m.strategy.wars[civil_id],1,0)
	check(m.realms.lord(1)==0 and m.realms.seats[3].capital==0 and m.strategy.rebellions.is_empty() and _sum(m)==m.total(),"Una casa rebelde toma la capital y gobierna a sus vasallos")
	_copy(copy,"Reapertura tras cambio de dinastía")
	var ongoing:=State.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/casas/civil.bin")))
	var assisted:=false
	for step in 850:
		ongoing.advance()
		var active:=ongoing.routes
		for front in active.strategy.fronts:
			for unit in front.defenders:
				if active.towns[0].people[unit].village!=3: continue
				assisted=true
		if assisted: break
	check(assisted,"Una casa leal acude a defender la capital")
	if assisted: _copy(ongoing,"Refuerzos en tránsito persistentes")

func _foreign(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	_oath(n,2,1)
	n.campaign.autonomy[2]=100
	n.campaign.truce[2]=0
	r._change(r.pair(0,2),sim.tick,55,"pacto fronterizo")
	var external:=s.declare(n,3,1,"Invasión exterior")
	s.uprisings(n,[2])
	check(s.rebellions.has(2) and s.wars.size()==2 and s.wars.has(external),"Guerra exterior y civil simultáneas")
	s._council(n,s._assess(n))
	check(s.relation(n,0,2)=="Alianza" and s.relation(n,0,1)=="Guerra activa","Una potencia extranjera acude al pacto rebelde")
	_copy(sim,"Guardar la alianza rebelde y varios conflictos")

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/casas"))
	var sim:=region()
	var clone:=State.restore(State.capture(sim))
	_foreign(State.restore(State.capture(sim)))
	_hierarchy(clone)
	_civil(sim)
	print("CASAS | errores ",errors)
	quit(int(errors>0))
