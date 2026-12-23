extends RefCounted

# Only --benchmark-scale enables this fixture. Real-time clock, normal frame
# limiter, complete residents, live AI and the ordinary Session autosave path.
const Sim=preload("res://simulation/walkers.gd")
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
var duration:int
var log_file:FileAccess
var start:=0
var previous:=0
var active:=0
var next_report:=30
var next_map:=45
var map_start:=0
var maps:=0
var map_tick:=0
var fire_at:=0
var concurrent:=0
var minimum:=0
var peak_army:=0
var saving:=0
var saves:=0
var failed:=false
var queue_peak:=0.
var save_frames:=PackedInt64Array()
var was_saving:=false
var intervals:=PackedInt64Array()
var model:=PackedInt64Array()
var visuals:=PackedInt64Array()
var storage:=PackedInt64Array()
var survey:=PackedInt64Array()
var window:=PackedInt64Array()

func _init(seconds:int):
	duration=seconds

func _write(row:Dictionary):
	log_file.store_line(JSON.stringify(row))
	log_file.flush()

func populate(game) -> bool:
	var sim:Sim=game.sim
	var towns:=sim.routes.towns
	var began:=Time.get_ticks_usec()
	for y in range(-76,77,6):
		for x in range(-76,77,6):
			var c:=Vector2i(x,y)
			if not sim.nav.walkable(c) or sim.nav.grade_at[sim.nav.index(c)]>.08: continue
			if sim.map.distance_to_bank(x,y)<7. or sim.host(c): continue
			var near:=false
			for t in towns:
				if t.site.store.distance_squared_to(c)<2304: near=true
			if not near: sim.place(Sim.HUMAN,c)
			if towns.size()>=8: break
		if towns.size()>=8: break
	if towns.size()<2: return false
	for i in 2200-sim.routes.total():
		if not sim.place(Sim.HUMAN,towns[i%towns.size()].site.store): return false
	minimum=sim.routes.total()
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.speed=1
	game.camp_view=false
	game.paused=false
	log_file=FileAccess.open("user://scale.jsonl",FileAccess.WRITE)
	if not log_file: return false
	_write({"event":"setup","seed":game.world_seed,"people":minimum,"towns":towns.size(),
		"setup_ms":(Time.get_ticks_usec()-began)*.001,"gpu":RenderingServer.get_video_adapter_name(),
		"resolution":str(game.get_viewport().size),"duration_s":duration})
	return true

func _storm(sim:Sim):
	var count:=0
	for c in sim.eco.trees:
		if sim.wild.light(sim,c): count+=1
		if count==40: break
	sim.weather.choose(sim,sim.weather.STORM,sim.town.site.store)
	fire_at=sim.tick+1800

func frame(game) -> bool:
	var now:=Time.get_ticks_usec()
	var sim:Sim=game.sim
	if not start:
		start=now
		previous=now
		_storm(sim)
	elif game.atlas.visible:
		survey.append(now-previous)
		previous=now
		if now-map_start<2000000: return false
		if sim.tick!=map_tick or not game.atlas.layers.has(game.atlas.selected): failed=true
		game.atlas.close()
	else:
		var us:=now-previous
		active+=us
		intervals.append(us)
		if was_saving: save_frames.append(us)
		window.append(us)
		previous=now
	queue_peak=maxf(queue_peak,game.pending_time*1000.)
	if saving and not game.saves.store.pending: _saved(game,now)
	if game.saves.store.last_error!="": failed=true
	var seconds:=active*.000001
	if seconds>=next_report or seconds>=duration:
		_write({"event":"window","active_s":seconds,"wall_s":(now-start)*.000001,
			"tick":sim.tick,"people":sim.routes.total(),"deployed":sim.routes.strategy.deployed.size(),
			"fires":sim.wild.fires.size(),"bolts":sim.weather.strikes,"saves":saves,"maps":maps,
			"queue_ms":game.pending_time*1000.,"queue_peak_ms":queue_peak,
			"frame":_stats(window),"vram_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
			"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
		queue_peak=0.
		window.clear()
		next_report+=30
	if seconds>=duration:
		_finish(game,now)
		return true
	if seconds>=next_map:
		maps+=1
		next_map+=180
		map_start=now
		map_tick=sim.tick
		game.atlas.open(sim,game.focus)
		game.atlas._layer((maps+6)%9)
		return false
	if sim.tick>=fire_at: _storm(sim)
	elif sim.tick>=fire_at-1620 and sim.weather.mode==sim.weather.STORM:
		sim.weather.choose(sim,sim.weather.AUTO)
	if sim.weather.sky==sim.weather.STORM and not sim.wild.fires.is_empty(): concurrent+=1
	game.yaw=fmod(seconds*.16,TAU)
	game.target_zoom=57.-43.*cos(seconds*TAU/30.)
	var towns:=sim.routes.towns
	var index:=int(seconds/30.)%towns.size()
	var next:=(index+1)%towns.size()
	game.focus=towns[index].center().lerp(towns[next].center(),smoothstep(10.,20.,fmod(seconds,30.)))
	return false

func record(game,view_us:int,save_us:int):
	var now:=Time.get_ticks_usec()
	storage.append(now-save_us)
	visuals.append(save_us-view_us)
	if game.sim_us>0: model.append(game.sim_us)
	if game.saves.store.pending and not saving: saving=save_us
	was_saving=saving!=0
	minimum=mini(minimum,game.sim.routes.total())
	peak_army=maxi(peak_army,game.sim.routes.strategy.deployed.size())

func _saved(game,now:int):
	var path:String=game.saves.store._base(game.saves.active_id,"auto")+".sav"
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file or game.saves.store.last_error!="":
		failed=true
	else:
		saves+=1
		file.seek(12)
		_write({"event":"save","active_s":active*.000001,"bytes":file.get_length(),
			"expanded":file.get_32(),"elapsed_ms":(now-saving)*.001,"people":game.saves.store.job_meta.people})
	saving=0

func _stats(samples:PackedInt64Array) -> Dictionary:
	if samples.is_empty(): return {}
	samples.sort()
	var n:=samples.size()
	var slow:=0
	var total:=0
	for us in samples:
		total+=us
		if us>33333: slow+=1
	return {"n":n,"mean_ms":total*.001/n,"p95_ms":samples[ceili(n*.95)-1]*.001,
		"p99_ms":samples[ceili(n*.99)-1]*.001,"max_ms":samples[-1]*.001,"over_33":slow}

func _finish(game,now:int):
	var sim:Sim=game.sim
	if not game.saves.flush(): failed=true
	if saving: _saved(game,Time.get_ticks_usec())
	var reopened:=false
	if saves:
		var base:String=game.saves.store._base(game.saves.active_id,"auto")
		var item:=Store._read(base+".sav",true)
		if item.has("snapshot"):
			var restored:=State.restore(item.snapshot.world,sim.map)
			if restored and State.valid_view(item.snapshot.view,restored):
				reopened=restored.routes.total()==item.meta.people and var_to_bytes(State.capture(restored))==var_to_bytes(item.snapshot.world)
				restored.advance()
				reopened=reopened and restored.routes.balanced()
	if (duration>=61 and not reopened) or not sim.routes.balanced() or concurrent==0: failed=true
	_write({"event":"end","active_s":active*.000001,"wall_s":(now-start)*.000001,
		"ticks":sim.tick,"ticks_s":sim.tick*1e6/active,"fps":intervals.size()*1e6/active,
		"min_people":minimum,"peak_deployed":peak_army,"storm_fire_frames":concurrent,
		"frame":_stats(intervals),"simulation_busy":_stats(model),"view_audio":_stats(visuals),
		"save_main":_stats(storage),"save_frames":_stats(save_frames),"atlas":_stats(survey),
		"reopened":reopened,"failed":failed})
	log_file.close()
	game.get_tree().quit(int(failed))
