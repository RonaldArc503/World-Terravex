extends "res://tests/army.gd"

const Stress=preload("res://simulation/legion_benchmark.gd")

class Batch:
	var world:Sim
	func advance():
		for i in 80: world.advance()

func _initialize():
	var copy:=Batch.new()
	copy.world=load_war("estrategia")
	var reference:=load_war("estrategia")
	Stress.new().deploy(copy.world.routes,1000)
	Stress.new().deploy(reference.routes,1000)
	var job:=WorkerThreadPool.add_task(copy.advance,true,"Prueba de campaña")
	for i in 80: reference.advance()
	check(WorkerThreadPool.wait_for_task_completion(job)==OK,"El trabajo paralelo termina")
	var expected:=var_to_bytes(State.capture(reference))
	check(expected==var_to_bytes(State.capture(copy.world)),"Mismos 80 pasos de guerra masiva en segundo plano y en primer plano")
	var injured:=0
	for p in reference.town.people:
		if p.service.joined>=0 and p.service.health<100: injured+=1
	check(injured>0,"Combate real y heridas individuales")
	print("LEGIÓN | heridos ",injured," | errores ",errors)
	quit(int(errors>0))
