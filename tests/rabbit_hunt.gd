extends "res://tests/war_save.gd"

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),0,true)
	var person:=sim.town.living[3]
	var cell:=person.cell
	person.appetite=.49
	# Saves require at least two animals. Villagers ignore the fox.
	sim.place(Sim.FOX,cell)
	check(sim.place(Sim.RABBIT,cell),"Conejo al alcance de un aldeano")
	var silent:=State.restore(State.capture(sim))
	var q:=sim.eco.sounds
	q.center=Vector2(cell)
	q.rabbit_radius_sq=18.*18.
	sim.wild.encounter(sim)
	check(sim.wild.hunted==1 and q.rabbit_at==Vector2(cell) and q.pending.is_empty(),"Captura de aldeano con Oficios desactivado")
	check(silent!=null,"Cargar aldea antes de cazar")
	if silent:
		silent.wild.encounter(silent)
		check(silent.eco.sounds.rabbit_at==Vector2.INF,"Sin cola al desactivar Fauna")
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(silent)),"Mismo guardado con y sin audio")
	var resumed:=State.restore(State.capture(sim))
	check(resumed!=null and resumed.eco.sounds.rabbit_at==Vector2.INF,"Sin repetir la captura al cargar")
	q.rabbit_at=Vector2.INF
	_predator(sim,cell,Sim.FOX,Sim.RABBIT,true)
	_predator(sim,cell,Sim.WOLF,Sim.RABBIT,true)
	_predator(sim,cell,Sim.WOLF,Sim.DEER,false)
	q.center+=Vector2.RIGHT*19.
	_predator(sim,cell,Sim.WOLF,Sim.RABBIT,false)
	q.center=Vector2(cell)
	q.rabbit_caught(Vector3(cell.x+4,0,cell.y))
	q.rabbit_caught(Vector3(cell.x+1,0,cell.y))
	q.rabbit_caught(Vector3(cell.x+3,0,cell.y))
	check(q.rabbit_at==Vector2(cell)+Vector2.RIGHT,"Solo queda el conejo más cercano")
	q.rabbit_at=Vector2.INF
	sim.place(Sim.RABBIT,cell)
	sim.wild.light_ground(sim,cell)
	sim.wild.risk.burns[-sim.animals.size()]=8
	sim.wild.risk.advance(sim)
	check(sim.animals[-1].action==Sim.ABSENT and q.rabbit_at==Vector2.INF,"Incendio sin grito de caza")
	sim.place(Sim.RABBIT,cell)
	sim.powers.impact(sim,sim.powers.NUCLEAR,cell)
	check(sim.animals[-1].action==Sim.ABSENT and q.rabbit_at==Vector2.INF,"Bomba sin grito de caza")
	print("CAZA DE CONEJO · errores ",errors)
	quit(int(errors>0))

func _predator(sim:Sim,cell:Vector2i,kind:int,prey:int,audible:bool):
	var index:=sim.animals.size()
	sim.place(kind,cell)
	sim.place(prey,cell)
	var hunter:=sim.animals[index]
	var q:=sim.eco.sounds
	check(sim._hunt(index,hunter) and q.rabbit_at==Vector2.INF,"La persecución todavía no suena")
	if hunter.prey<0: return
	sim._pursue(index,hunter)
	var expected:=Vector2(cell) if audible else Vector2.INF
	check(sim.animals[-1].action==Sim.ABSENT and q.rabbit_at==expected,"%s captura %s · audible %s"%[Sim.SPECIES[kind],Sim.SPECIES[prey],audible])
	q.rabbit_at=Vector2.INF
