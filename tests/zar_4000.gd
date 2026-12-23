extends SceneTree

const States=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")

# A single settled kingdom. Add adults in a reproducible scatter around the
# store, retaining the actual homes, work in progress, bridges and forest.
static func make_world() -> States.Sim:
	var sim:=States.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	var t:=sim.town
	var places:Array[Vector2i]=[]
	for y in range(-36,37):
		for x in range(-36,37):
			var c:=t.site.store+Vector2i(x,y)
			if t.nav.walkable(c): places.append(c)
	for i in 4000-sim.routes.total():
		var p=t.family._newcomer(t,i%2==0,25,0)
		t.family.arrivals+=1
		t.nav.occupied[t.nav.index(p.cell)]-=1
		p.cell=places[i%places.size()]
		p.current=t.point(p.cell)
		p.previous=p.current
		t.nav.occupied[t.nav.index(p.cell)]+=1
	t.family.house(t)
	sim.routes.changed(t.number)
	return sim

func _initialize():
	var standard:=_measure(60)
	var slow:=_measure(20)
	print("Daño idéntico y recuperable a 60 y 20 FPS · ",standard==slow and standard.x==4000)
	quit(int(standard!=slow or standard.x!=4000))

# Measure only the wave, with the economic clock paused. Wall times depend
# on hardware. Frame limits, completed damage and recovery are assertions.
func _measure(fps:int) -> Vector3i:
	var sim:=make_world()
	var powers:=sim.powers
	var center:=sim.town.site.store
	var stamp:=Time.get_ticks_usec()
	powers.cast(sim,powers.TSAR,center)
	var cast_us:=Time.get_ticks_usec()-stamp
	var event:Dictionary=powers.events[0]
	var costs:=PackedInt64Array()
	var peak:=0
	var elapsed:=0
	var crater_us:=0
	var batch:=0
	var midway:=-1
	var checkpoint:=false
	var delta:=1./fps
	var frames:=ceili((powers.WINDUP[powers.TSAR]+powers.TSAR_WAVE_TIME)*fps)+1
	for i in frames:
		var before:int=event.get("terrain_ring",0)
		var alive:=sim.routes.total()
		stamp=Time.get_ticks_usec()
		var message:=powers.update(sim,delta)
		var us:=Time.get_ticks_usec()-stamp
		if not message.is_empty(): print(i," · ",message)
		if event.time<0.: continue
		batch=maxi(batch,alive-sim.routes.total())
		if midway<0 and event.time>=2.-.00001: midway=event.counts.x
		if before<=sim.map.craters.RADIUS and event.terrain_ring>sim.map.craters.RADIUS: crater_us=us
		elapsed+=us
		costs.append(us)
		peak=maxi(peak,us)
		if fps==20 and not checkpoint and event.time>=1.:
			var restored:=States.restore(States.capture(sim))
			if not restored or restored.routes.total()!=sim.routes.total(): return Vector3i.ZERO
			# Exercise two simultaneous fronts on the discarded branch.
			powers.events.append(event.duplicate(true))
			powers.update(sim,.5)
			if restored.routes.total()-sim.routes.total()>powers.TSAR_MAX_BATCH: return Vector3i.ZERO
			sim=restored
			powers=sim.powers
			event=powers.events[0]
			checkpoint=true
		if event.has("done"): break
	costs.sort()
	var report:={"fps":fps,"cast_us":cast_us,"active_frames":costs.size(),"max_batch":batch,"at_2s":midway,"crater_us":crater_us,"p95_us":costs[int(.95*costs.size())],"peak_us":peak,"total_us":elapsed}
	print("ZAR4000 ",JSON.stringify(report))
	if batch>powers.TSAR_MAX_BATCH or (fps==60 and (batch>powers.TSAR_BATCH or midway<3960)): return Vector3i.ZERO
	if not event.has("done") or sim.routes.total()!=0 or not sim.routes.balanced(): return Vector3i.ZERO
	if not States.restore(States.capture(sim)): return Vector3i.ZERO
	return event.counts
