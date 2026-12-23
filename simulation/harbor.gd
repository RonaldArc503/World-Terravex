extends RefCounted

# One working boat per pier. The crew belong to the population register.
# Aboard, their land reservation stays at the embarkation point until landing.
enum {REST, BUILD, SURVEY, FISH, BARTER, COLONY, FERRY, TRANSPORT}
enum {WAIT, OUT, NET, BACK}
const JOBS:=["Amarrada","Construcción","Exploración","Pesca","Comercio","Colonización","Regreso al puerto","Transporte militar"]
const NAMES:=["Alondra","Garza","Mirlo","Gaviota"]
func boat_name(i:int) -> String:
	return NAMES[i] if i<NAMES.size() else "Garza "+str(i+1)

const COST:=Vector2i(8,0)
const Coast=preload("res://simulation/coast.gd")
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
var _chart:Dictionary[Vector2,PackedVector2Array]={}
var _revision:=-1
var _cuts:=-1
var _coast:=Coast.new()

func pier(t) -> Vector2i:
	return t.culture.dock if t.culture.dock!=t.Site.NONE else t.site.water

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
	if Coast.is_sea(t.eco.map):
		var limit:int=t.eco.map.extent-8
		return Vector2i(-limit,limit-1)
	var w=course(t)
	var z:int=t.site.water.y
	var ends:=Vector2i(10-w.limit,w.limit-10)
	for fall:float in w.falls:
		if absf(z-fall)<3.: return Vector2i(z,z)
		if z<fall: ends.y=mini(ends.y,floori(fall-3.))
		else: ends.x=maxi(ends.x,ceili(fall+3.))
	return Vector2i(mini(ends.x,z),maxi(ends.y,z))

func known(t,c:Vector2i) -> bool:
	if Coast.is_sea(t.eco.map): return surveys>0 and t.nav.area.has_point(c)
	return surveys>0 and c.y>=reach.x and c.y<=reach.y and lane(t)==t.eco.map.lane(c.x)

func connects(t,b) -> bool:
	if t.damage.leveled(t.Damage.DOCK) or b.damage.leveled(b.Damage.DOCK): return false
	if not ready() or b.culture.dock==b.Site.NONE: return false
	if not known(t,b.site.water) and (surveys==0 or t.eco.map.edits.cells.is_empty()): return false
	return navigable(t,b.port.berth(b))

# A single point denotes the original river spline. Only survey an alternate
# wet path if a brush has changed a bend, or two distinct rivers now meet.
func passage(t,goal:Vector2) -> PackedVector2Array:
	var m=t.eco.map
	var start:=berth(t)
	if m.edits.cells.is_empty() and not m.edits.ocean: return PackedVector2Array([start])
	if _revision!=m.edits.revision or _cuts!=m.craters.centers.size():
		_revision=m.edits.revision
		_cuts=m.craters.centers.size()
		_chart.clear()
	if _chart.has(goal): return _chart[goal]
	var first:=Vector2i(start.round())
	var end:=Vector2i(goal.round())
	if Coast.is_sea(m):
		if goal!=Vector2(end): return PackedVector2Array()
		var route:=_coast.route(t,first,end)
		if _chart.size()>=128: _chart.clear()
		_chart[goal]=route
		return route
	var bounds:=Rect2i(first,Vector2i.ONE).expand(end)
	var reroute:bool=lane(t)!=m.lane(goal.x)
	var w=course(t)
	for z in range(mini(first.y,end.y),maxi(first.y,end.y)+1):
		var x:=roundi(w.section(z).x)
		var lo:=mini(x,first.x) if z==first.y else x
		var hi:=maxi(x,first.x) if z==first.y else x
		if z==end.y:
			lo=mini(lo,end.x)
			hi=maxi(hi,end.x)
		bounds=bounds.expand(Vector2i(x,z))
		for j in range(lo-1,hi+2):
			if m.edits.cells.has(Vector2i(j,z)): reroute=true
	if not reroute:
		_chart[goal]=PackedVector2Array([start])
		return _chart[goal]
	var sea:=AStarGrid2D.new()
	sea.region=bounds.grow(24).intersection(t.nav.area)
	sea.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	sea.update()
	sea.fill_solid_region(sea.region,true)
	var queue:Array[Vector2i]=[first]
	var seen:Dictionary[Vector2i,bool]={first:true}
	var i:=0
	# Visit water only, bounded to the voyage corridor. Never cut a dry
	# corner or sail across a dry dam, a ford or an abrupt waterfall.
	while i<queue.size():
		var c:=queue[i]
		i+=1
		if not sea.region.has_point(c) or m.edits.depth_at(m,c)<=.35: continue
		sea.set_point_solid(c,false)
		if c==end: break
		var level:float=m.water_at(c.x,c.y)
		for d:Vector2i in t.nav.DIRS:
			var v:=c+d
			if seen.has(v) or not sea.region.has_point(v): continue
			if absf(m.water_at(v.x,v.y)-level)>.52: continue
			seen[v]=true
			queue.append(v)
	var path:=PackedVector2Array()
	if sea.region.has_point(end) and not sea.is_point_solid(end):
		path=sea.get_point_path(first,end)
		if path.size()>1:
			path[0]=start
			path[-1]=goal
	_chart[goal]=path
	return path

func navigable(t,goal:Vector2) -> bool:
	return not passage(t,goal).is_empty()

func reshape(t,net):
	if job==REST: return
	var safe:bool=not t.damage.leveled(t.Damage.DOCK) and t.nav.walkable(pier(t))
	if Coast.is_sea(t.eco.map) and berth(t)==Vector2(Coast.NONE): safe=false
	if job==TRANSPORT:
		for f in net.strategy.fronts:
			if not f.has("sea") or f.origin!=t.number: continue
			var landing=net.towns[f.dest]
			var end:Vector2=landing.port.berth(landing)
			safe=safe and landing.nav.walkable(landing.port.pier(landing)) and navigable(t,end)
			if underway(): safe=safe and target.is_equal_approx(end)
			break
	elif job in [BARTER,COLONY] and net.dest>=0:
		var landing=net.towns[net.dest]
		var end:Vector2=landing.port.berth(landing,job==COLONY)
		safe=safe and landing.nav.walkable(landing.site.water if job==COLONY else landing.port.pier(landing)) and navigable(t,end)
		if safe and underway() and job==COLONY: target=end
	elif job!=BUILD and job!=COLONY: safe=safe and navigable(t,target)
	if not safe:
		if job==TRANSPORT: net.strategy.Fleet.cancel(net,t)
		if job in [BARTER,COLONY]: net.interrupt_journey()
		if job!=REST: _release(t)
		return
	if not underway(): return
	var before:=duration
	duration=_length(t)
	if phase!=NET: elapsed=roundi(float(elapsed)*duration/maxi(1,before))
	for id in crew:
		t.people[id].current=sample(t,fraction())
		t.people[id].previous=t.people[id].current

func berth(t,landing:=false) -> Vector2:
	if Coast.is_sea(t.eco.map):
		return Vector2(Coast.mooring(t.eco.map,t.site.water if landing else pier(t)))
	var c:Vector2i=t.site.water
	var s:Vector4=course(t).section(c.y)
	var side:=signf(c.x-s.x)
	var radius:=s.y if side<0. else s.z
	return Vector2(s.x+side*maxf(0.,radius-(1.6 if landing else 3.18)),c.y)

# Interpolate across the width at both ends, following the exact centre of
# every bend between them. Fractional progress is reconstructed from ticks.
func sample(t,progress:float) -> Vector3:
	var start:=berth(t)
	var offshore:=Coast.is_sea(t.eco.map)
	if offshore and start==Vector2(Coast.NONE): return t.point(pier(t))
	if not underway(): return Vector3(start.x,t.eco.map.water_at(start.x,start.y),start.y)
	if not t.eco.map.edits.cells.is_empty():
		var path:=passage(t,target)
		if path.size()>1:
			var cursor:=clampf(progress,0.,1.)*(path.size()-1)
			var i:=floori(cursor)
			var v:=path[i].lerp(path[mini(i+1,path.size()-1)],cursor-i)
			return Vector3(v.x,t.eco.map.water_at(v.x,v.y),v.y)
	if offshore: return Vector3(start.x,t.eco.map.water_at(start.x,start.y),start.y)
	var w=course(t)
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
	if not t.eco.map.edits.cells.is_empty():
		var path:=passage(t,target)
		if path.size()>1: return maxi(12,ceili((path.size()-1)*3.4))
	if Coast.is_sea(t.eco.map): return 12
	var start:=berth(t)
	var w=course(t)
	var distance:=absf(start.x-w.section(start.y).x)+absf(start.y-target.y)+absf(target.x-w.section(target.y).x)
	return maxi(12,ceili(distance*3.4))

func _worker(t,excluded:Array=[]) -> int:
	var choice:=-1
	var best:=-INF
	for p in t.living:
		if p.service.unit or p.service.alert or p.booked or p.bridge_work or p.id in excluded or p.age<18 or p.age>=60 or p.due>0: continue
		if p.energy<.33 or p.thirst>.65 or p.appetite>.64: continue
		var score:float=p.energy*8.-p.cell.distance_to(pier(t))+p.skill[t.Trades.HAUL]*.08
		if score>best:
			best=score
			choice=p.id
	return choice

func reserve(t,kind:int,ids:Array) -> bool:
	if t.damage.leveled(t.Damage.DOCK): return false
	if Coast.is_sea(t.eco.map) and (t.culture.dock==Coast.NONE or berth(t)==Vector2(Coast.NONE)): return false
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
		if p.task!=t.MEET or p.walking() or p.cell!=pier(t): return false
	return true

func _release(t):
	# A recovered fishing boat brings back its already counted catch even
	# when the crew was lost. The ordinary landing has already cleared it.
	if job==FISH and catch_size>0:
		fish+=catch_size
		catch_size=0
	for id in crew:
		var p=t.people[id]
		p.booked=false
		# Interrupting a crossing can already have released a passenger's
		# task through the network. The land reservation is still at the pier.
		if underway() or p.task>=t.MEET:
			p.current=t.point(p.cell)
			p.previous=p.current
		if p.task>=t.MEET:
			if p.travel>0.:
				t.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
				p.travel=0.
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
		p.path=PackedVector2Array()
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
		last="Trueque marítimo completado" if Coast.is_sea(t.eco.map) else "Trueque por río completado"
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
	if Coast.is_sea(t.eco.map):
		var start:=berth(t)
		var heading:=(start-Vector2(pier(t))).normalized()
		var angle:=fmod((surveys+trips)*2.399963,TAU)
		# Sound different bearings, preferring offshore water. On a narrow
		# strait the next candidate can be along the bank instead.
		for span in ([44,28,15,8] if explore else [16,11,7]):
			for turn in 12:
				var point:=(start+heading.rotated(angle+turn*TAU/12.)*float(span)).round()
				if not Coast.afloat(t.eco.map,Vector2i(point)): continue
				if navigable(t,point): return point
		return start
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
	var offshore:=Coast.is_sea(t.eco.map)
	if offshore and (not t.nav.walkable(pier(t)) or berth(t)==Vector2(Coast.NONE)): return
	var id:=_worker(t)
	if id<0: return
	if built<LABOR:
		if built==0 and (t.trades._free(t).x<COST.x+4 or (not offshore and t.completed<t.huts.size())): return
		reserve(t,BUILD,[id])
		return
	var explore:=reach!=limits(t) and (surveys==0 or trips>=surveys or fish>=CAPACITY-2)
	if offshore: explore=surveys==0 or (surveys<4 and (trips>=surveys or fish>=CAPACITY-2))
	if not explore and fish>CAPACITY-3: return
	var goal:=_destination(t,explore)
	if not navigable(t,goal):
		next=t.tick+120
		return
	if not offshore and absf(goal.y-t.site.water.y)<4.:
		if not explore: return
		if goal.y<reach.x: reach.x=int(goal.y)
		else: reach.y=int(goal.y)
		return
	if reserve(t,SURVEY if explore else FISH,[id]): target=goal

func evacuate(t):
	# A partial hull keeps its paid materials. Voyages have their own crew ledger.
	if phase==WAIT and job in [BUILD,FISH,SURVEY]: _release(t)

func advance(t,net):
	if job==TRANSPORT: return # One clock, advanced with the active army.
	if phase==WAIT and t.damage.leveled(t.Damage.DOCK) and job in [REST,BUILD,FISH,SURVEY]:
		if job!=REST: evacuate(t)
		return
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
				reach=Vector2i(pier(t).y,pier(t).y)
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
		if Coast.is_sea(t.eco.map): key.x=floori(target.x/16.)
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
			if Coast.is_sea(t.eco.map): last="Travesía de exploración · %d m"%(passage(t,target).size()-1)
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
	var offshore:=Coast.is_sea(t.eco.map)
	if t.eco.map.channels.is_empty() and not offshore and (t.culture.dock!=t.Site.NONE or built or job!=REST): return false
	if not net.strategy.Fleet.valid(net,t): return false
	if built<0 or built>LABOR or job<REST or job>TRANSPORT or phase<WAIT or phase>BACK: return false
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
		if job==BUILD or reach.x>pier(t).y or reach.y<pier(t).y or reach.x<bounds.x or reach.y>bounds.y: return false
	if not target.is_finite(): return false
	if phase==WAIT:
		if duration!=0 or elapsed!=0: return false
		if job in [SURVEY,FISH]:
			if offshore:
				if not navigable(t,target): return false
			elif not target.is_equal_approx(_destination(t,job==SURVEY)): return false
		elif target!=Vector2.ZERO: return false
	if job==REST: return crew.is_empty() and phase==WAIT
	if job!=TRANSPORT and (crew.is_empty() or (job!=COLONY and crew.size()!=1)): return false
	if phase==NET and job!=FISH: return false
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
		if not navigable(t,target): return false
		var rerouted:=passage(t,target).size()>1
		if not rerouted and (target.y<limits(t).x or target.y>limits(t).y): return false
		if not offshore:
			var profile:Vector4=t.eco.map.channels[t.eco.map.lane(target.x)].section(target.y)
			if target.x<profile.x-profile.y+1. or target.x>profile.x+profile.z-1.: return false
		if job in [COLONY,BARTER]:
			if net.dest<0 or net.dest>=net.towns.size(): return false
			var b=net.towns[net.dest]
			if not known(t,b.site.water) and not rerouted: return false
			if not target.is_equal_approx(b.port.berth(b,job==COLONY)): return false
		if duration!=_length(t) or elapsed<0 or elapsed>(47 if phase==NET else duration): return false
	for i in crew.size():
		var id:=crew[i]
		if id<0 or id>=t.people.size() or crew.find(id)!=i or id in net.campaign.defenders: return false
		var p=t.people[id]
		if not p.alive or p.village!=t.number or (p.age<18 and job!=COLONY): return false
		if id in net.party and job not in [COLONY,BARTER]: return false
		if phase!=WAIT:
			if p.task!=t.SAIL or p.walking() or (p.cell!=pier(t) and job!=TRANSPORT) or not p.current.is_equal_approx(sample(t,fraction())): return false
		elif p.task!=t.SHIPWRIGHT and p.task>t.MEET: return false
		elif p.task==t.SHIPWRIGHT and (job!=BUILD or built==0): return false
	return true

func phase_to_leg(net) -> int:
	return net.GATHER if phase==WAIT else (net.OUT if phase==OUT else net.BACK)
