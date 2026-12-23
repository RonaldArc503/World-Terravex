extends RefCounted

# Opt-in, disposable fixture. Consumes a copy of the two-front example,
# never a player save. Both sides use normal residents, equipment and AI.
const Town=preload("res://simulation/settlement.gd")
const Combat=preload("res://simulation/skirmish.gd")
const ARMS:=[26,19,4,18,1]
var start_tick:=0
var min_alive:=0
var max_draws:=0
var samples:=PackedFloat32Array()
var start_us:=0
var total_us:=0
var last_check:=-1
var totals:=PackedInt32Array()
var history:Array[Dictionary]=[]
var peak_queue:=0.

func deploy(net,count:int):
	var f:Dictionary=net.strategy.fronts[0]
	var t:Town=net.towns[f.dest]
	var center:=Combat.cell_at(Combat.arena(t))
	var width:=ceili(sqrt(float(count)*1.8))
	var used:={}
	for i in count:
		var attacking:=i%2==0
		var home:Town=net.towns[f.origin if attacking else f.dest]
		var p:=home.new_resident(0)
		var index:=i/2
		var side:=-1 if attacking else 1
		var cell:=center+Vector2i(index%width-width/2,side*(1+index/width))
		var c:=cell
		for ring in range(0,18):
			if not used.has(c) and t.wards._reachable(t,c): break
			for dx in range(-ring,ring+1):
				c=cell+Vector2i(dx,ring*side)
				if not used.has(c) and t.wards._reachable(t,c): break
		if not t.wards._reachable(t,c): c=t.site.store
		used[c]=true
		home.nav.occupied[home.nav.index(p.cell)]-=1
		home.nav.occupied[home.nav.index(c)]+=1
		p.cell=c
		p.current=t.point(c)
		p.previous=p.current
		p.style=(i/6)%6
		p.age=27
		p.lifespan=86
		p.rate=1.
		p.pace=1.7
		p.gear=ARMS[index%ARMS.size()]
		home.guard.enlist(p,net.realms.seats[home.number].capital)
		p.booked=true
		p.objective=c
		p.task=Town.MARCH if attacking else Town.MEET
		p.service.position=p.current
		p.service.previous=p.current
		p.service.joined=t.tick
		p.service.alert=Town.Army.ENGAGE
		p.service.face=Vector3(0,0,-side)
		if attacking: f.party.append(p.id)
		else: f.defenders.append(p.id)
		net.strategy.deployed[p.id]=f
		totals.append(p.id)
	# Extend this round so the measurement includes combat throughout.
	f.BATTLE=1000000
	start_tick=t.tick
	min_alive=count

func sample(sim,us:int,now:int):
	if not start_us:
		start_us=now
		start_tick=sim.tick
	total_us+=us
	samples.append(us*.001)
	max_draws=maxi(max_draws,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if sim.tick-last_check>=10: _census(sim.town)
	if now-start_us>=history.size()*1000000:
		history.append({"s":(now-start_us)*.000001,"ticks":sim.tick-start_tick,
			"people":sim.routes.total(),"deployed":sim.routes.strategy.deployed.size(),
			"peak_queue_ms":peak_queue})
		peak_queue=0.

func _census(t:Town):
	last_check=t.tick
	var alive:=0
	for id in totals:
		if t.people[id].alive and t.people[id].service.health>0: alive+=1
	min_alive=mini(min_alive,alive)

func report(sim,now:int) -> Dictionary:
	_census(sim.town)
	samples.sort()
	return {"timeline":history,"reinforcements":totals.size(),"survivors_min":min_alive,"ticks_elapsed":sim.tick-start_tick,
		"ticks_per_second":(sim.tick-start_tick)*1e6/maxi(1,now-start_us),"draw_calls_peak":max_draws,
		"simulation_ms_frame":total_us*.001/samples.size(),"simulation_p95_ms":samples[int(.95*samples.size())],
		"simulation_p99_ms":samples[int(.99*samples.size())],"simulation_max_ms":samples[-1]}
