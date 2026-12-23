extends "res://tests/army.gd"

# Run the same file in both checkouts. Compare only the ten state digests,
# independent of worker timing, frame pacing and GPU load.
const Legion=preload("res://simulation/legion_benchmark.gd")

func _initialize():
	for mode in ["mil","valle"]:
		var sim:=load_war("estrategia")
		if mode=="mil":
			Legion.new().deploy(sim.routes,1000)
		else:
			for i in 2100:
				if not sim.place(Sim.HUMAN,sim.routes.towns[i%4].site.store):
					quit(1)
					return
		for j in 500:
			sim.advance()
			if j%100!=99: continue
			var ctx:=HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(var_to_bytes(State.capture(sim)))
			print(mode," ",j+1," ",ctx.finish().hex_encode())
	quit()
