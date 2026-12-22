extends "res://tests/army.gd"

func _clearing(sim:Sim,skip:=Town.Site.NONE) -> Vector2i:
	var t:=sim.town
	for y in range(-20,21):
		for x in range(-20,21):
			var c:=t.site.store+Vector2i(x,y)
			if skip!=Town.Site.NONE and c.distance_squared_to(skip)<150: continue
			if c.distance_squared_to(t.site.store)<160 or sim.host(c)!=t: continue
			var ready:=true
			for yy in range(-2,3):
				for xx in range(-2,3):
					if not sim.nav.site(c+Vector2i(xx,yy)): ready=false
			if ready: return c
	return Town.Site.NONE

func _scene(sim:Sim,c:Vector2i,ring:bool) -> Town.Person:
	sim.place(Sim.HUMAN,c)
	sim.place(Sim.DEER,c)
	var p:=sim.town.people.back() as Town.Person
	p.remaining=20
	sim.animals[-1].until=20
	for offset in Sim.Trails.DIRS:
		var v:Vector2i=c+offset
		sim.eco._add(v,0,true)
		sim.wild.light(sim,v)
		if not ring: break
	return p

func _sample(label:String,sim:Sim,c:Vector2i):
	var dir:="res://build/lab/1652/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var file:=FileAccess.open(dir+label+".bin",FileAccess.WRITE)
	file.store_buffer(var_to_bytes([c,State.capture(sim)]))

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),0,true)
	var c:=_clearing(sim)
	var other:=_clearing(sim,c)
	if c==Town.Site.NONE or other==Town.Site.NONE:
		push_error("Falta un claro de prueba")
		quit(1)
		return
	var free:=_scene(sim,c,false)
	var trapped:=_scene(sim,other,true)
	var risk:=sim.wild.risk
	for i in 5: sim.advance()
	check(free.walking() and sim.animals[0].action==Sim.FLEE,"Vecino y ciervo huyen por la salida libre")
	check(risk.burns.size()==4 and trapped.service.health<100,"Exposición y quemaduras visibles")
	check(not trapped.walking() and sim.animals[1].action!=Sim.FLEE,"El cerco de árboles impide escapar")
	_sample("huida",sim,c)
	var save:=State.capture(sim)
	var twin:=State.restore(save.duplicate(true))
	check(twin!=null,"Restaurar durante la huida")
	var bad:=save.duplicate(true)
	bad.wilderness.risk.burns[-2]=12
	check(State.restore(bad)==null,"Rechazar una quemadura inválida")
	for i in 32:
		sim.advance()
		if twin: twin.advance()
	check(free.alive and sim.animals[0].action!=Sim.ABSENT and not risk.burns.has(free.id),"Sobreviven al alejarse")
	check(not trapped.alive and risk.people_lost==1 and sim.town.family.deaths==1,"Fallece el vecino atrapado")
	check(sim.animals[1].action==Sim.ABSENT and risk.animals_lost==1 and sim.wild.hunted==0,"Baja de fauna sin recompensa de caza")
	check(sim.routes.balanced() and sim.nav.occupied[sim.nav.index(other)]==0,"Sin ocupación ni recursos huérfanos")
	var after:=State.capture(sim)
	check(twin!=null and var_to_bytes(after)==var_to_bytes(State.capture(twin)),"Continuidad de la partida")
	check(State.restore(after.duplicate(true))!=null,"Carga tras las bajas")
	_houses()
	_losses()
	print("RIESGO | errores ",errors)
	quit(int(errors>0))

func _houses():
	var sim:=load_war("molinos")
	var t:=sim.town
	var w:=sim.wild
	var found:=false
	for c in sim.eco.trees:
		if c.distance_squared_to(t.site.store)>1300: continue
		w.fires[c]=sim.tick-50
		for i in t.huts.size():
			if t.huts[i].stage==4 and w.risk._exposed(sim,t,i,{}):
				found=true
				break
		if found: break
		w.fires.erase(c)
	check(found,"Árbol cercano a un tejado")
	for i in 10: sim.advance()
	check(w.risk.buildings_lit>0,"Chispas del bosque encienden edificios")
	var house:=Vector2i(-1,-1)
	for k in t.damage.sites:
		if k.x==Town.Damage.HOUSE and t.damage.sites[k].fire>0: house=k
	if house.x<0:
		check(false,"Casa ardiendo")
		return
	var at:=w.Brigade.center(t,house)
	_sample("tejado",sim,at)
	var snap:=State.capture(sim)
	var copy:=State.restore(snap.duplicate(true))
	check(copy!=null and copy.town.damage.sites==t.damage.sites,"Daños guardados incluso sin guerra")
	for i in 25:
		sim.advance()
		if copy: copy.advance()
	check(copy!=null and var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(copy)),"Continuidad de un inmueble en llamas")
	check(w.Brigade.cool(t,at,2)>=1,"La cubeta apaga el tejado")
	for i in 20: sim.advance()
	check(t.damage.sites[house].fire==0 and t.damage.sites[house].damp_until>t.tick,"El tejado mojado resiste las chispas")

func _losses():
	var sim:=load_war("molinos")
	var t:=sim.town
	var losses:=0
	for p in t.living.duplicate():
		if p.booked or p.cargo==Town.EMPTY: continue
		p.service.health=0
		sim.wild.risk._loss(sim,p)
		losses+=1
	sim.advance()
	check(losses>0 and sim.routes.balanced(),"Bajas con carga sin perder el balance")
	check(State.restore(State.capture(sim))!=null,"Cargar al perder transportistas")
	var campaign:=load_war("estrategia")
	var net:=campaign.routes
	var front:Dictionary=net.strategy.fronts[0]
	var soldier:=campaign.town.people[front.party[0]]
	soldier.service.health=0
	campaign.wild.risk._loss(campaign,soldier)
	campaign.advance()
	check(not soldier.alive and not net.strategy.deployed.has(soldier.id),"Baja en campaña sin reservas pendientes")
	check(State.restore(State.capture(campaign))!=null,"Cargar el frente tras el incendio")
