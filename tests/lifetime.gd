extends "res://tests/war_save.gd"

const Town=Sim.Settlement
const Family=Town.Family

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	# Exercise birthdays in isolation without food, travel or campaign delays.
	for p in t.living:
		p.born=0
		p.age=0
		p.birthday=Family.interval(0)
		p.lifespan=84+p.id if p.id<5 else 90
	var child:=t.people[5]
	var old:=0
	var previous:=0
	for step in 117720:
		t.tick+=1
		t.family.advance(t)
		if child.age==0 and step==89: check(Family.months(child,t.family.clock)==6,"Seis meses de edad")
		if child.age==old: continue
		var elapsed:=t.tick-previous
		if old in [0,17,18,59,60,89]:
			print("Edad ",old," a ",child.age," · pasos ",elapsed," · segundos a ×4 ",elapsed*Sim.STEP/4.," · año del mundo ",1+t.family.clock/Family.YEAR)
		if elapsed!=(180 if old<18 else (1440 if old<60 else 1800)) or child.age!=old+1:
			check(false,"Intervalo de edad "+str(old))
			break
		old=child.age
		previous=t.tick
	check(t.family.clock==117720 and t.family.deaths==6 and t.living.is_empty(),"Reloj regional sin ralentización")
	for p in t.people:
		check(p.died==63720+(p.lifespan-60)*1800 and p.age==p.lifespan,"Muerte natural a los "+str(p.age))
	# Test a real older world with pending orders. Preserve ages and birth dates.
	var original:=Store._read("res://examples/barrios.sav",true)
	var prior:=State.restore(original.snapshot.world)
	var ages:={}
	for p in prior.town.people:
		if p.alive: ages[p.id]=[p.age,p.born]
	prior.advance()
	var ok:=true
	for id in ages:
		var p:=prior.town.people[id]
		if p.age<ages[id][0] or p.age>ages[id][0]+1 or p.born!=ages[id][1] or p.birthday<=prior.town.family.clock or p.lifespan<84 or p.lifespan>90: ok=false
	check(ok,"Conserva las edades y asigna los nuevos cumpleaños a %d vecinos"%ages.size())
	var record:=State.capture(prior)
	check(State.restore(record)!=null,"Guardar tras migrar")
	var row:Array=record.village.family.members[ages.keys()[0]]
	row[-1]=prior.town.family.clock
	check(State.restore(record)==null,"Rechaza un cumpleaños caducado")
	print("VIDA | errores ",errors)
	quit(1 if errors else 0)
