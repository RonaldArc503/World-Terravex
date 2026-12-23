extends "res://tests/strategic_war.gd"

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var a:=n.towns[0]
	var b:=n.towns[1]
	var p:=a.living[0]
	var q:=b.living[0]
	var key:=n.realms.pair(0,1)
	p.cell=a.site.store
	q.cell=p.cell
	p.current=a.point(p.cell)
	q.current=p.current
	for who in [p,q]:
		who.age=25
		who.booked=false
		who.sheltered=false
		who.service.joined=-1
		who.service.unit=0
		who.service.health=100
		who.gear=0
		who.task=Town.IDLE
	n.realms.civil_combat=true
	sim._patrol()
	check(q.service.health==100,"Paz")
	n.strategy.enemies[key]=1
	n.realms.civil_combat=false
	sim._patrol()
	check(q.service.health==100,"Civiles desactivados")
	n.realms.civil_combat=true
	sim._patrol()
	check(q.service.health<100,"Intruso atacado en la aldea")
	print("CONTACTO ",q.service.health," errores ",errors)
	quit(int(errors>0))
