extends SceneTree

const Basin=preload("res://world/basin.gd")
const Walkers=preload("res://simulation/walkers.gd")
func _initialize():
	var args:=OS.get_cmdline_user_args()
	var start:=Time.get_ticks_msec()
	var sim:=Walkers.new(Basin.new(31415),int(args[0]) if args else 120)
	print("init ",Time.get_ticks_msec()-start," ms, ",sim.eco.stages," fruit ",sim.eco.food)
	var sizes:=sim.nav.sizes.duplicate()
	sizes.sort()
	print("Largest areas ",sizes.slice(-12)," spawning options ",sizes.slice(sizes.bsearch(64)).size())
	var durations:=PackedFloat32Array()
	var n:=int(args[1]) if args.size()>1 else 400
	for i in n:
		var stamp:=Time.get_ticks_usec()
		sim.advance()
		if i%1000==999:
			var hungry:=0
			var occupied:={}
			for a in sim.animals:
				occupied[a.cell]=true
				if a.appetite>=.99: hungry+=1
			print("At ",(i+1)/10,"s plants ",sim.eco.trees.size()," seeds ",sim.eco.born," unique ",occupied.size()," hungry ",hungry)
		durations.append((Time.get_ticks_usec()-stamp)*.001)
	durations.sort()
	print("count ",sim.animals.size()," tick ",sim.tick," p50 ",durations[n/2]," p95 ",durations[int(.95*n)]," max ",durations[-1])
	print("final ",sim.eco.stages," fruit ",sim.eco.food," born ",sim.eco.born," died ",sim.eco.deaths," meals ",sim.eco.eaten," rest ",sim.rests," routes ",sim.nav.routes," failed ",sim.nav.failures," replans ",sim.replans)
	quit()
