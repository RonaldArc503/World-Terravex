extends "res://tests/army.gd"

const Events=preload("res://simulation/sound_events.gd")

func _initialize():
	var sim:=load_war("estrategia")
	var twin:=State.restore(State.capture(sim))
	var q:=sim.eco.sounds
	# Collect all tasks in this test valley, irrespective of listener distance.
	q.radius_sq=1000000.
	var counts:={}
	for i in 80:
		sim.advance()
		twin.advance()
		for k in q.pending: counts[k]=counts.get(k,0)+1
		q.pending.clear()
	print("Acciones en la partida · ",counts)
	check(not counts.is_empty() and twin.eco.sounds.pending.is_empty(),"Trabajo real sin cola en la partida silenciosa")
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(twin)),"Mismos 80 pasos con y sin notificaciones de sonido")
	var t:=sim.town
	var p:=Town.Person.new()
	p.id=42
	p.cell=t.site.store
	p.remaining=10
	for item in [[Town.CHOP,Events.AXE],[Town.MINE,Events.PICK],[Town.RAISE,Events.WOOD],[Town.CRAFT,Events.METAL],[Town.ENGINEER,Events.PICK]]:
		t.tech.order=3
		t.works.job=t.works.STONE
		p.task=item[0]
		t._work_sound(p,1)
		check(q.pending.has(item[1]),"Material de "+Town.ACTIONS[p.task])
		q.pending.clear()
	p.task=Town.BUILD
	p.hut=0
	t.huts[0].stage=1
	for item in [[19,Events.SAW],[10,Events.WOOD],[1,Events.FINISH]]:
		p.remaining=item[0]
		t._work_sound(p,1)
		check(q.pending.has(item[1]),"Etapa de carpintería "+str(item[0]))
		q.pending.clear()
	q.radius_sq=121.
	q.center=Vector2.ZERO
	q.tracked=2
	q.emit(Events.AXE,Vector2i(12,0),2)
	check(q.pending.is_empty(),"Se descarta el trabajo alejado")
	for id in 1000: q.emit(Events.AXE,Vector2i(id%10,0),id)
	check(q.pending.size()==1 and q.pending[Events.AXE].x==2.,"Prioridad del trabajador seguido sobre la multitud")
	_farm_and_forest()
	print("OFICIOS Y AUDIO | errores ",errors)
	quit(int(errors>0))

func _farm_and_forest():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),60,true)
	var clone:=State.restore(State.capture(sim))
	var q:=sim.eco.sounds
	q.radius_sq=1000000.
	var fell:=0
	var tilled:=0
	var harvested:=0
	var barley:=0
	var aligned:=true
	var t:=sim.town
	for tick in 5200:
		var previous:=sim.eco.cut
		var wheat:=0
		var other:=0
		for f in t.fields:
			if f.crop%2==0: wheat+=f.harvests
			else: other+=f.harvests
		sim.advance()
		clone.advance()
		for f in t.fields:
			if f.crop%2==0: wheat-=f.harvests
			else: other-=f.harvests
		if q.pending.has(Events.FALL)!=(sim.eco.cut>previous): aligned=false
		if q.pending.has(Events.REAP)!=(wheat<0): aligned=false
		if q.pending.has(Events.HOE): tilled+=1
		if q.pending.has(Events.FALL): fell+=1
		if q.pending.has(Events.REAP): harvested+=1
		if other<0: barley+=1
		q.pending.clear()
	print("En 5200 pasos · caída ",fell," · azada ",tilled," · trigo ",harvested," · cebada ",barley)
	check(aligned and mini(mini(fell,tilled),mini(harvested,barley))>0,"Solo talas efectivas y cosechas de trigo")
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(clone)),"Mismo valle con y sin eventos de campo")
	for plant in sim.eco.trees.values():
		if not plant.timber(): continue
		check(sim.eco.fell(plant)>0 and q.pending.has(Events.FALL),"Caída en tala manual")
		q.pending.clear()
		check(sim.eco.fell(plant)==0 and q.pending.is_empty(),"Sin segunda caída en el mismo árbol")
		break
	q.radius_sq=121.
	for id in 1000:
		for kind in [Events.FALL,Events.HOE,Events.REAP]:
			q.emit(kind,Vector2i(id%10,0),id)
	check(q.pending.size()==3,"3000 eventos cercanos dejan tres candidatos")
