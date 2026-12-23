extends RefCounted

const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
const Army=Town.Army
const STEP:=5
# Non-negative keys identify people. Negative keys encode wildlife as -1-index.
var burns:Dictionary[int,int]={}
var people_lost:=0
var animals_lost:=0
var buildings_lit:=0
var danger:Dictionary[Vector2i,int]={}
var escapes:Dictionary[Vector2i,PackedVector2Array]={}
var revision:=-1

func _mark(c:Vector2i):
	for y in range(c.y-1,c.y+2):
		for x in range(c.x-1,c.x+2):
			var v:=Vector2i(x,y)
			danger[v]=danger.get(v,0)+1

func footprint(t:Town,i:int) -> Rect2i:
	var h:=t.huts[i]
	return Rect2i(h.origin,Town.Plan.SIZES[h.kind])

# Sample the outside edges of each roof. A blocked foundation is not a
# navigable cell, so compare river banks at the door, not at the centre.
func _exposed(sim:Sim,t:Town,i:int,roofs:Dictionary) -> bool:
	var h:=t.huts[i]
	var bank:=sim.nav.bank[sim.nav.index(h.door)]
	var footprint:=footprint(t,i)
	var area:=footprint.grow(4)
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c:=Vector2i(x,y)
			if not roofs.has(c) and sim.tick-sim.wild.fires.get(c,sim.tick)<50: continue
			if not sim.nav.area.has_point(c) or sim.nav.bank[sim.nav.index(c)]!=bank: continue
			var edge:=c.clamp(footprint.position,footprint.end-Vector2i.ONE)
			var d:=c.distance_squared_to(edge)
			if d>17 or (sim.weather.damp>=40 and d>4): continue
			if d>4 and (sim.nav.paved.has(Vector2i(Vector2(c+edge)*.5)) or sim.map.moisture(x,y)>.72): continue
			return true
	return false

func _spread(sim:Sim,roofs:Dictionary):
	for t in sim.routes.towns:
		var displaced:=false
		for i in t.huts.size():
			var h:=t.huts[i]
			if h.stage!=4: continue
			var k:=Vector2i(Town.Damage.HOUSE,i)
			var d:Dictionary=t.damage.sites.get(k,{})
			if not d.is_empty() and (d.hp==0 or d.fire>0 or d.get("damp_until",0)>sim.tick or sim.tick-d.since<200): continue
			if not _exposed(sim,t,i,roofs): continue
			t.damage.strike(t,k,9,true)
			t._event("Incendio en "+h.title(i))
			buildings_lit+=1
			displaced=true
		if displaced: Town.Evac.rehouse(sim.routes,t)

func advance(sim:Sim):
	if sim.tick%STEP!=0: return
	var roofs:Dictionary[Vector2i,bool]={}
	var structures:Array[Vector2i]=[]
	for t in sim.routes.towns:
		for k:Vector2i in t.damage.sites:
			var d:Dictionary=t.damage.sites[k]
			if d.fire<=0: continue
			if k.x!=Town.Damage.HOUSE:
				structures.append(sim.wild.Brigade.center(t,k))
				continue
			var rect:=footprint(t,k.y)
			for y in range(rect.position.y,rect.end.y):
				for x in range(rect.position.x,rect.end.x):
					var v:=Vector2i(x,y)
					structures.append(v)
					if sim.tick-d.since>=50: roofs[v]=true
	if sim.wild.fires.is_empty() and structures.is_empty():
		burns.clear()
		danger.clear()
		escapes.clear()
		revision=-1
		return
	if sim.tick%10==0: _spread(sim,roofs)
	# Reuse the sparse heat map while the tree frontier is unchanged.
	if revision!=sim.wild.revision or not structures.is_empty():
		danger.clear()
		for c in sim.wild.fires: _mark(c)
		# A one-cell pocket between four burning sides has no cool centre.
		if sim.wild.fires.size()>=4:
			var trapped:Array[Vector2i]=[]
			for c in danger:
				var v:=c+Vector2i.DOWN
				if danger.has(v) or not danger.has(v+Vector2i.DOWN): continue
				if danger.has(v+Vector2i.RIGHT) and danger.has(v+Vector2i.LEFT): trapped.append(v)
			for v in trapped: danger[v]=1
		for c in structures: _mark(c)
		revision=sim.wild.revision if structures.is_empty() else -1
	escapes.clear()
	var last:=burns
	burns={}
	for i in sim.animals.size():
		var a:=sim.animals[i]
		if a.action==Sim.ABSENT: continue
		var n:int=danger.get(a.cell,0)
		if n==0: continue
		var heat:int=last.get(-1-i,0)+mini(3,n)
		if heat>=9:
			sim.take_prey(i)
			animals_lost+=1
			continue
		burns[-1-i]=heat
		if a.travel>0.: continue
		var path:=_exit(sim,a.cell)
		sim._release(a)
		a.prey=-1
		a.danger=-1
		if path.is_empty():
			sim._stop(a,Sim.IDLE,STEP+1)
			sim.speeds[i]=0.
		else:
			a.action=Sim.FLEE
			a.path=path.duplicate()
			a.waypoint=1
	var losses:Array[Town.Person]=[]
	for t in sim.routes.towns:
		for p in t.living:
			if p.task==Town.SAIL or p.service.health<=0: continue
			var cell:=p.cell
			var s:=p.service
			if s.joined>=0: cell=Vector2i(roundi(s.position.x),roundi(s.position.z))
			var n:int=danger.get(cell,0)
			if n==0: continue
			if p.sheltered and (p.hut<0 or t.damage.available(Town.Damage.HOUSE,p.hut)): continue
			s.hit=sim.tick
			s.health=maxi(0,s.health-mini(22,8+n*3))
			t.guard.changed(t.number)
			if s.health==0:
				losses.append(p)
				continue
			burns[p.id]=1
			_flee(sim,t,p)
	# Refresh available beds once per affected village, even in a large fire.
	var villages:={}
	for p in losses:
		_loss(sim,p)
		villages[p.village]=true
	for index in villages:
		var home:=sim.routes.towns[index]
		if home.completed>=2: home.family.house(home)

# Keep the search local. A route cannot cross burning trees, walls,
# closed gates or water. People sharing a cell also share this search.
func _exit(sim:Sim,c:Vector2i) -> PackedVector2Array:
	if escapes.has(c): return escapes[c]
	var queue:Array[Vector2i]=[c]
	var parent:={c:c}
	var route:=PackedVector2Array()
	var head:=0
	while head<queue.size():
		var v:=queue[head]
		head+=1
		if not danger.has(v):
			while v!=c:
				route.append(v)
				v=parent[v]
			route.append(c)
			route.reverse()
			break
		for step:Vector2i in Sim.Trails.DIRS:
			var dest:=v+step
			if parent.has(dest) or sim.wild.fires.has(dest) or sim.nav.barred.has(dest): continue
			if not sim.nav.walkable(dest) or dest.distance_squared_to(c)>144: continue
			parent[dest]=v
			queue.append(dest)
	escapes[c]=route
	return route

func _flee(sim:Sim,t:Town,p:Town.Person):
	if p.travel>0. or p.age<3 or p.service.joined>=0: return
	if p.booked and p.task not in [Town.TRAIN,Town.RAISE,Town.GRIND,Town.BAKE,Town.ENGINEER,Town.FETCH,Town.DOUSE]: return
	if p.service.alert in [Army.DOWN,Army.ENGAGE,Army.RESIST,Army.RALLY]: return
	var path:=_exit(sim,p.cell)
	t._release(p)
	p.service.refuge=Vector2i(-1,-1)
	if path.is_empty():
		p.remaining=STEP
		return
	t._plan(p,Town.ROAM,Vector2i(path[-1]),10,{p.cell:path.duplicate()})

func _loss(sim:Sim,p:Town.Person,cause:="incendio",defer_combat:=false):
	var net:=sim.routes
	var t:=net.towns[p.village]
	var s:=p.service
	var id:=p.id
	if cause=="incendio": t.eco.reaction(s.position if s.joined>=0 else p.current,1,id)
	if cause not in ["hambre","combate fronterizo"]: people_lost+=1
	if net.mode==net.WAR and (id in net.party or id in net.campaign.defenders or s.joined>=0):
		s.alert=Army.DOWN
		s.target=-1
		return
	if id in net.party: net.interrupt_journey()
	if id in t.port.crew and t.port.job!=t.port.TRANSPORT: t.port._release(t)
	# Recover inventory before freeing the farm, workshop and navigation slots.
	if p.cargo==Town.SEED: t.seeds+=p.load_count
	elif p.cargo not in [Town.EMPTY,Town.PAIL]: net._add(t,p.cargo,p.load_count)
	p.cargo=Town.EMPTY
	p.load_count=0
	p.due=0
	if id in net.strategy.deployed:
		var column:Dictionary=net.strategy.deployed[id]
		s.alert=Army.DOWN
		t.guard.fallen_now.append(id)
		if defer_combat: return
		net.strategy._casualties(net,t,net.strategy.fronts,column)
		if column.party.is_empty():
			if column.phase==net.strategy.RETURN: net.strategy.fronts.erase(column)
			else: net.strategy.withdraw(net,column,cause)
	else:
		for f in net.strategy.fronts:
			f.shots=f.shots.filter(func(shot): return id!=shot[0] and id!=shot[1])
		net.campaign.shots=net.campaign.shots.filter(func(shot): return id!=shot[0] and id!=shot[1])
		Army.interrupt(t,p)
		p.booked=false
		s.reset()
		t.retire(p)
		t.family.deaths+=1
		t.guard.log_event(t,"Muertes por "+cause)
	t.family.record(t,p.first_name+" murió por "+cause)

func active() -> bool:
	return people_lost>0 or animals_lost>0 or buildings_lit>0 or not burns.is_empty()

func capture() -> Dictionary:
	return {"people":people_lost,"animals":animals_lost,"buildings":buildings_lit,"burns":burns.duplicate()}

func restore(sim:Sim,data) -> bool:
	if data==null: return true
	if not data is Dictionary or not data.get("burns") is Dictionary: return false
	for field in ["people","animals","buildings"]:
		if not data.get(field) is int or data[field]<0: return false
	if data.animals>sim.kills or data.people>(sim.town.people.size() if sim.town else 0): return false
	for id in data.burns:
		if not id is int or not data.burns[id] is int or data.burns[id] not in range(1,9): return false
		if id>=0:
			if not sim.town or id>=sim.town.people.size(): return false
		elif id< -sim.animals.size() or sim.animals[-1-id].action==Sim.ABSENT: return false
		burns[id]=data.burns[id]
	people_lost=data.people
	animals_lost=data.animals
	buildings_lit=data.buildings
	return true
