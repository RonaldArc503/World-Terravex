extends RefCounted

# The harbour keeps the ship and its clock. The campaign owns the soldiers,
# including while ashore. While fighting, the transport waits offshore.
const Rules=preload("res://simulation/civic_rules.gd")
enum {LAND, OUTBOUND, ASHORE, BOARDING, HOMEWARD}

static func route(a,b) -> bool:
	var h=a.port
	if h.built!=h.LABOR or h.surveys==0 or not h.ready(): return false
	if not h.connects(a,b): return false
	var nav=a.nav
	var source:Vector2i=h.pier(a)
	var dest:Vector2i=b.port.pier(b)
	return nav.walkable(source) and nav.walkable(dest) and nav.regions[nav.index(source)]==nav.regions[nav.index(a.site.store)] and nav.regions[nav.index(dest)]==nav.regions[nav.index(b.site.store)]

static func embark(a,f:Dictionary):
	var h=a.port
	f.sea=OUTBOUND
	h.reserve(a,h.TRANSPORT,f.party)
	var pier:Vector2i=h.pier(a)
	var paths:Dictionary[Vector2i,PackedVector2Array]={}
	for id in f.party:
		var p=a.people[id]
		a.guard.interrupt(a,p)
		p.booked=true
		a._plan(p,a.MEET,pier,0,paths)

static func _put(t,p,cell:Vector2i):
	t.nav.occupied[t.nav.index(p.cell)]-=1
	p.cell=cell
	t.nav.occupied[t.nav.index(cell)]+=1
	p.current=t.point(cell)
	p.previous=p.current

static func land(a,b,f:Dictionary):
	var h=a.port
	f.sea=ASHORE
	h.crew.clear()
	h.last="Desembarco del ejército"
	var paths:Dictionary[Vector2i,PackedVector2Array]={}
	for id in f.party:
		var p=a.people[id]
		_put(a,p,b.port.pier(b))
		a._plan(p,a.MARCH,b.site.store,0,paths)

static func retreat(a,b,f:Dictionary,departing:Array):
	var h=a.port
	if f.sea==OUTBOUND:
		# Turning midway preserves the ship's exact position and clock.
		var progress:int=h.elapsed
		h.crew=PackedInt32Array(departing)
		h.sail(a,h.target)
		h.turn()
		h.elapsed=h.duration-progress
		f.sea=HOMEWARD
		for id in departing:
			var p=a.people[id]
			p.current=h.sample(a,h.fraction())
			p.previous=p.current
	else:
		f.sea=BOARDING
		var paths:Dictionary[Vector2i,PackedVector2Array]={}
		for id in departing:
			var p=a.people[id]
			a._plan(p,a.WITHDRAW,b.port.pier(b),0,paths)

static func release(t,p,f:Dictionary,fallen:bool):
	# Death, coronation and dismissal release just this seat. The rest of
	# the party keeps its ship, route and reservations.
	var h=t.port
	h.crew.erase(p.id)
	if not fallen:
		t.guard.interrupt(t,p)
		p.service.joined=-1
		_put(t,p,h.pier(t) if t.nav.walkable(h.pier(t)) else t.site.store)
	if f.party.size()==1 and h.job==h.TRANSPORT: h._release(t)

static func cancel(net,t):
	var s=net.strategy
	for f in s.fronts.duplicate():
		if not f.has("sea") or f.origin!=t.number: continue
		if f.phase!=s.RETURN: s.withdraw(net,f,"Ruta naval interrumpida")
		if f in s.fronts: finish(net,t,f)

static func finish(net,a,f:Dictionary):
	var h=a.port
	if h.job==h.TRANSPORT: h._release(a)
	for id in f.party:
		var p=a.people[id]
		if p.alive:
			a.guard.interrupt(a,p)
			p.booked=false
			_put(a,p,h.pier(a) if a.nav.walkable(h.pier(a)) else a.site.store)
		net.strategy.deployed.erase(id)
	net.strategy.fronts.erase(f)
	net.protect_roads(false)

static func advance(net,a,b,f:Dictionary) -> bool:
	var h=a.port
	var s=net.strategy
	if h.job!=h.TRANSPORT:
		if f.phase!=s.RETURN: s.withdraw(net,f,"Puerto fuera de servicio")
		if f in s.fronts: finish(net,a,f)
		return true
	if f.phase==s.ASSEMBLE:
		if h.gathered(a):
			h.sail(a,b.port.berth(b))
			s._stage(f,s.MARCH,a.tick)
			s._defend_landing(net,f,b)
			s._event(net,s.wars[f.war],"Zarpa la "+h.boat_name(a.number)+" hacia "+net.realms.place_name(b.number))
		elif a.tick-f.since>=s.YEAR*6: s.withdraw(net,f,"Embarque interrumpido")
		return true
	if f.sea==OUTBOUND:
		if h._at_sea(a): land(a,b,f)
		return true
	if f.sea==BOARDING:
		for id in f.party:
			if a.people[id].cell!=b.port.pier(b):
				if a.tick-f.since>=s.YEAR*6: finish(net,a,f)
				return true
		h.crew=PackedInt32Array(f.party)
		h.sail(a,h.target)
		h.turn()
		f.sea=HOMEWARD
		for id in f.party:
			var p=a.people[id]
			p.current=h.sample(a,1.)
			p.previous=p.current
		return true
	if f.sea==HOMEWARD:
		if h._at_sea(a): finish(net,a,f)
		return true
	return false

static func valid(net,t) -> bool:
	var h=t.port
	var found:={}
	for f in net.strategy.fronts:
		if not f.has("sea") or f.origin!=t.number: continue
		if not found.is_empty(): return false
		found=f
	if h.job!=h.TRANSPORT: return found.is_empty()
	if found.is_empty() or found.party.size()>Rules.NAVAL_CAPACITY: return false
	var b=net.towns[found.dest]
	var state:int=found.sea
	if found.phase==net.strategy.RETURN:
		if state not in [BOARDING,HOMEWARD]: return false
	elif state not in [OUTBOUND,ASHORE]: return false
	if state in [ASHORE,BOARDING]:
		return h.phase==h.OUT and h.elapsed==h.duration and h.crew.is_empty() and h.target.is_equal_approx(b.port.berth(b))
	if h.crew!=PackedInt32Array(found.party): return false
	if found.phase==net.strategy.ASSEMBLE:
		return h.phase==h.WAIT and state==OUTBOUND
	if h.phase!=(h.BACK if state==HOMEWARD else h.OUT): return false
	if state==OUTBOUND and found.phase!=net.strategy.MARCH: return false
	if not h.target.is_equal_approx(b.port.berth(b)): return false
	for id in h.crew:
		var cell:Vector2i=t.people[id].cell
		if cell!=h.pier(t) and (h.phase!=h.BACK or cell!=b.port.pier(b)): return false
	return true

