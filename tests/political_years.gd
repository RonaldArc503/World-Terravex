extends "res://tests/strategic_war.gd"

func _initialize():
	var seed_id:=31415
	var years:=72
	var established:=false
	var size:=144
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="): seed_id=arg.get_slice("=",1).to_int()
		if arg.begins_with("--years="): years=arg.get_slice("=",1).to_int()
		if arg=="--region": established=true
		if arg.begins_with("--size="): size=arg.get_slice("=",1).to_int()
	var sim:=region() if established else Sim.new(Sim.Basin.new(seed_id,{"size":size}),60,true)
	var net:=sim.routes
	var r:=net.realms
	var c:=r.court
	var worst:=0
	var start:=Time.get_ticks_msec()
	var ready:=0
	var surveyed:=0
	for step in years*360:
		var before:=Time.get_ticks_usec()
		sim.advance()
		worst=maxi(worst,Time.get_ticks_usec()-before)
		if (step+1)%60==0:
			if net._ready_to_found(sim.town): ready+=1
			if net.scouting: surveyed+=1
		if (step+1)%360: continue
		var year:=(step+1)/360
		if not net.balanced(): check(false,"Desbalance en "+str(year));break
		for i in r.seats.size():
			var id:int=r.seats[i].leader
			if id>=0:
				var p:=sim.town.people[id]
				if not p.alive or p.village!=i or not c.nobles.has(id): check(false,"Titular inválido")
		if year%12==0 or year==years:
			print("Año +",year," · habitantes ",net.total()," · sedes ",r.seats.size()," · guerras ",net.strategy.serial," · pactos ",c.accords.size()," · rebeliones ",net.campaign.revolts)
			print("Casa matriz · obras ",sim.town.completed," · grano ",sim.town.grain,"/",net.founding_grain(sim.town)," · materiales ",sim.town.trades._free(sim.town)," · preparados ",ready," · exploración ",surveyed)
			check(State.restore(bytes_to_var(var_to_bytes(State.capture(sim))))!=null,"Recarga del año "+str(year))
		if errors: break
	for i in c.houses.size():
		var h:Dictionary=c.houses[i]
		var id:int=r.seats[i].leader
		print("Casa ",r.place_name(i)," · reinados ",h.reigns.size()," · poder ",h.power," · influencia ",h.influence," · estabilidad ",h.stability," · ",c.personality(c.nobles[id].traits) if id>=0 else "Vacante"," · ",h.aim)
	for w in net.strategy.wars.values()+net.strategy.archive:
		print(w.name," · ",w.objective," · movilizados ",w.mustered," · batallas ",w.battles)
	print("Semilla ",sim.map.world_seed," · años ",years," · trueques ",net.swaps," · fundadores ",net.settlers," · migrantes ",net.migrants," · máximo µs ",worst," · tiempo ms ",Time.get_ticks_msec()-start)
	print("AÑOS | errores ",errors)
	quit(int(errors>0))
