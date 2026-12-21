extends "res://tests/war_save.gd"

const Town=Sim.Settlement
const Army=Town.Army
const Combat=preload("res://simulation/skirmish.gd")

func load_war(name:String) -> Sim:
	return State.restore(Store._read("res://examples/"+name+".sav",true).snapshot.world)

func _initialize():
	var sim:=load_war("batalla")
	var net:=sim.routes
	var a:=net.towns[net.origin]
	var b:=net.towns[net.dest]
	var neutral:=net.towns[2]
	var initial:={}
	for id in net.party:
		initial[id]=a.people[id].gear
	for id in net.campaign.defenders:
		initial[id]=b.people[id].gear
	var people:=a.people
	var claims:={}
	var cover:={}
	var voluntary:={}
	var children:={}
	var poses:={}
	var promotions:=0
	var rallied:=false
	var landing:=false
	var persistence:=false
	var intact:=true
	var job:=true
	var injuries:=false
	var damage:=false
	var sample:Dictionary
	var resume:Sim
	var before:=net.territory.crowns.duplicate()
	var guards:=false
	for step in 1400:
		sim.advance()
		if resume: resume.advance()
		if net.mode==net.WAR and net.leg==net.OUT:
			if before!=net.territory.crowns: check(false,"Ocupación militar cambió la corona")
			for p in neutral.living:
				if p.service.alert or p.service.health<100: check(false,"Daños a neutrales")
			claims.clear()
			for p in b.living:
				var s:=p.service
				if s.alert==Army.RESIST: voluntary[p.id]=s.tool
				if s.alert==Army.COVER or p.sheltered and s.alert==Army.EXILE: cover[p.id]=true
				if s.refuge!=Vector2i(-1,-1):
					var h:=net.towns[s.refuge.x]
					claims[s.refuge]=claims.get(s.refuge,0)+1
					if claims[s.refuge]>Town.Evac.capacity(h,h.huts[s.refuge.y]): check(false,"Refugio sobreocupado")
				if not s.unit and s.alert:
					if p.age<18: children[p.id]=true
					if p.task not in [Town.IDLE,Town.ROAM]: check(false,"Trabajo bajo alerta")
					if s.health<100: injuries=true
				if s.alert==Army.RALLY: rallied=true
			if not resume and not net.campaign.shots.is_empty():
				sample=State.capture(sim)
				resume=State.restore(bytes_to_var(var_to_bytes(sample)))
				check(resume!=null,"Guardado en vuelo")
				if not resume: break
				var bad=sample.duplicate(true)
				bad.region.army.shots[0][1]=neutral.living[0].id
				check(State.restore(bad)==null,"Rechaza proyectil contra neutral")
				bad=sample.duplicate(true)
				bad.region.army.people[net.party[0]][0]=0
				check(State.restore(bad)==null,"Rechaza soldado convertido en civil")
				bad=sample.duplicate(true)
				bad.region.army.people[net.party[0]][4]=105
				check(State.restore(bad)==null,"Rechaza moral fuera de rango")
			for p in a.living:
				if p.service.unit and not p.booked: guards=true
			for id in initial:
				var s:=people[id].service
				if s.strike==sim.tick: poses[s.style]=true
				if s.hit==sim.tick and s.health<100: damage=true
		elif not landing and net.leg==net.BACK:
			landing=true
			check(net.campaign.shots.is_empty(),"Fin de hostilidades sin proyectiles")
			for p in b.living:
				if p.service.target!=-1: check(false,"Objetivo activo tras la tregua")
		for id in initial:
			var p:=people[id]
			if not p.alive or p.age>=63: continue
			if not p.service.unit or (initial[id]&2 and not p.gear&2) or (initial[id]&13 and not p.gear&13): intact=false
			if p.task not in [Town.IDLE,Town.ROAM,Town.TRAIN,Town.MARCH,Town.WITHDRAW,Town.MEET,Town.REST,Town.EAT,Town.EAT_GRAIN,Town.DRINK]: job=false
		if resume and step==800:
			persistence=var_to_bytes(State.capture(resume))==var_to_bytes(State.capture(sim))
			resume=null
	for id in initial:
		if people[id].service.rank>0: promotions+=1
	for p in b.living:
		if p.service.alert!=Army.CALM: check(false,"No regresó a su rutina · "+str(p.id))
	check(intact and job,"Profesión, armadura y arma después de la campaña")
	check(persistence and net.balanced(),"Reanudación idéntica y recursos conservados")
	check(landing and damage and poses.size()>=3 and promotions>0,"Golpes, ascensos y tregua")
	check(guards,"Queda una guarnición en origen")
	check(not cover.is_empty() and not children.is_empty(),"Refugios y menores evacuados")
	check(not voluntary.is_empty() and injuries and rallied,"Defensa temporal con herramientas, heridas y repliegue")
	print("Vecinos resguardados ",cover.size()," · menores ",children.size()," · defensa espontánea ",voluntary," · civiles heridos ",injuries," · retirada ",rallied," · ascensos ",promotions)
	for t in net.towns:
		print("Aldea ",t.number," · prácticas ",t.wards.drills," · reparaciones ",t.guard.repairs," · agitación ",t.guard.unrest," · víctimas civiles ",t.guard.casualties)
	_cases()
	print("EJÉRCITO | errores ",errors)
	quit(1 if errors else 0)

func _cases():
	var sim:=load_war("batalla")
	var r:=sim.routes
	var a:=r.towns[r.origin]
	var b:=r.towns[r.dest]
	var p:=a.people[r.party[0]]
	var guard:=b.people[r.campaign.defenders[0]]
	var civilian:Town.Person
	for q in b.living:
		if q.age>=18 and not q.booked and not q.due and not q.service.unit:
			civilian=q
			break
	var c:=b.site.store
	var allied:=r.towns[2]
	var key:=r.realms.pair(2,b.number)
	r.realms._change(key,b.family.clock,50-r.realms.ties[key].score,"alianza")
	var reserved:={}
	for j in b.huts.size(): reserved[Vector2i(b.number,j)]=10
	var slot:=Town.Evac._find(r,b,civilian,c+Vector2i(0,8),reserved)
	check(slot.x==allied.number,"Aldea aliada acepta evacuación al agotar plazas")
	p.service.alert=Army.ENGAGE
	guard.service.alert=Army.ENGAGE
	civilian.service.alert=Army.FLEE
	p.current=b.point(c)
	guard.current=b.point(c)+Vector3.LEFT*3.
	civilian.current=b.point(c)+Vector3.RIGHT
	check(Combat._target(p,[guard],[civilian])==guard,"Prioridad al defensor frente a un civil más cerca")
	guard.service.alert=Army.RALLY
	check(Combat._target(p,[guard],[civilian])==civilian,"Civil expuesto cuando cede la defensa")
	var initial:=civilian.service.health
	p.service.style=Combat.BOW
	p.service.face=Vector3.RIGHT
	Combat.release(a,p,civilian,r.campaign.shots)
	check(civilian.service.health==initial,"Sin daño al soltar la cuerda")
	b.tick+=6
	Combat._flight(b,r.campaign.shots)
	check(civilian.service.health<initial,"Daño al civil al llegar el proyectil")
	civilian.current=p.current+Vector3.RIGHT*5.
	b.nav.barred[c+Vector2i.RIGHT*2]=true
	Combat.release(a,p,civilian,r.campaign.shots)
	check(r.campaign.shots[0][6]<1.,"Rastrillo intercepta la flecha")
	initial=civilian.service.health
	b.tick+=6
	Combat._flight(b,r.campaign.shots)
	check(initial==civilian.service.health,"Sin daño tras el obstáculo")
	p.service.health=20
	Combat._nerve(r,p,[p],[guard,civilian])
	check(p.service.alert==Army.ENGAGE,"Herido grave mantiene la posición")
	_service_rules(b)

func _service_rules(t:Town):
	t.trades=Town.Trades.new()
	t.guard=Army.new()
	var p:=Town.Person.new()
	var effects:={}
	for id in [0,1]:
		p.id=id
		for kind in [t.trades.FARM,t.trades.BUILD,t.trades.WOOD,t.trades.STONE,t.trades.HAUL,-1]:
			p.trade=kind
			t.trades.tools.clear()
			if kind>=0: t.trades.tools.append(Vector2i(kind,p.id))
			var tool:=Town.Evac._tool(t,p)
			effects[tool]=true
			check(p.trade==kind and not p.service.unit and tool>0,"Defensa civil · "+Army.TOOLS[tool])
	check(effects.size()==8,"Ocho variantes de defensa improvisada")
	p.gear=8|2|16
	p.trade=t.trades.FARM
	t.guard.enlist(p,0)
	var gear:=p.gear
	p.task=t.TRAIN
	for i in 40: t.guard.complete(t,p)
	t.trades.learn(t,p,t.trades.STONE,100)
	check(p.service.xp==21 and p.service.unit==Army.SWORD and p.trade==t.trades.FARM and p.skill[t.trades.STONE]==0,"El entrenamiento tiene límite y el oficio civil queda en reserva")
	for pair in [[22,Army.KNIGHT],[48,Army.COMMANDER],[110,Army.GENERAL]]:
		p.service.xp=pair[0]
		t.guard.specialize(p)
		check(p.service.unit==pair[1] and p.gear==gear,"Ascenso con la misma dotación · "+Army.UNITS[pair[1]])
	p.task=t.ROAM
	p.service.post=7
	p.service.condition=74
	t.guard.complete(t,p)
	check(p.service.condition==100 and t.guard.repairs==1 and p.gear==gear,"Mantenimiento sin sustituir equipo")
