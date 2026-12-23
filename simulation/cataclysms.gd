extends RefCounted

const Sim=preload("res://simulation/walkers.gd")

enum {VOID=4, TSAR, NUCLEAR, ECLIPSE}
# Zero denotes a world event. The gauntlet never enters the terrain pass.
const RADIUS:=[0,0,5,2,14,77,12,0]
const LEGACY_TSAR_RADIUS:=38
const PREVIOUS_TSAR_RADIUS:=112
const TSAR_WAVE_TIME:=4.
const TITLES:=["","Incendiar","Apagar","Rayo","Agujero negro","Bomba Zar","Bomba nuclear","Guantelete del Eclipse"]
const WINDUP:=[0.,0.,0.,0.,1.65,2.1,2.1,1.85]
const TSAR_STRETCH:=1.30
const TSAR_TAIL:=.90
const DURATION:=[0.,0.,0.,0.,3.,7.1+TSAR_TAIL,5.4,3.8]
const LIMIT:=24
# A dense Zar wave has to clear a town before the survivors start pathfinding
# across a crater. Keep one capped budget even for simultaneous impacts.
const TSAR_CROWD:=1000
const TSAR_BATCH:=64
const TSAR_MAX_BATCH:=4*LIMIT
const LONG_LIFE:=1700
const SHORT_LIFE:=1070
const GRADIENT:=.51
const NO_EXPIRY:=2147483647 # Expiration ticks are stored in Vector3i.y.

static func soil_duration(c:Vector2i,mark:Vector3i) -> int:
	return mark.y-mark.x-posmod(hash(c),285)

var events:Array=[]
var revision:=0
var new_ash:Array[Vector2i]=[]
var regrowth:=0
var _next_expiry:=NO_EXPIRY
var _shells:={}
var serial:=0

# The cloud keeps its own eight-second animation regardless of wave range.
static func blast_time(kind:int,time:float) -> float:
	if kind!=TSAR or time<=0.: return time
	return maxf(time/TSAR_STRETCH,time-TSAR_TAIL)

# Saved waves keep their original target rings. Only the earliest saves
# predate the radius field, craters and spray.
static func radius_of(e:Dictionary) -> int:
	return e.get("radius",LEGACY_TSAR_RADIUS) if e.kind==TSAR else RADIUS[e.kind]

static func front(kind:int,time:float,radius:=0) -> float:
	if kind==VOID: return 1.
	var duration:=.91
	if kind==TSAR: duration=1.72*TSAR_STRETCH if radius==LEGACY_TSAR_RADIUS else TSAR_WAVE_TIME
	var u:=clampf(time/duration,0.,1.)
	return 1. if u>=1. else u*(1.65-.65*u)

func _cache(radius:int):
	if _shells.has(radius) or radius==0: return
	var bands:=[]
	for i in radius+1: bands.append([])
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var v:=Vector2i(x,y)
			var ring:=ceili(v.length())
			if ring<=radius: bands[ring].append(v)
	_shells[radius]=bands

func cast(sim,kind:int,c:Vector2i):
	if sim.map.version<2 or kind<VOID or kind>ECLIPSE or not sim.nav.area.has_point(c): return
	_cache(RADIUS[kind])
	serial+=1
	var event:={"kind":kind,"cell":c,"time":-WINDUP[kind],"seed":hash(Vector3i(sim.tick,serial,sim.map.world_seed))}
	if kind==TSAR:
		event.radius=RADIUS[kind]
		event.origin_y=sim.map.height(c.x,c.y)
	events.append(event)

# Select from one list, never from rounded per-village quotas. Copy only
# IDs so the draw survives save/load and never retains a dead Person.
func _begin(sim:Sim,e:Dictionary):
	var kind:int=e.kind
	var radius:=radius_of(e)
	e.ring=0
	e.cursor=0
	if kind!=ECLIPSE: e.terrain_ring=0
	e.counts=Vector3i.ZERO
	var net:=sim.routes
	if net.mode==net.WAR and net.leg!=net.BACK:
		var seats:Array=net.realms.seats
		net.strategy._adopt_campaign(net,seats[net.origin].capital,seats[net.dest].capital)
	e.targets=[]
	e.sites=[]
	for i in radius+1:
		e.targets.append([])
		e.sites.append([])
	var center:=Vector2(e.cell)
	for town in sim.routes.towns:
		for p in town.living:
			if p.service.health<=0: continue
			if kind==ECLIPSE:
				e.targets[0].append(p.id)
				continue
			var at:Vector3=p.service.position if p.service.joined>=0 else p.current
			var band:=ceili(Vector2(at.x,at.z).distance_to(center))
			if band<=radius: e.targets[band].append(p.id)
		if kind==ECLIPSE: continue
		var bomb:=kind in [TSAR,NUCLEAR]
		for key in town.damage.targets(town,true,bomb):
			var dist:float
			if bomb or key.x==town.Damage.HOUSE:
				dist=town.damage.blast_distance(town,key,e.cell)
			else:
				var pt:Vector3=town.damage.point(town,key)
				dist=center.distance_to(Vector2(pt.x,pt.z))
			if dist<=radius:
				e.sites[ceili(dist)].append(Vector3i(town.number,key.x,key.y))
	if kind==ECLIPSE:
		var ids:Array=e.targets[0]
		var rng:=RandomNumberGenerator.new()
		rng.seed=e.seed
		for i in ids.size()/2:
			var j:=rng.randi_range(i,ids.size()-1)
			var swap=ids[i]
			ids[i]=ids[j]
			ids[j]=swap
		for i in range(ids.size()/2,ids.size()):
			var p=sim.town.people[ids[i]]
			if not p.booked and not p.service.alert:
				if p.task==sim.town.IDLE: p.remaining=maxi(p.remaining,6+p.id%13)
				sim.eco.reaction(p.current,8,p.id)
		ids.resize(ids.size()/2)
		return
	for i in sim.animals.size():
		if sim.animals[i].action==sim.ABSENT: continue
		var pos:Vector3=sim.positions[i]
		var k:=ceili(center.distance_to(Vector2(pos.x,pos.z)))
		if k<=radius: e.targets[k].append(-i-1)

func _terrain(sim:Sim,e:Dictionary,index:int):
	var kind:int=e.kind
	var radius:=radius_of(e)
	var c:Vector2i=e.cell
	var eco:=sim.eco
	var wild:=sim.wild
	var visible:=eco.witnesses.has_area()
	var area:=sim.nav.area
	var life_limit:=LONG_LIFE if kind==TSAR else SHORT_LIFE
	# Even a cell at the very edge lives at least this long. Overlapping
	# waves may postpone expiry, but cannot make this lower bound unsafe.
	_next_expiry=mini(_next_expiry,sim.tick+int(life_limit*(1.-GRADIENT)))
	var cratering:=kind==TSAR and radius!=LEGACY_TSAR_RADIUS
	if cratering and index==sim.map.craters.RADIUS:
		var cuts=sim.map.craters
		cuts.carve(sim,c,maxf(0.,cuts.clock-e.time+.5))
		regrowth+=1
	for v:Vector2i in _shells[radius][index]:
		var cell:=c+v
		if not area.has_point(cell): continue
		var seed:int=eco.ash.get(cell,Vector3i.ZERO).z
		if eco.trees.has(cell):
			var tree=eco.trees[cell]
			seed=tree.kind+1
			eco.reaction(tree.point,kind,tree.art,c,tree.height(),1)
			eco._remove(tree)
			eco.deaths+=1
			e.counts.z+=1
		if wild.fires.erase(cell): wild.revision+=1
		wild.wet.erase(cell)
		wild.ground.erase(cell)
		var variation:=hash(cell)
		var life:=int(life_limit*(1.-GRADIENT*v.length()/radius)+posmod(variation,285))
		eco.ash[cell]=Vector3i(sim.tick,sim.tick+life,seed)
		if visible: new_ash.append(cell)
		if kind!=VOID and index>1 and posmod(variation,94)==0 and sim.map.distance_to_bank(cell.x,cell.y)>.1:
			wild.light_ground(sim,cell)
	for slot:Vector3i in e.sites[index]:
		var t=sim.routes.towns[slot.x]
		var key:=Vector2i(slot.y,slot.z)
		var ruin:bool=t.damage.sites.has(key) and t.damage.sites[key].hp==0
		if kind in [TSAR,NUCLEAR]: t.damage.level(t,key)
		elif not ruin: t.damage.strike(t,key,100,false)
		if key.x==t.Damage.BRIDGE: t.damage.collapse_bridge(t,sim)
		if cratering: t.damage.sites[key].scattered=true
		if ruin: continue
		var point:Vector3=t.damage.point(t,key)
		eco.reaction(point,kind,key.x,c,1.,2,slot)
		sim.routes.campaign.active=true
		if key.x in [t.Damage.HOUSE,t.Damage.GATE]: t.Evac.rehouse(sim.routes,t)
		e.counts.y+=1
	revision+=1

func _resolve(sim:Sim,e:Dictionary,budget:int) -> int:
	var kind:int=e.kind
	var radius:=radius_of(e)
	var net:=sim.routes
	var changed:={}
	var last:=floori(front(kind,e.time,radius)*radius+.0001)
	# Buildings and terrain follow the visible front. A large crowd in an
	# earlier ring (or another wave) can use the entire casualty budget.
	if kind!=ECLIPSE:
		while e.terrain_ring<=last:
			_terrain(sim,e,e.terrain_ring)
			e.terrain_ring+=1
	while e.ring<=last and budget>0:
		var ids:Array=e.targets[e.ring]
		var due:=ids.size()
		if kind==ECLIPSE:
			due=ceili(due*clampf(e.time/.78,0.,1.))
		while e.cursor<due and budget>0:
			var id:int=ids[e.cursor]
			e.cursor+=1
			if id<0:
				var i:=-1-id
				if sim.animals[i].action==sim.ABSENT: continue
				sim.eco.reaction(sim.positions[i],kind,sim.animals[i].kind,e.cell,sim.SIZE[sim.animals[i].kind],3)
				sim.take_prey(i)
				sim.wild.risk.animals_lost+=1
				continue
			var p:=sim.town.people[id]
			if not p.alive or p.service.health<=0: continue
			net.campaign.active=true
			sim.eco.reaction(p.service.position if p.service.joined>=0 else p.current,kind,id,e.cell)
			changed[p.village]=true
			p.service.health=0
			sim.wild.risk.burns.erase(id)
			sim.wild.risk._loss(sim,p,TITLES[kind],true)
			e.counts.x+=1
			budget-=1
		if e.cursor<ids.size(): break
		e.cursor=0
		e.ring+=1
	if not changed.is_empty():
		# Filter formations and projectiles once per batch, not once per
		# soldier. Finish all casualties before withdrawing an empty column.
		for i in changed:
			var t:=net.towns[i]
			if t.guard.fallen_now.is_empty(): continue
			var column:Dictionary=net.strategy.deployed[t.guard.fallen_now[0]]
			net.strategy._casualties(net,t,net.strategy.fronts,column)
		for column in net.strategy.fronts.duplicate():
			if not column.party.is_empty(): continue
			if column.phase==net.strategy.RETURN: net.strategy.fronts.erase(column)
			else: net.strategy.withdraw(net,column,TITLES[kind])
		for i in changed:
			var t:=net.towns[i]
			net.changed(i)
			if t.completed<2: continue
			for p in t.living:
				if p.home<0:
					t.family.house(t)
					break
		net.realms.sync(net.towns)
		net.sovereignty.reconcile(net)
	if e.ring>radius:
		e.done=true
		e.erase("targets")
		e.erase("sites")
	return budget

func _report(e:Dictionary) -> String:
	if e.kind==ECLIPSE: return "Eclipse mundial · %d desaparecidos"%e.counts.x
	return "%s · %d bajas · %d edificios · %d árboles"%[TITLES[e.kind],e.counts.x,e.counts.y,e.counts.z]

func _batch(e:Dictionary,delta:float) -> int:
	if e.kind!=TSAR: return LIMIT
	# Ring lengths survive save/load and never shrink as the cursor advances.
	var count:=0
	for ids:Array in e.targets:
		count+=ids.size()
		if count>TSAR_CROWD:
			return clampi(roundi(delta*60.*TSAR_BATCH),TSAR_BATCH,TSAR_MAX_BATCH)
	return LIMIT

# Keep effects in real time while the simulation is paused. All simultaneous
# waves share a frame budget, including contacts outside the current view.
func update(sim,delta:float) -> String:
	var result:=""
	if not events.is_empty(): sim.map.craters.clock+=delta
	var spent:=0
	for i in range(events.size()-1,-1,-1):
		var e:Dictionary=events[i]
		e.time+=delta
		if e.time<0.: continue
		if not e.has("done") and (spent<LIMIT or e.kind!=ECLIPSE):
			if not e.has("targets"): _begin(sim,e)
			var budget:=maxi(0,_batch(e,delta)-spent)
			spent+=budget-_resolve(sim,e,budget)
			if e.has("done"): result=_report(e)
		if e.time>=DURATION[e.kind] and e.has("done"): events.remove_at(i)
	return result

# Used by headless world tests without a render clock.
func impact(sim,kind:int,c:Vector2i) -> String:
	cast(sim,kind,c)
	var e:Dictionary=events.pop_back()
	e.time=DURATION[kind]
	if kind==TSAR: sim.map.craters.clock+=e.time
	_begin(sim,e)
	_resolve(sim,e,2147483647)
	return _report(e)

func advance(sim:Sim):
	var eco:=sim.eco
	if eco.ash.is_empty() or sim.tick%30: return
	# The renderer still receives its cooling ticks while no trees can
	# regrow. Avoid copying and scanning the whole blast on those ticks.
	revision+=1
	regrowth+=1
	if sim.tick<_next_expiry: return
	_next_expiry=NO_EXPIRY
	for cell:Vector2i in eco.ash.keys():
		var mark:Vector3i=eco.ash[cell]
		if sim.tick<mark.y:
			_next_expiry=mini(_next_expiry,mark.y)
			continue
		eco.ash.erase(cell)
		if mark.z and eco.suitable_wild(cell):
			eco._add(cell,mark.z-1)
			eco.born+=1

func restore(sim,data) -> bool:
	if not data is Dictionary or not data.get("ash") is Dictionary or not data.get("events") is Array: return false
	for c in data.ash:
		var v=data.ash[c]
		if not c is Vector2i or not sim.nav.area.has_point(c) or not v is Vector3i: return false
		if v.x<0 or v.x>sim.tick or v.y<=v.x or v.y>v.x+2000 or v.z<0 or v.z>sim.eco.FRUIT.size(): return false
		_next_expiry=mini(_next_expiry,v.y)
	events=data.events.duplicate(true)
	for e in events:
		if not e is Dictionary or not e.get("cell") is Vector2i or not sim.nav.area.has_point(e.cell): return false
		if not e.get("kind") is int or e.kind<VOID or e.kind>ECLIPSE: return false
		if not e.get("time") is float or not is_finite(e.time) or e.time< -WINDUP[e.kind]: return false
		if not e.has("seed"):
			if e.time>=0.: e.done=true
			e.seed=hash(e.cell)
		if not e.seed is int: return false
		if e.has("radius") and (e.kind!=TSAR or not e.radius is int or e.radius not in [LEGACY_TSAR_RADIUS,PREVIOUS_TSAR_RADIUS,RADIUS[TSAR]]): return false
		if e.has("origin_y") and (e.kind!=TSAR or not e.origin_y is float or not is_finite(e.origin_y) or absf(e.origin_y)>100.): return false
		var radius:=radius_of(e)
		_cache(radius)
		if not e.has("targets"): continue
		if not e.get("counts") is Vector3i or not e.get("ring") is int or not e.get("cursor") is int: return false
		if not e.targets is Array or not e.get("sites") is Array or e.targets.size()!=radius+1 or e.sites.size()!=radius+1: return false
		if e.ring<0 or e.ring>radius or e.cursor<0: return false
		if e.kind!=ECLIPSE:
			# Before the two cursors were split, a partial ring had already
			# cleared its terrain. Never replay it on the first frame back.
			var cleared:int=e.ring+int(e.cursor>0)
			if not e.has("terrain_ring"): e.terrain_ring=cleared
			if not e.terrain_ring is int or e.terrain_ring<cleared or e.terrain_ring>radius+1: return false
		for j in radius+1:
			if not e.targets[j] is Array or not e.sites[j] is Array: return false
			for id in e.targets[j]:
				if not id is int or id< -sim.animals.size() or id>=(sim.town.people.size() if sim.town else 0): return false
			for s in e.sites[j]:
				if not s is Vector3i or s.x<0 or s.x>=sim.routes.towns.size(): return false
				var t=sim.routes.towns[s.x]
				if Vector2i(s.y,s.z) not in t.damage.targets(t,true,e.kind in [TSAR,NUCLEAR]): return false
		if e.cursor>e.targets[e.ring].size(): return false
	sim.eco.ash.assign(data.ash)
	# Older saves contain no impact flag. Long-lived ash is unique to the
	# Tsar. Leave ordinary siege ruins and repaired sites untouched.
	for t in sim.routes.towns:
		for k in t.damage.sites:
			var d:Dictionary=t.damage.sites[k]
			if d.hp!=0 or d.has("leveled"): continue
			var point:Vector3=t.damage.point(t,k)
			var cell:=Vector2i(roundi(point.x),roundi(point.z))
			var mark:Vector3i=sim.eco.ash.get(cell,Vector3i.ZERO)
			if mark.x>=d.since and soil_duration(cell,mark)>SHORT_LIFE: d.leveled=true
	revision+=1
	return true
