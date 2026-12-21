extends SceneTree

const Scene=preload("res://main.gd")

func _initialize():
	call_deferred("_run")

func _run():
	var game:=Scene.new()
	root.add_child(game)
	var frames:=PackedFloat64Array()
	await create_timer(2.).timeout
	var start:=Time.get_ticks_usec()
	var last:=start
	var count:=0
	var duration:=20
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="): duration=maxi(1,int(arg.get_slice("=",1)))
	while last-start<duration*1000000:
		await process_frame
		var now:=Time.get_ticks_usec()
		var ms:=(now-last)*.001
		frames.append(ms)
		if ms>20.: count+=1
		last=now
		game.yaw=.37+TAU*(now-start)/20000000.
		game.target_zoom=25.+14.*sin(game.yaw)
	frames.sort()
	if game.has_camp():
		print("Habitantes ",game.sim.town.living.size()," | edificios ",game.sim.town.completed," | comidas ",game.sim.town.meals)
	var n:=frames.size()
	print("NORMAL ",JSON.stringify({"frames":n,"seconds":(last-start)*.000001,"cap":Engine.max_fps,"fps":n*1000000./(last-start),"p95_ms":frames[int(n*.95)],"p99_ms":frames[int(n*.99)],"max_ms":frames[-1],"frames_over_20_ms":count}))
	quit()
