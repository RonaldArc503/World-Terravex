extends RefCounted

# A project has exactly one owner in the save, even when crews meet in the
# middle. Only paid sections are walkable. The last joint opens the route.
const Trails=preload("res://world/trails.gd")
const MAX_STEPS:=112
const SURVEY:=36
const PERIOD:=18
const SECTIONS:=2
var line:Array[Vector2i]=[]
var peer:=-1
var laid:=Vector2i.ZERO
var workers:=Vector2i(-1,-1)
var broken:=false
var revision:=0
var bounds:=Rect2i()

func complete() -> bool:
	return not broken and laid.x+laid.y==line.size()-1

func _price(count:int) -> Vector2i:
	return Vector2i((count+3)/4,(count+23)/24)

func materials() -> Vector2i:
	return _price(laid.x)+_price(laid.y)

func _end(side:int) -> int:
	return 0 if side==0 else line.size()-1

func _open(index:int) -> bool:
	# Keep a final cell closed until the two scaffoldings are fastened.
	if complete(): return true
	return index<laid.x or index>line.size()-1-laid.y

func height(t,index:int) -> float:
	var n:Trails=t.nav
	var a:=n.heights[n.index(line[0])]
	var b:=n.heights[n.index(line[-1])]
	var length:=line.size()-1
	var ramp:=minf(5.,length*.5)
	var top:=maxf(maxf(a,b)+.5,t.eco.map.water_at(line[index].x,line[index].y)+1.52)
	return lerpf(lerpf(a,top,smoothstep(0.,ramp,index)),b,smoothstep(length-ramp,length,index))

func point(t,index:int) -> Vector3:
	var c:=line[index]
	return Vector3(c.x,height(t,index),c.y)

func center(t) -> Vector3:
	return point(t,line.size()/2)

func _cooperate(net,a:int,b:int) -> bool:
	if mini(a,b)<0 or maxi(a,b)>=net.realms.seats.size(): return false
	return net.realms.seats[a].capital==net.realms.seats[b].capital or net.strategy.allied(net,a,b)

func _eligible(t) -> bool:
	return t.settled() and t.completed>=2 and t.living.size()>=6 and t.depot>=0

func _candidates(t) -> Array[Vector2i]:
	var result:Array[Vector2i]=[]
	var n:Trails=t.nav
	var m:Trails.Basin=t.eco.map
	var store:Vector2i=t.site.store
	var region:=n.regions[n.index(store)]
	if region<=0: return result
	var area:=Rect2i(store,Vector2i.ONE).grow(SURVEY).intersection(n.area.grow(-2))
	for z in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c:=Vector2i(x,z)
			var i:=n.index(c)
			if n.bank[i]==0 or n.regions[i]!=region or n.boardwalk.has(c): continue
			if not n.walkable(c): continue
			for d:Vector2i in n.DIRS:
				if n.bank[n.index(c+d)]==0 and m.edits.depth_at(m,c+d)>.35 and n.layout.fits(c,Vector2i.ONE,n.layout.SHORE):
					result.append(c)
					break
	return result

# Monotone, four-connected centreline. Diagonal ties are resolved on
# alternate axes so both A* and the deck have a dry step at every corner.
func _trace(a:Vector2i,b:Vector2i,flip:bool) -> Array[Vector2i]:
	var path:Array[Vector2i]=[a]
	var size:=(b-a).abs()
	var delta:=(b-a).sign()
	var c:=a
	while c!=b:
		var dist:=(c-a).abs()
		var diff:=(1+2*dist.x)*size.y-(1+2*dist.y)*size.x
		if diff<0 or (flip and diff==0): c.x+=delta.x
		else: c.y+=delta.y
		path.append(c)
	return path

func suitable(t,planning:=false) -> bool:
	var m:Trails.Basin=t.eco.map
	var n:Trails=t.nav
	var sea:=m.edits.level_at(m,line[1])
	if sea==m.edits.DRY: return false
	var edited:=m.edits.ocean
	for i in line.size():
		var c:=line[i]
		if planning:
			if n.boardwalk.has(c) or m.craters.depth.has(c) or t.eco.ash.has(c): return false
			for d:Vector2i in n.DIRS:
				if n.boardwalk.has(c+d): return false
		if i==0 or i==line.size()-1:
			if not n.walkable(c) or n.bank[n.index(c)]==0 or absf(n.heights[n.index(c)]-sea)>1.8: return false
			continue
		if m.edits.depth_at(m,c)<=.35 or absf(m.edits.level_at(m,c)-sea)>.6: return false
		edited=edited or m.edits.cells.has(c)
		if n.bank[n.index(c)]!=0 or n.obstacles.has(c): return false
	return not planning or edited

func _check(t,net,a:Vector2i,b:Vector2i) -> bool:
	for flip in [false,true]:
		line=_trace(a,b,flip)
		if not suitable(t,true): continue
		var blocked:=false
		for other in net.towns:
			if other.culture.dock==other.Site.NONE: continue
			for c in line:
				if c.distance_squared_to(other.culture.dock)<=16.:
					blocked=true
					break
			if blocked: break
		if not blocked: return true
	line.clear()
	return false

func survey(t,net) -> bool:
	if not _eligible(t) or t.stock.x<3 or t.stock.y<1: return false
	var n:Trails=t.nav
	var region:=n.regions[n.index(t.site.store)]
	if region==0: return false
	var occupied:={region:true}
	var allies:=[]
	var colony:=false
	for other in net.towns:
		if not other.settled() or other.living.is_empty() or other==t: continue
		var land:=n.regions[n.index(other.site.store)]
		occupied[land]=true
		if land==region or not _cooperate(net,t.number,other.number): continue
		if other.port.parent>=0: colony=true
		var work=other.crossing.seaway
		if work and work.peer==t.number: return false
		if _eligible(other) and other.stock.x>=1 and other.stock.y>=1:
			allies.append(other)
	if allies.is_empty() and not t.eco.map.edits.ocean: return false
	var origins:=_candidates(t)
	if origins.is_empty(): return false
	var score:=INF
	var chosen:Array[Vector2i]=[]
	for ally in allies:
		var ends:=_candidates(ally)
		for a in origins:
			for b in ends:
				var d:=(b-a).abs()
				var steps:=d.x+d.y
				if steps<4 or steps>MAX_STEPS or steps>score: continue
				var value:=steps+mini(d.x,d.y)*.48+.18*(a.distance_to(t.site.store)+b.distance_to(ally.site.store))
				if value>=score or not _check(t,net,a,b): continue
				chosen=line.duplicate()
				peer=ally.number
				score=value
	if chosen.is_empty() and t.eco.map.edits.ocean:
		# A lone crew may extend to a nearby uninhabited shore. Leave more
		# distant islands to the boats until a first colony exists.
		var limit:=44 if colony or t.port.parent>=0 or t.port.colonies>0 else 14
		for a in origins:
			for dir:Vector2i in n.DIRS:
				for step in range(1,limit+1):
					var b:=a+dir*step
					if not n.area.grow(-2).has_point(b): break
					var i:=n.index(b)
					if n.bank[i]==0: continue
					var target:=n.regions[i]
					if step<4 or target<=0 or occupied.has(target) or n.sizes[target]<64: break
					var value:=step+.18*a.distance_to(t.site.store)
					if value<score and n.layout.fits(b,Vector2i.ONE,n.layout.SHORE) and _check(t,net,a,b):
						score=value
						chosen=line.duplicate()
					break
	if chosen.is_empty(): return false
	line=chosen
	_reserve(n)
	protect(n.layout)
	var story:String=net.realms.place_name(t.number)
	if peer>=0: story+=" y "+net.realms.place_name(peer)+" iniciaron un puente"
	else: story+=" inició un puente a otra isla"
	net.realms.record(t.family.clock,story+" de %d tramos"%(line.size()-1))
	return true

func _reserve(n:Trails):
	bounds=Rect2i(line[0],Vector2i.ONE).expand(line[-1]).grow(1)
	for c in line:
		n.boardwalk[c]=true
		n.clearings[c]=true
		n.streets[c]=true

func protect(layout):
	layout.add(line[0],Vector2i.ONE,layout.SHORE)
	layout.add(line[-1],Vector2i.ONE,layout.SHORE)

func deck(t,restoring:=false):
	if broken: return
	var n:Trails=t.nav
	for i in range(1,line.size()-1):
		if not _open(i) or t.crossing.gaps.has(i): continue
		var c:=line[i]
		var j:=n.index(c)
		if n.costs[j]>0. and not restoring: continue
		n.heights[j]=height(t,i)
		n.costs[j]=1.
		n.grade_at[j]=.12
		if not restoring and n.regions[j]==0: n._join(c)
		n.forget(c)
		if n.whole: n.whole.set_point_solid(c,false)
		for grid in n.windows.values():
			if grid.region.has_point(c): grid.set_point_solid(c,false)

func touched(changed:Dictionary) -> bool:
	if broken: return false
	for c in line:
		if changed.has(c): return true
		for d:Vector2i in Trails.DIRS:
			if changed.has(c+d): return true
	return false

func _dismiss(t):
	for id in [workers.x,workers.y]:
		if id>=0: t.people[id].bridge_work=false
	workers=Vector2i(-1,-1)

func ruin(t):
	if broken: return
	t.crossing.forget_gaps(t)
	t.damage.spent+=materials()
	laid=Vector2i.ZERO
	broken=true
	_dismiss(t)
	revision+=1

func _choose_worker(t,goal:Vector2i):
	var n:Trails=t.nav
	var best:=INF
	var worker
	for p in t.living:
		if p.age<18 or p.service.unit or p.service.alert or p.booked or p.bridge_work: continue
		if p.task not in [t.IDLE,t.ROAM] or p.cargo!=t.EMPTY or p.travel>0.: continue
		if p.energy<.21: continue
		var distance:float=p.cell.distance_squared_to(goal)+220.*(p.thirst+p.appetite-p.energy)
		if distance>=best or n.regions[n.index(p.cell)]!=n.regions[n.index(goal)]: continue
		best=distance
		worker=p
	if not worker: return null
	t._release(worker)
	if not t._plan(worker,t.ROAM,goal,PERIOD*3): return null
	worker.bridge_work=true
	return worker

func _worker(t,side:int,goal:Vector2i):
	if workers[side]>=0:
		var p=t.people[workers[side]]
		if p.alive and p.village==t.number and p.task==t.ROAM and p.objective==goal and not p.booked and p.bridge_work:
			return p
		workers[side]=-1
	var worker=_choose_worker(t,goal)
	if worker: workers[side]=worker.id
	return worker

func _build(t,owner,side:int):
	var remaining:=line.size()-1-laid.x-laid.y
	var k:=mini(SECTIONS,remaining)
	if peer>=0:
		# The crews keep separate schedules and each pays for its own half.
		# A delayed delivery on one coast must not send the other crew home.
		k=mini(k,(line.size()-side)/2-laid[side])
	if k<=0: return
	var bill:=_price(laid[side]+k)-_price(laid[side])
	if bill!=Vector2i.ZERO:
		var free:Vector2i=t.trades._free(t)
		if free.x<bill.x or free.y<bill.y: return
	var sign_step:=1 if side==0 else -1
	var i:=_end(side)+sign_step*maxi(0,laid[side]-1)
	var p=_worker(t,side,line[i])
	if not p or p.walking(): return
	p.direction=Vector2(line[i+sign_step]-line[i])
	t.stock-=bill
	laid[side]+=k
	revision+=1
	deck(owner)
	p.work+=PERIOD
	t.eco.sounds.emit(t.eco.sounds.WOOD,line[i],p.id)
	t._release(p)
	workers[side]=-1
	if not complete() and (peer<0 or laid[side]<(line.size()-side)/2):
		var goal:=line[_end(side)+sign_step*(laid[side]-1)]
		if p.energy>.16 and t._plan(p,t.ROAM,goal,PERIOD*3):
			p.bridge_work=true
			workers[side]=p.id

func advance(t,net):
	if t.tick%PERIOD!=0 or complete(): return
	if broken:
		if t.damage.sites.has(Vector2i(t.Damage.BRIDGE,0)) or not suitable(t): return
		broken=false
		revision+=1
	if t.living.is_empty() or not t.damage.available(t.Damage.BRIDGE) or (
		peer>=0 and (not _cooperate(net,t.number,peer) or net.towns[peer].living.is_empty())):
		_dismiss(t)
		return
	_build(t,t,0)
	if peer>=0: _build(net.towns[peer],t,1)
	if not complete(): return
	net.resurvey(true)
	t.eco.sounds.emit(t.eco.sounds.FINISH,line[laid.x])
	var story:String=net.realms.place_name(t.number)
	if peer>=0: story+=" y "+net.realms.place_name(peer)+" unieron sus orillas"
	else: story+=" cruzó a la isla vecina"
	net.realms.record(t.family.clock,story+" · Puente terminado")
	t._event("Puente terminado")

func capture() -> Dictionary:
	return {"line":line.duplicate(),"peer":peer,"laid":laid,"workers":workers,"broken":broken}

func restore(t,net,data) -> bool:
	if not data is Dictionary or not data.get("peer") is int or not data.get("line") is Array: return false
	if not data.get("laid") is Vector2i or not data.get("workers") is Vector2i or not data.get("broken") is bool: return false
	if data.peer< -1 or data.peer>=net.towns.size() or data.peer==t.number: return false
	peer=data.peer
	if data.line.size()<5 or data.line.size()>MAX_STEPS+1: return false
	for c in data.line:
		if not c is Vector2i or not t.nav.area.grow(-1).has_point(c) or t.nav.boardwalk.has(c): return false
		line.append(c)
	if line!=_trace(line[0],line[-1],false) and line!=_trace(line[0],line[-1],true): return false
	laid=data.laid
	workers=data.workers
	broken=data.broken
	if mini(laid.x,laid.y)<0 or maxi(laid.x,laid.y)>=line.size() or laid.x+laid.y>=line.size(): return false
	if broken and laid!=Vector2i.ZERO: return false
	if peer<0 and (laid.y!=0 or workers.y!=-1): return false
	if peer>=0 and (laid.x>line.size()/2 or laid.y>(line.size()-1)/2): return false
	if not broken and not suitable(t): return false
	for side in 2:
		var id:=workers[side]
		if id< -1 or id>=t.people.size(): return false
		if id>=0:
			var p=t.people[id]
			if p.task==t.ROAM and p.objective in line and p.alive: p.bridge_work=true
	_reserve(t.nav)
	deck(t,true)
	return true
