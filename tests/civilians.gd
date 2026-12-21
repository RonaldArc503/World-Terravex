extends "res://tests/army.gd"

const Evac=Town.Evac
const Palette=preload("res://render/alliance_palette.gd")

func _initialize():
	var sim:=load_war("estrategia")
	var n:=sim.routes
	var f:Dictionary=n.strategy.fronts[0]
	var t:=n.towns[f.dest]
	var kinds:={}
	var indoor:={}
	var outdoor:={}
	var thrown:={}
	var returnees:={}
	var calm:=true
	var working:=false
	var loaded:Sim
	# The end of an invasion now depends on the last surviving attacker.
	# Measure the walk home from the all-clear, not from the saved frame.
	var safe_since:=-1
	for i in 1800:
		sim.advance()
		if n.strategy.siege(t.number).is_empty():
			if safe_since<0: safe_since=i
		else: safe_since=-1
		calm=true
		if loaded: loaded.advance()
		for p in t.living:
			var s:=p.service
			if s.unit: continue
			if p.age>=18: kinds[Evac.temper(t,p)]=true
			if s.alert==Army.COVER: indoor[p.id]=true
			if s.alert==Army.HIDDEN and p.cell.distance_squared_to(t.site.store)>100: outdoor[p.id]=true
			if f.battle_at>=0 and i>2 and Evac._exposed(t,p):
				if not s.alert or p.task not in [Town.IDLE,Town.ROAM]: working=true
			if s.alert==Army.RETURN and p.walking(): returnees[p.id]=true
			if s.alert!=Army.CALM: calm=false
		for shot in f.shots:
			if shot[7]!=Combat.STONE: continue
			thrown[shot[0]]=true
			if loaded: continue
			var data:=var_to_bytes(State.capture(sim))
			loaded=State.restore(bytes_to_var(data))
			check(loaded!=null and var_to_bytes(State.capture(loaded))==data,"Guardado con piedra en vuelo")
			if loaded:
				var peer:=loaded.routes.towns[t.number]
				check(Evac.temper(t,t.people[shot[0]])==Evac.temper(peer,peer.people[shot[0]]),"Carácter estable al cargar")
		if safe_since>=0:
			if calm or i-safe_since>=720:
				print("Fin del peligro en ",safe_since," · regreso en ",i-safe_since," pasos")
				break
	print("Casas ",indoor.size()," · exterior ",outdoor.size()," · lanzadores ",thrown.size()," · regresos a pie ",returnees.size())
	check(kinds.size()==3 and not working,"Tres temperamentos y trabajo civil interrumpido bajo ataque")
	check(indoor.size()>0 and outdoor.size()>0,"Casas y refugios alejados")
	check(not thrown.is_empty() and safe_since>=0 and calm and returnees.size()>0,"Defensa, regreso y fin de la alarma")
	check(loaded!=null and var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(loaded)) and n.balanced(),"Reanudación idéntica y conservación de recursos")
	_roles(load_war("estrategia"))
	_encounter(load_war("estrategia"))
	_allies(load_war("estrategia"))
	print("CIVILES | errores ",errors)
	quit(int(errors>0))

func _roles(sim:Sim):
	var net:=sim.routes
	var f:Dictionary=net.strategy.fronts[0]
	var t:=net.towns[f.dest]
	var field=net.strategy.Theatre.new(net,f)
	var chosen:={}
	for p in t.living:
		var nature:=Evac.temper(t,p)
		if p.service.unit or p.booked or p.age<18 or p.due or chosen.has(nature): continue
		chosen[nature]=p
		Army.interrupt(t,p)
		p.service.reset()
		p.service.health=100
		p.service.morale=80
		p.energy=1.
		p.age=30
		var danger:=Evac.Danger.new()
		danger.add(p.cell+Vector2i(6,0),t.site.store)
		Evac._alarm(field,t,p,danger,Evac.reservations(net))
	check(chosen.size()==3,"Tres perfiles sometidos al mismo peligro")
	if chosen.size()!=3: return
	var brave:Town.Person=chosen[Evac.BRAVE]
	var normal:Town.Person=chosen[Evac.NORMAL]
	var timid:Town.Person=chosen[Evac.TIMID]
	check(brave.service.alert==Army.RESIST and brave.service.tool==8,"El valiente toma piedras a seis metros")
	check(normal.service.alert!=Army.RESIST and timid.service.alert!=Army.RESIST,"Los demás buscan refugio")
	for p:Town.Person in [timid,normal]:
		var close:=Evac.Danger.new()
		close.add(p.cell+Vector2i(3,0),t.site.store)
		Evac._alarm(field,t,p,close,Evac.reservations(net))
	check(normal.service.alert==Army.RESIST and normal.service.tool==8 and normal.service.refuge==Evac.NONE,"El normal se defiende al verse acorralado y libera su plaza")
	check(timid.service.alert!=Army.RESIST,"El temeroso sigue priorizando la huida")

func _encounter(sim:Sim):
	var net:=sim.routes
	var f:Dictionary=net.strategy.fronts[0]
	var t:=net.towns[f.dest]
	var field=net.strategy.Theatre.new(net,f)
	var attacker:=t.people[f.party[0]]
	var victim:Town.Person
	for q in t.living:
		if not q.service.unit and q.age>=18 and q.service.health==100 and not q.booked:
			victim=q
			break
	var s:=attacker.service
	s.reset()
	s.joined=t.tick-50
	s.alert=Army.ENGAGE
	attacker.gear=8
	s.position=t.point(t.site.store)
	Army.interrupt(t,victim)
	victim.service.reset()
	victim.current=s.position+Vector3.RIGHT
	var exposed:=Combat.Bystanders.new()
	exposed.add(victim)
	var targets:=exposed.near(s.position)
	Combat._fight(field,t,attacker,[attacker],[],targets,Vector3.LEFT,10,false)
	check(s.target==victim.id,"El invasor detecta al vecino sin uniforme antes de la alarma")
	victim.service.alert=Army.FLEE
	t.tick+=Combat.CONTACT[s.style]
	Combat._fight(field,t,attacker,[attacker],[],targets,Vector3.LEFT,11,false)
	check(victim.service.health<100 and victim.service.hit==t.tick,"Golpe real durante la huida")
	var hp:=victim.service.health
	victim.sheltered=true
	Combat._wound(t,attacker,victim,Combat.CUT)
	check(Combat._target(attacker,[],targets)==null and victim.service.health==hp,"Quien alcanza el refugio deja de recibir golpes")
	victim.sheltered=false
	victim.age=12
	check(Combat._target(attacker,[],targets)==null,"Los menores evacúan sin ser objetivos")
	victim.age=33
	s.strike=-100
	s.target=-1
	var own:=Combat.Neighbours.new([attacker],t.people.size())
	var enemy:=Combat.Neighbours.new([],t.people.size())
	own.plan(t,[attacker],enemy,2,true)
	Combat._wing(field,t,[attacker],own,enemy,exposed,Vector3.LEFT,2)
	check(s.target==victim.id,"La planificación de batallas masivas incluye civiles expuestos")
	attacker.gear=0
	s.health=100
	victim.service.alert=Army.RESIST
	victim.service.style=Combat.STONE
	victim.service.tool=8
	victim.service.face=Vector3.LEFT
	var stones:=[]
	Combat.release(t,victim,attacker,stones)
	check(s.health==100 and stones[0][6]==1.,"La piedra sale con trayectoria libre y sin daño anticipado")
	t.tick+=6
	Combat._flight(t,stones)
	check(s.health==94 and stones.is_empty(),"La piedra causa daño al llegar")

func _allies(sim:Sim):
	var net:=sim.routes
	var r:=net.realms
	var original:=net.territory.colors.duplicate()
	var palette:=Palette.new()
	for k:Vector2i in r.ties:
		r.ties[k].score=0
	r.ties[Vector2i(0,1)].score=50
	r.ties[Vector2i(0,2)].score=40
	r.ties[Vector2i(2,3)].score=36
	palette.sync(net,true)
	var c:=palette.colors
	check(c[0]==c[1] and c[2]==c[3] and c[1]!=c[2] and c[0]!=c[3],"Dos bloques con aliado compartido sin mezclar enemigos")
	r.ties[Vector2i(0,1)].score=28
	palette.sync(net,true)
	check(palette.colors[0]!=palette.colors[1] and palette.colors[0]==palette.colors[2],"Ruptura y pacto defensivo sin alianza")
	palette.sync(net,false)
	check(palette.colors==original and net.territory.colors==original,"Colores fundacionales intactos")
	net.territory.colors[1]=net.territory.colors[0]
	palette.sync(net,true)
	check(palette.colors[1]!=palette.colors[2],"Colores de origen duplicados entre rivales")
