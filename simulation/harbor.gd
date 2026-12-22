extends RefCounted

# One working boat per pier. The crew belong to the population register.
# Aboard, their land reservation stays at the embarkation point until landing.
enum {REST, BUILD, SURVEY, FISH, BARTER, COLONY, FERRY}
enum {WAIT, OUT, NET, BACK}
const JOBS:=["Amarrada","Construcción","Exploración","Pesca","Comercio","Colonización","Regreso al puerto"]
const NAMES:=["Alondra","Garza","Mirlo","Gaviota"]
func boat_name(i:int) -> String:
	return NAMES[i] if i<NAMES.size() else "Garza "+str(i+1)

const COST:=Vector2i(8,0)
const LABOR:=120
const CAPACITY:=12
const FIELDS:=[&"built",&"job",&"phase",&"crew",&"started",&"next",&"target",&"elapsed",&"duration",&"reach",&"surveys",&"trips",&"catch_size",&"caught",&"fish",&"held",&"eaten",&"sales",&"colonies",&"parent",&"last"]
var built:=0
var job:=REST
var phase:=WAIT
var crew:=PackedInt32Array()
var started:=0
var next:=0
var target:=Vector2.ZERO
var elapsed:=0
var duration:=0
var reach:=Vector2i.ZERO
var surveys:=0
var trips:=0
var catch_size:=0
var caught:=0
var fish:=0
var held:=0
var eaten:=0
var sales:=0
var colonies:=0
var parent:=-1
var last:=""

func materials() -> Vector2i:
	return COST if built>0 else Vector2i.ZERO

func ready() -> bool:
	return built==LABOR and job==REST

func underway() -> bool:
	return phase!=WAIT

func lane(t) -> int:
	return t.eco.map.lane(t.site.water.x)

func course(t):
	return t.eco.map.channels[lane(t)]

func limits(t) -> Vector2i:
	var w=course(t)
	var z:int=t.site.water.y
	var ends:=Vector2i(10-w.limit,w.limit-10)
	for fall:float in w.falls:
		if absf(z-fall)<3.: return Vector2i(z,z)
		if z<fall: ends.y=mini(ends.y,floori(fall-3.))
		else: ends.x=maxi(ends.x,ceili(fall+3.))
	return Vector2i(mini(ends.x,z),maxi(ends.y,z))

func known(t,c:Vector2i) -> bool:
	return surveys>0 and c.y>=reach.x and c.y<=reach.y and lane(t)==t.eco.map.lane(c.x)

func connects(t,b) -> bool:
	return ready() and b.culture.dock!=b.Site.NONE and known(t,b.site.water)

func berth(t,landing:=false) -> Vector2:
	var c:Vector2i=t.site.water
	var s:Vector4=course(t).section(c.y)
	var side:=signf(c.x-s.x)
	var radius:=s.y if side<0. else s.z
	return Vector2(s.x+side*maxf(0.,radius-(1.6 if landing else 3.18)),c.y)

# Interpolate across the width at both ends, following the exact centre of
# every bend between them. Fractional progress is reconstructed from ticks.
func sample(t,progress:float) -> Vector3:
	var start:=berth(t)
	var w=course(t)
	if not underway(): return Vector3(start.x,w.section(start.y).w,start.y)
	var a:Vector4=w.section(start.y)
	var b:Vector4=w.section(target.y)
	var entry:=absf(start.x-a.x)
	var span:=absf(start.y-target.y)
	var exit_length:=absf(b.x-target.x)
	var d:float=clampf(progress,0.,1.)*(entry+span+exit_length)
	if d<entry: return Vector3(lerpf(start.x,a.x,d/entry),a.w,start.y)
	if d<entry+span:
		var z:=start.y+signf(target.y-start.y)*(d-entry)
		var section:Vector4=w.section(z)
		return Vector3(section.x,section.w,z)
	return Vector3(lerpf(b.x,target.x,clampf((d-entry-span)/maxf(.0001,exit_length),0.,1.)),b.w,target.y)

func fraction(blend:=1.) -> float:
	if phase==WAIT: return 0.
	if phase==NET: return 1.
	var value:=clampf((elapsed-1.+blend)/maxi(1,duration),0.,1.)
	return 1.-value if phase==BACK else value

func _length(t) -> int:
	var start:=berth(t)
	var w=course(t)
	var distance:=absf(start.x-w.section(start.y).x)+absf(start.y-target.y)+absf(target.x-w.section(target.y).x)
	return maxi(12,ceili(distance*3.4))

func _worker(t,excluded:Array=[]) -> int:
	var choice:=-1
	var best:=-INF
	for p in t.living:
		if p.service.unit or p.service.alert or p.booked or p.id in excluded or p.age<18 or p.age>=60 or p.due>0: continue
		if p.energy<.33 or p.thirst>.65 or p.appetite>.64: continue
		var score:float=p.energy*8.-p.cell.distance_to(t.site.water)+p.skill[t.Trades.HAUL]*.08
		if score>best:
			best=score
			choice=p.id
	return choice

func reserve(t,kind:int,ids:Array) -> bool:
	var group:=PackedInt32Array(ids)
	if kind==COLONY:
		var pilot:=_worker(t,ids)
		if pilot<0: return false
		group.append(pilot)
	job=kind
	started=t.tick
	crew=group
	for id in crew: t.people[id].booked=true
	return true

func gathered(t) -> bool:
	for id in crew:
		var p=t.people[id]
		if p.task!=t.MEET or p.walking() or p.cell!=t.site.water: return false
	return true

func _release(t):
	for id in crew:
		var p=t.people[id]
		p.booked=false
		if p.task>=t.MEET:
			if p.travel>0.:
				t.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
				p.travel=0.
			p.current=t.point(p.cell)
			p.previous=p.current
			t._release(p)
	crew.clear()
	job=REST
	phase=WAIT
	duration=0
	elapsed=0
	target=Vector2.ZERO
	next=t.tick+180

func sail(t,goal:Vector2):
	target=goal
	phase=OUT
	duration=_length(t)
	elapsed=0
	for id in crew:
		var p=t.people[id]
		p.task=t.SAIL
		p.path.clear()
		p.waypoint=1
		p.current=sample(t,0.)
		p.previous=p.current

func turn():
	phase=BACK
	elapsed=0

func _at_sea(t) -> bool:
	elapsed=mini(elapsed+1,duration)
	var pos:=sample(t,fraction())
	for id in crew: t.people[id].current=pos
	return elapsed==duration

func deliver(t,b,founding:=true):
	if job==BARTER:
		if phase==OUT:
			turn()
			return
		sales+=1
		last="Trueque por río completado"
		_release(t)
		return
	# The pilot sails home. The pioneers, their families and the supplies stay.
	if founding:
		colonies+=1
		b.port.parent=t.number
	for i in crew.size()-1:
		var p=t.people[crew[i]]
		t.nav.occupied[t.nav.index(p.cell)]-=1
		p.cell=b.site.water
		t.nav.occupied[t.nav.index(p.cell)]+=1
		p.current=b.point(p.cell)
		p.previous=p.current
	crew=PackedInt32Array([crew[-1]])
	job=FERRY
	turn()

func _destination(t,explore:bool) -> Vector2:
	var bounds:=limits(t)
	var z:int=t.site.water.y
	var left:=reach.x-bounds.x
	var right:=bounds.y-reach.y
	var y:int
	if explore:
		if left+right==0: return berth(t)
		y=mini(bounds.y,reach.y+56) if right>=left else maxi(bounds.x,reach.x-56)
	else:
		var delta:int=9+(trips*7+t.number*3)%15
		y=clampi(z+(delta if trips%2==0 else -delta),bounds.x,bounds.y)
		if absi(y-z)<5: y=clampi(z+(delta if y<=z else -delta),bounds.x,bounds.y)
	var s:Vector4=course(t).section(y)
	return Vector2(s.x,y)

func _schedule(t):
	if t.culture.dock==t.Site.NONE or t.tick<next or t.tick%30!=0 or t.living.is_empty(): return
	var id:=_worker(t)
	if id<0: return
	if built<LABOR:
		if built==0 and (t.trades._free(t).x<COST.x+4 or t.completed<t.huts.size()): return
		reserve(t,BUILD,[id])
		return
	var explore:=reach!=limits(t) and (surveys==0 or trips>=surveys or fish>=CAPACITY-2)
	if not explore and fish>CAPACITY-3: return
	var goal:=_destination(t,explore)
	if absf(goal.y-t.site.water.y)<4.:
		if not explore: return
		if goal.y<reach.x: reach.x=int(goal.y)
		else: reach.y=int(goal.y)
		return
	reserve(t,SURVEY if explore else FISH,[id])
	target=goal

func evacuate(t):
	# A partial hull keeps its paid materials. Voyages have their own crew ledger.
	if phase==WAIT and job in [BUILD,FISH,SURVEY]: _release(t)

func advance(t,net):
	if net.mode==net.WAR and net.leg==net.OUT and net.dest==t.number:
		if job==REST: return
		if phase==WAIT and not (job==BUILD and built>0):
			_release(t)
			return
	if job==REST:
		_schedule(t)
		return
	if job in [BARTER,COLONY]: return
	var worker=t.people[crew[0]]
	if phase==WAIT:
		if job==BUILD and built>0:
			if worker.task!=t.SHIPWRIGHT:
				if t.tick-started>900:
					_release(t)
					return
				if not gathered(t): return
				worker.task=t.SHIPWRIGHT
			built+=1
			if built%10==0:
				var sounds=t.eco.sounds
				sounds.emit(sounds.FINISH if built==LABOR else (sounds.SAW if built%40==0 else sounds.WOOD),worker.cell,worker.id)
			if built==LABOR:
				t.trades.learn(t,worker,t.Trades.BUILD,6)
				last="Botadura de la "+boat_name(t.number)
				net.realms.record(t.family.clock,net.realms.place_name(t.number)+" · "+last)
				reach=Vector2i(t.site.water.y,t.site.water.y)
				_release(t)
				next=t.tick+24
			return
		if t.tick-started>900:
			_release(t)
			return
		if not gathered(t): return
		if job==BUILD:
			if t.trades._free(t).x<COST.x+2:
				_release(t)
				return
			t.stock-=COST
			built=1
			worker.task=t.SHIPWRIGHT
		else: sail(t,target)
		return
	if phase==NET:
		elapsed+=1
		if elapsed<48: return
		var key:=Vector2i(lane(t),floori(target.y/16.))
		catch_size=net.fishery.harvest(key,mini(3,CAPACITY-fish))
		caught+=catch_size
		turn()
		return
	if not _at_sea(t): return
	if phase==OUT:
		if job==SURVEY:
			surveys+=1
			reach.x=mini(reach.x,int(target.y))
			reach.y=maxi(reach.y,int(target.y))
			last="Explorados %d m de río"%(reach.y-reach.x)
			net.realms.record(t.family.clock,net.realms.place_name(t.number)+" · "+last)
			turn()
		else:
			phase=NET
			elapsed=0
		return
	if job==FISH:
		fish+=catch_size
		trips+=1
		last="Última pesca · %d peces"%catch_size
		catch_size=0
	worker.trips+=1
	t.trades.learn(t,worker,t.Trades.HAUL,2)
	_release(t)

func valid(t,net) -> bool:
	if built<0 or built>LABOR or job<REST or job>FERRY or phase<WAIT or phase>BACK: return false
	if parent< -1 or parent>=t.number or (t.culture.dock==t.Site.NONE and (job!=REST or built!=0)): return false
	if started<0 or started>t.tick or next<0 or next>t.tick+180 or last.length()>96: return false
	if mini(mini(sales,colonies),mini(trips,surveys))<0 or colonies>net.towns.size()-1 or sales>net.swaps: return false
	if held<0 or held>fish or fish>CAPACITY or eaten<0 or eaten>t.meals or caught!=fish+catch_size+eaten: return false
	if catch_size<0 or catch_size>3 or (catch_size!=0 and (job!=FISH or phase!=BACK)): return false
	var reserved:=0
	for p in t.living:
		if p.task==t.EAT and p.reserved==1: reserved+=1
		if p.task in [t.SAIL,t.SHIPWRIGHT] and p.id not in crew: return false
	if reserved!=held: return false
	if built<LABOR:
		if job not in [REST,BUILD] or reach!=Vector2i.ZERO: return false
		if caught+surveys+trips+sales+colonies!=0: return false
	else:
		var bounds:=limits(t)
		if job==BUILD or reach.x>t.site.water.y or reach.y<t.site.water.y or reach.x<bounds.x or reach.y>bounds.y: return false
	if not target.is_finite(): return false
	if phase==WAIT:
		if duration!=0 or elapsed!=0: return false
		if job in [SURVEY,FISH]:
			if not target.is_equal_approx(_destination(t,job==SURVEY)): return false
		elif target!=Vector2.ZERO: return false
	if job==REST: return crew.is_empty() and phase==WAIT
	if crew.is_empty() or (job!=COLONY and crew.size()!=1) or (phase==NET and job!=FISH): return false
	if job==BUILD and phase!=WAIT or job==COLONY and phase==BACK or job==FERRY and phase!=BACK: return false
	if job in [COLONY,BARTER]:
		if net.origin!=t.number: return false
		if job==BARTER and net.mode!=net.TRADE: return false
		if job==COLONY and net.mode not in [net.FOUND,net.MOVE]: return false
		if job==COLONY and net.mode==net.MOVE and (net.dest<0 or net.dest>=net.towns.size() or net.towns[net.dest].port.parent!=t.number): return false
		if crew.size()!=net.party.size()+(1 if job==COLONY else 0) or net.leg!=phase_to_leg(net): return false
		for i in net.party.size():
			if crew[i]!=net.party[i]: return false
	if phase!=WAIT:
		if target.y<limits(t).x or target.y>limits(t).y: return false
		var profile:Vector4=course(t).section(target.y)
		if target.x<profile.x-profile.y+1. or target.x>profile.x+profile.z-1.: return false
		if job in [COLONY,BARTER]:
			if net.dest<0 or net.dest>=net.towns.size(): return false
			var b=net.towns[net.dest]
			if not known(t,b.site.water) or not target.is_equal_approx(b.port.berth(b,job==COLONY)): return false
		if duration!=_length(t) or elapsed<0 or elapsed>(47 if phase==NET else duration): return false
	for i in crew.size():
		var id:=crew[i]
		if id<0 or id>=t.people.size() or crew.find(id)!=i or id in net.campaign.defenders: return false
		var p=t.people[id]
		if not p.alive or p.village!=t.number or (p.age<18 and job!=COLONY): return false
		if id in net.party and job not in [COLONY,BARTER]: return false
		if phase!=WAIT:
			if p.task!=t.SAIL or p.walking() or p.cell!=t.site.water or not p.current.is_equal_approx(sample(t,fraction())): return false
		elif p.task!=t.SHIPWRIGHT and p.task>t.MEET: return false
		elif p.task==t.SHIPWRIGHT and (job!=BUILD or built==0): return false
	return true

func phase_to_leg(net) -> int:
	return net.GATHER if phase==WAIT else (net.OUT if phase==OUT else net.BACK)
