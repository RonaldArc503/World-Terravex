extends "res://tests/strategic_war.gd"

const Invasion=preload("res://simulation/invasion.gd")
const Evac=Town.Evac

func _fighter(t:Town,p:Town.Person,army:int,attack:bool):
	p.service.unit=Army.GUARD
	p.service.army=army
	p.service.alert=Army.ENGAGE
	p.service.joined=t.tick
	p.service.health=100
	p.service.position=t.point(t.site.store)
	p.service.previous=p.service.position
	p.task=Town.MARCH if attack else Town.MEET
	p.waypoint=p.path.size()

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var t:=n.towns[1]
	check(not r.civil_combat and r.species(0)==r.species(1),"Por defecto los humanos no se alistan como civiles contra humanos")
	r.civil_combat=true
	r.set_species(0,"prueba")
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and copy.routes.realms.civil_combat and copy.routes.realms.species(0)=="prueba","Conservar la opción civil y la especie en una partida")
	r.civil_combat=false
	var flag:=n.towns[0].living[0]
	var scout:=n.towns[0].living[1]
	var defender:=t.living[0]
	var relief:=n.towns[2].living[0]
	var f:={"banner":flag.id,"origin":0,"dest":1,"crown":0,"battle_at":t.tick,"control":0,"party":[flag.id,scout.id],"defenders":[],"shots":[]}
	var theatre:=n.strategy.Theatre.new(n,f)
	check(Evac.civil_defence(theatre,t),"Se permite la defensa contra una especie distinta")
	r.set_species(0,r.HUMAN)
	check(not Evac.civil_defence(theatre,t),"Misma especie sin permiso")
	r.civil_combat=true
	check(Evac.civil_defence(theatre,t),"Misma especie con defensa civil habilitada")
	var volunteer:Town.Person
	for p in t.living:
		if p!=defender and Evac.temper(t,p)!=Evac.TIMID and not p.booked:
			volunteer=p
			break
	if not volunteer:
		check(false,"Falta candidato civil")
		quit(1)
		return
	volunteer.age=26
	volunteer.energy=1.
	volunteer.due=0
	volunteer.service.unit=Army.CIVIL
	volunteer.service.health=100
	volunteer.service.morale=90
	var risk:=Evac.Danger.new()
	risk.civil_defence=Evac.civil_defence(theatre,t)
	risk.add(volunteer.cell,t.site.store)
	Evac._alarm(theatre,t,volunteer,risk,{})
	check(volunteer.service.alert==Army.RESIST,"Un voluntario adulto interviene ante un enemigo cercano")
	r.civil_combat=false
	theatre.party=[]
	Combat.advance(theatre,1)
	check(volunteer.service.alert==Army.FLEE and volunteer.service.joined<0,"Los voluntarios se retiran si se desactiva el permiso")
	_fighter(t,flag,0,true)
	_fighter(t,scout,0,true)
	_fighter(t,defender,1,false)
	_fighter(t,relief,2,false)
	var d:=Invasion.plan(t)
	flag.service.position=n.towns[0].point(n.towns[0].site.store)
	check(Invasion.evaluate(n,t,d,[f],f)==-1,"Un explorador en la plaza sin el portaestandarte no conquista")
	flag.service.position=t.point(t.site.store)
	f.defenders=[defender.id,relief.id]
	check(Invasion.evaluate(n,t,d,[f],f)==-1,"Un defensor local impide la conquista")
	defender.service.health=0
	defender.service.alert=Army.DOWN
	check(Invasion.evaluate(n,t,d,[f],f)==-1,"El último defensor de un aliado también protege la aldea")
	relief.service.health=3
	relief.due=t.tick+10
	relief.gear=0
	for j in 15:
		Combat._wound(t,flag,relief,Combat.THRUST)
		if relief.service.alert==Army.SURRENDER: break
		t.tick+=1
	check(relief.service.alert==Army.SURRENDER and relief.service.health==1,"Un defensor protegido y malherido se rinde")
	flag.service.alert=Army.DOWN
	check(Invasion.evaluate(n,t,d,[f],f)==-1,"La caída del portaestandarte invalida su presencia")
	f.banner=scout.id
	check(Invasion.evaluate(n,t,d,[f],f)==0 and f.control==100,"El relevo presente conquista sin exigir dos tercios de los puestos")
	print("ASEDIO CIVIL · errores ",errors)
	quit(int(errors>0))
