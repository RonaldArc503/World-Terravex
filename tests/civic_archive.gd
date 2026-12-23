extends "res://tests/war_save.gd"
func _initialize():
	var files:=DirAccess.get_files_at("res://examples")
	var count:=0
	for file in files:
		if not file.ends_with(".sav"): continue
		count+=1
		var raw:=Store._read("res://examples/"+file,true)
		var sim:=State.restore(raw.snapshot.world)
		check(sim!=null,file+" · carga")
		if not sim: continue
		var net:=sim.routes
		print("  ",net.mode," ",net.leg," tropas ",net.towns.map(func(t):return [t.living.size(),t.living.filter(func(p):return p.service.unit).size(),t.guard.limit(t,net)]))
		for i in 12: sim.advance()
		var before:=var_to_bytes(State.capture(sim))
		var after:=State.restore(bytes_to_var(before),sim.map)
		check(net.balanced() and after!=null and var_to_bytes(State.capture(after))==before,file+" · recursos y recarga exacta")
	check(count>=13,"Se verificaron las partidas de ejemplo")
	print("ARCHIVO · ",count," partidas · errores ",errors)
	quit(int(errors>0))
