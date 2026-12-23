extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Sim=preload("res://simulation/walkers.gd")
const FILL:=9
const THROW:=22
const IMPACT:=8
const RADIUS:=28
const NONE:=Town.Site.NONE

static func center(t:Town,k:Vector2i) -> Vector2i:
	var pos:=t.damage.point(t,k)
	return Vector2i(roundi(pos.x),roundi(pos.z))

static func burning(sim:Sim,t:Town,c:Vector2i) -> bool:
	if not t.crossing.gaps.is_empty() and t.crossing.gaps.get(t.crossing.at(c),0)>0: return true
	if sim.wild.fires.has(c) and (sim.eco.trees.has(c) or sim.wild.ground.has(c)): return true
	for k in t.damage.sites:
		if t.damage.sites[k].fire>0 and center(t,k)==c: return true
	return false

static func _source(t:Town,p:Town.Person,c:Vector2i) -> Vector2i:
	var best:=NONE
	var cost:=INF
	for tap:Vector2i in [t.site.water]+t.wards.wells:
		if tap!=t.site.water and not t.damage.available(Town.Damage.WELL,t.wards.wells.find(tap)): continue
		var v:=tap if tap==t.site.water else t.wards._neighbour(t,tap,p.id)
		if v==NONE or not t.wards._reachable(t,v) or t.nav.barred.has(v): continue
		var score:=p.cell.distance_to(v)+v.distance_to(c)+t.wards._busy(t,v)*1.3
		if score>=cost: continue
		cost=score
		best=v
	return best

static func _hot(sim:Sim,v:Vector2i) -> bool:
	for y in range(v.y-1,v.y+2):
		for x in range(v.x-1,v.x+2):
			if sim.wild.fires.has(Vector2i(x,y)): return true
	for town in sim.routes.towns:
		for i in town.crossing.gaps:
			if town.crossing.gaps[i]>0 and v.distance_squared_to(town.crossing.cell(i))<=2: return true
		for key:Vector2i in town.damage.sites:
			if town.damage.sites[key].fire<=0: continue
			if key.x==Town.Damage.HOUSE:
				if sim.wild.risk.footprint(town,key.y).grow(1).has_point(v): return true
			elif v.distance_squared_to(center(town,key))<=2: return true
	return false

static func _stand(sim:Sim,t:Town,p:Town.Person,c:Vector2i) -> Vector2i:
	var best:=NONE
	var score:=INF
	for z in range(-3,4):
		for x in range(-3,4):
			var v:=c+Vector2i(x,z)
			var d:=c.distance_squared_to(v)
			if d<4 or d>13 or not t.wards._reachable(t,v) or t.nav.barred.has(v): continue
			if not t.nav.deck_gaps.has(c) and t.nav.bank[t.nav.index(v)]!=t.nav.bank[t.nav.index(c)]: continue
			if _hot(sim,v) or sim.wild.fires.has(Vector2i(Vector2(v+c)*.5)): continue
			var cost:=p.cell.distance_to(v)+.23*d+t.wards._busy(t,v)*1.6
			if cost>=score: continue
			best=v
			score=cost
	return best

static func _volunteers(sim:Sim,t:Town) -> Array[Town.Person]:
	var volunteers:Array[Town.Person]=[]
	for p in t.living:
		if p.travel!=0. or p.cargo!=Town.EMPTY or p.peer>=0 or p.energy<.27 or p.appetite>.75 or p.thirst>.8: continue
		if sim.wild.risk.burns.has(p.id) or p.age<18 or p.service.unit or p.service.alert or p.booked or p.due or p.sheltered: continue
		if p.task not in [Town.IDLE,Town.ROAM,Town.PICK,Town.CHOP,Town.MINE,Town.BUILD,Town.PLOW,Town.REAP]: continue
		volunteers.append(p)
	return volunteers

static func _send(sim:Sim,t:Town,c:Vector2i,volunteers:Array[Town.Person]) -> bool:
	var best:=INF
	var worker:Town.Person
	for p in volunteers:
		var score:=p.cell.distance_squared_to(c)
		if score>RADIUS*RADIUS or score>=best: continue
		best=score
		worker=p
	if not worker: return false
	var source:=_source(t,worker,c)
	if source==NONE or _stand(sim,t,worker,c)==NONE: return false
	var route:=t.nav.expedition(worker.cell,source)
	if route.is_empty() or route.size()>42: return false
	t._release(worker)
	if not t._plan(worker,Town.FETCH,source,FILL,{worker.cell:route}): return false
	worker.booked=true
	t.buckets[worker.id]=c
	t._event(worker.first_name+" busca agua para el incendio")
	return true

static func _dispatch(sim:Sim,t:Town):
	var available:=ceili(t.living.size()*.2)-t.buckets.size()
	if available<=0 or t.huts.is_empty() or t.living.is_empty(): return
	var reserved:={}
	for c in t.buckets.values(): reserved[c]=true
	var targets:Array[Vector2i]=[]
	for k in t.damage.sites:
		if t.damage.sites[k].fire<=0: continue
		var c:=center(t,k)
		if not reserved.has(c): targets.append(c)
	for i in t.crossing.gaps:
		var at_gap:=t.crossing.cell(i)
		if t.crossing.gaps[i]>0 and not reserved.has(at_gap): targets.append(at_gap)
	var trees:Array[Vector2i]=[]
	var at:=t.site.store
	for c in sim.wild.fires:
		if reserved.has(c): continue
		if at.distance_squared_to(c)>RADIUS*RADIUS:
			var outskirts:=false
			for h in t.huts:
				if h.door.distance_squared_to(c)<=144:
					outskirts=true
					break
			if not outskirts: continue
		if sim.eco.trees.has(c) or sim.wild.ground.has(c): trees.append(c)
	trees.sort_custom(func(a:Vector2i,b:Vector2i): return at.distance_squared_to(a)<at.distance_squared_to(b))
	targets.append_array(trees)
	# Give occupied buildings priority. Neighbours reserve distinct fires.
	if targets.is_empty(): return
	# An unsuccessful dispatch leaves the same neighbours eligible. Reuse
	# the list in resident order, keeping distance ties deterministic.
	var volunteers:=_volunteers(sim,t)
	if volunteers.is_empty(): return
	for c in targets:
		if _send(sim,t,c,volunteers): break

static func cool(t:Town,c:Vector2i,radius:int) -> int:
	var count:=t.crossing.cool(c,radius)
	for k in t.damage.sites:
		if t.damage.sites[k].fire>0 and center(t,k).distance_squared_to(c)<=radius*radius:
			t.damage.quench(t,k)
			count+=1
	return count

static func _pour(sim:Sim,t:Town,c:Vector2i):
	var count:=sim.wild.douse(c,2)+cool(t,c,2)
	sim.wild.extinguished+=count
	if count>0: t._event("Incendio apagado · "+str(count)+" focos")

static func advance(sim:Sim):
	for t in sim.routes.towns:
		for id in t.buckets.keys():
			var p:=t.people[id]
			var c:=t.buckets[id]
			var throwing:=p.task==Town.DOUSE and not p.walking() and p.remaining<THROW
			# Never drop a reserved edge in mid-step if another neighbour finishes first.
			if not throwing and not burning(sim,t,c):
				if p.travel==0.: t._release(p)
				continue
			if p.walking(): continue
			if p.task==Town.FETCH:
				if p.remaining>0: continue
				var goal:=_stand(sim,t,p,c)
				if goal==NONE or not t._plan(p,Town.DOUSE,goal,THROW): t._release(p)
			else:
				p.direction=Vector2(c-p.cell).normalized()
				if p.remaining==IMPACT: _pour(sim,t,c)
				if p.remaining==0: t._release(p)
		if (sim.tick+t.number)%5==0 and (not sim.wild.fires.is_empty() or not t.damage.sites.is_empty() or t.crossing.burning()):
			_dispatch(sim,t)

static func capture(sim:Sim) -> Dictionary:
	var orders:={}
	for t in sim.routes.towns: orders.merge(t.buckets)
	return orders

static func restore(sim:Sim,orders) -> bool:
	if not orders is Dictionary: return false
	var count:=0
	for t in sim.routes.towns:
		for p in t.living:
			if p.task not in [Town.FETCH,Town.DOUSE]: continue
			var c=orders.get(p.id)
			if not c is Vector2i or not t.nav.area.has_point(c) or not p.booked: return false
			if p.age<18 or p.cargo!=Town.EMPTY or p.service.unit or p.service.alert or p.plot>=0: return false
			if p.path.is_empty() or Vector2i(p.path[-1])!=p.objective or p.remaining<1: return false
			if p.task==Town.FETCH:
				var valid:=p.objective==t.site.water
				for well in t.wards.wells:
					if well.distance_squared_to(p.objective)<=2: valid=true
				if not valid or p.remaining>FILL: return false
			elif p.remaining>THROW or p.objective.distance_squared_to(c)>13: return false
			count+=1
	if count!=orders.size(): return false
	# Preserve dispatch order when two throwers arrive on the same tick.
	for id in orders:
		if not id is int or id<0 or id>=sim.town.people.size(): return false
		var p:=sim.town.people[id]
		sim.routes.towns[p.village].buckets[id]=orders[id]
	return true
