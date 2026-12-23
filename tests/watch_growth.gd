extends SceneTree
const State=preload("res://persistence/world_state.gd")
func _initialize():
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	for i in 100-t.living.size(): sim.place(State.Sim.HUMAN,t.site.store)
	for i in 7201:
		if i%360==0: print(i," living ",t.living.size()," grain ",t.grain," meals ",t.meals," fields ",t.fields.size()," houses ",t.completed," deaths ",t.family.deaths)
		sim.advance()
	var valid:=t.living.size()>100 and sim.routes.balanced() and State.restore(State.capture(sim))!=null
	print("Crecimiento y recarga ",valid)
	quit(int(not valid))
