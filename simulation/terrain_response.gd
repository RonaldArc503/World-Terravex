extends RefCounted

const Sim=preload("res://simulation/walkers.gd")
const Town=Sim.Settlement

static func apply(sim:Sim,changed:Dictionary,loading:=false):
	var nav:=sim.nav
	var reclaimed:Dictionary[Vector2i,bool]={}
	var opened:=false
	var bounds:=Rect2i()
	var bridges:Array[Town]=[]
	var seaways:Array[Town]=[]
	if not loading:
		for t in sim.routes.towns:
			var work:=t.crossing.seaway
			if work and work.touched(changed):
				if bridges.is_empty() and seaways.is_empty(): changed=changed.duplicate()
				seaways.append(t)
				for c in work.line: changed[c]=true
				continue
			if not t.crossing.touched(changed): continue
			if bridges.is_empty() and seaways.is_empty(): changed=changed.duplicate()
			bridges.append(t)
			for x in range(t.crossing.span.x,t.crossing.span.y+1): changed[Vector2i(x,t.crossing.row)]=true
		for c:Vector2i in changed:
			if not nav.area.has_point(c): continue
			bounds=Rect2i(c,Vector2i.ONE) if not bounds.has_area() else bounds.expand(c)
			if nav.bank[nav.index(c)]==0: reclaimed[c]=true
			if nav.costs[nav.index(c)]==0.: opened=true
	var patch:=nav.reshape(sim.map,changed,loading)
	if loading or patch.is_empty(): return
	for t in bridges:
		var bridge:=t.crossing
		if not bridge.cut_deck(t) and bridge._suitable(t,bridge.row,bridge.span): bridge._deck(t,false)
		else:
			t.damage.level(t,Vector2i(t.Damage.BRIDGE,0))
			sim.routes.campaign.active=true
	for t in seaways:
		var work:=t.crossing.seaway
		if work.suitable(t):
			work.deck(t)
			work.revision+=1
		else:
			t.damage.level(t,Vector2i(t.Damage.BRIDGE,0))
			work.ruin(t)
			sim.routes.campaign.active=true
	_resources(sim,changed,reclaimed)
	var refuge:Dictionary[Vector2i,Vector2i]={}
	_animals(sim,patch,refuge,bounds.grow(2))
	if not sim.town: return
	sim.routes.territory.reshape(patch)
	for t in sim.routes.towns: _damage(sim,t,patch)
	for t in sim.routes.towns: t.port.reshape(t,sim.routes)
	sim.routes.resurvey(opened)
	_people(sim,patch,refuge,bounds.grow(2))

static func _resources(sim:Sim,changed:Dictionary,reclaimed:Dictionary):
	var nav:=sim.nav
	var eco:=sim.eco
	for c:Vector2i in changed:
		if not nav.area.has_point(c): continue
		var k:=nav.index(c)
		var tree:Sim.Ecosystem.Plant=eco.trees.get(c)
		if nav.bank[k]==0 or nav.costs[k]==0.:
			if tree:
				eco._remove(tree)
				eco.deaths+=1
			if eco.stones.has(c):
				eco.available_stone-=eco.stone_yield(c)
				eco.stones.erase(c)
				eco.mark_resource(c)
				eco.stone_changes[eco.tile(c)]=true
				nav.block(c,false)
			if nav.bank[k]==0: sim.wild.fires.erase(c)
			continue
		if tree:
			eco.preserve(tree)
			tree.point.y=nav.heights[k]-.045
			eco.changes[c]=true
		if not reclaimed.has(c) or not sim.map.edits.cells.has(c) or c==Vector2i.ZERO: continue
		# Stable sparse groves with fruit, timber and stone. Don't seed
		# roads, narrow crossings, town lots or occupied destinations.
		var roll:=posmod(hash(c),100)
		if roll>=13 or not nav.site(c) or not eco.suitable_wild(c): continue
		if sim.map.distance_to_bank(c.x,c.y)<2.: continue
		if roll<3:
			eco.stones[c]=.72
			eco.available_stone+=eco.stone_yield(c)
			eco.mark_resource(c)
			eco.stone_changes[eco.tile(c)]=true
			nav.block(c,true)
		else:
			eco._add(c,roll%7,true)
			eco.born+=1

static func _damage(sim:Sim,t:Town,patch:Dictionary):
	var rehouse:=false
	for k:Vector2i in t.damage.targets(t,true,true):
		var depth:=t.damage.exposure(t,k,patch)
		if depth<=0.: continue
		var prior:Dictionary=t.damage.sites.get(k,{})
		if depth>.35:
			t.damage.level(t,k)
			t.damage.sites[k].scattered=true
		else:
			# One level of damage per depth, independent of paint rate.
			var loss:=ceili(depth*150.)+16
			var hp:int=prior.get("hp",100)
			if hp<=100-loss: continue
			t.damage.strike(t,k,hp-100+loss,false)
			t.damage.quench(t,k)
		sim.routes.campaign.active=true
		if k.x in [t.Damage.HOUSE,t.Damage.GATE]: rehouse=true
	if rehouse: t.Evac.rehouse(sim.routes,t)

static func _broken(n:Sim.Trails,a,bounds:Rect2i) -> bool:
	var left:int=a.path.size()-a.waypoint
	if left<=0 or not bounds.grow(left).has_point(a.cell): return false
	var c:Vector2i=a.cell
	for i in range(a.waypoint,a.path.size()):
		var v:=Vector2i(a.path[i])
		if bounds.has_point(v) and not n.edge_clear(c,v): return true
		c=v
	return false

# Inundation is instantaneous. Propagate the nearest surviving bank inwards
# once per stamp, even for a packed plaza with thousands of reservations.
static func _safe(n:Sim.Trails,c:Vector2i,patch:Dictionary,refuge:Dictionary) -> Vector2i:
	if n.walkable(c): return c
	if refuge.is_empty():
		var queue:Array[Vector2i]=[]
		for v:Vector2i in patch:
			if n.walkable(v) and not n.wading.has(v):
				queue.append(v)
				refuge[v]=v
			else:
				for d:Vector2i in n.DIRS:
					var u:=v+d
					if not patch.has(u) and n.walkable(u) and not n.wading.has(u):
						refuge[v]=u
						queue.append(v)
						break
		var i:=0
		while i<queue.size():
			var v:=queue[i]
			i+=1
			for d:Vector2i in n.DIRS:
				var u:=v+d
				if not patch.has(u) or refuge.has(u): continue
				queue.append(u)
				refuge[u]=refuge[v]
		refuge[Town.Site.NONE]=Town.Site.NONE
	return refuge.get(c,Town.Site.NONE)

static func _animals(sim:Sim,patch:Dictionary,refuge:Dictionary,bounds:Rect2i):
	var n:=sim.nav
	for i in sim.animals.size():
		var a:=sim.animals[i]
		if a.action==sim.ABSENT: continue
		var moved:=patch.has(a.cell)
		if not moved and (not a.target or a.target.alive) and not _broken(n,a,bounds): continue
		var dest:=_safe(n,a.cell,patch,refuge)
		if dest==Town.Site.NONE:
			sim.take_prey(i)
			sim.wild.risk.animals_lost+=1
			continue
		if a.travel>0.:
			n.reserve(a.cell,Vector2i(a.path[a.waypoint]),-1)
			a.travel=0.
		sim._release(a)
		sim._stop(a,sim.IDLE,1)
		a.prey=-1
		n.occupied[n.index(a.cell)]-=1
		n.occupied[n.index(dest)]+=1
		a.cell=dest
		if not n.walkable(a.home): a.home=dest
		sim.positions[i]=Vector3(dest.x,n.heights[n.index(dest)],dest.y)
		sim.previous[i]=sim.positions[i]
		sim.speeds[i]=0.

static func _people(sim:Sim,patch:Dictionary,refuge:Dictionary,bounds:Rect2i):
	var n:=sim.nav
	var net:=sim.routes
	var lost:=false
	var paths:Dictionary[Vector4i,PackedVector2Array]={}
	for t in net.towns:
		for p:Town.Person in t.living.duplicate():
			if not p.alive or p.task==Town.SAIL: continue
			if not bounds.has_point(p.cell) and not patch.has(p.objective) and (not p.walking() or not bounds.grow(p.path.size()-p.waypoint).has_point(p.cell)): continue
			var touched:=patch.has(p.cell)
			var evacuate:=touched and not n.walkable(p.cell)
			var invalid:=t._invalid(p)
			if not evacuate and not invalid and not _broken(n,p,bounds):
				if touched and p.travel==0.:
					p.current=t.point(p.cell)
					p.previous=p.current
				continue
			var dest:=_safe(n,p.cell,patch,refuge)
			if dest==Town.Site.NONE:
				sim.wild.risk._loss(sim,p,"inundación")
				lost=true
				continue
			if p.travel>0.:
				if p.walking(): n.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
				p.travel=0.
			if evacuate:
				n.occupied[n.index(p.cell)]-=1
				p.cell=dest
				n.occupied[n.index(dest)]+=1
			p.current=t.point(dest)
			p.previous=p.current
			if p.service.joined>=0: p.service.position=p.current
			if not invalid and p.walking():
				var goal:=Vector2i(p.path[-1])
				var key:=Vector4i(dest.x,dest.y,goal.x,goal.y)
				if not paths.has(key): paths[key]=n.expedition(dest,goal)
				if not paths[key].is_empty():
					p.path=paths[key]
					p.waypoint=1
					continue
			t._release(p)
			if not p.booked and not p.service.unit:
				p.remaining=1+(p.id*7)%26
			t.cancellations+=1
	if lost: net.realms.sync(net.towns)
	if lost: net.sovereignty.reconcile(net)
