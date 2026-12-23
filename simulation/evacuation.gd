extends RefCounted
const Town=preload("res://simulation/settlement.gd")

const Army=preload("res://simulation/garrison.gd")
const NONE:=Vector2i(-1,-1)

enum {BRAVE, NORMAL, TIMID}
const NATURE:=["Valiente","Normal","Temeroso"]

# Stable across moves and saves without drawing from the economic RNG.
static func temper(t,p) -> int:
	var roll:=hash(Vector2i(p.id,t.eco.map.world_seed))%100
	return BRAVE if roll<25 else (NORMAL if roll<75 else TIMID)

# Share one local threat map between families, doors and escape routes.
class Danger:
	var civil_defence:=false
	var bins:Dictionary[Vector2i,Array]={}
	var cache:Dictionary[Vector2i,Vector2i]={}
	var front:=NONE
	var depth:=INF
	var invaded:=false
	func add(c:Vector2i,store:Vector2i):
		var key:=c/12
		if not bins.has(key): bins[key]=[]
		bins[key].append(c)
		var d:=c.distance_squared_to(store)
		if d<depth:
			depth=d
			front=c
	func closest(at:Vector2i) -> Vector2i:
		if cache.has(at): return cache[at]
		var key:=at/12
		var best:=front
		var cost:=mini(145,at.distance_squared_to(front))
		for y in range(key.y-1,key.y+2):
			for x in range(key.x-1,key.x+2):
				var sector:=Vector2i(x,y)
				if not bins.has(sector): continue
				for c:Vector2i in bins[sector]:
					var d:=at.distance_squared_to(c)
					if d<cost:
						cost=d
						best=c
		cache[at]=best
		return best
	func clearance(at:Vector2i) -> int:
		return at.distance_squared_to(closest(at))

# A slot is reserved from departure. A damaged curtain no longer protects
# the common house. No food, temporary tools or beds are created here.
static func capacity(t,h) -> int:
	if h.stage!=4 or (not t.damage.sites.is_empty() and not t.damage.available(t.Damage.HOUSE,t.huts.find(h))): return 0
	if h.kind==t.LODGE:
		var places:=5
		for i in t.works.gates.size():
			if t.damage.leveled(t.Damage.GATE,i): continue
			var gate:Dictionary=t.works.gates[i]
			if gate.level>0 and not gate.damaged and t.works.alarm<0: places+=2*gate.level
		return places
	return 3 if h.kind==t.HOUSE else int(h.kind==t.SHELTER)*2

static func _friendly(net,i:int,j:int) -> bool:
	if i==j: return true
	var a:int=net.realms.seats[i].capital
	var b:int=net.realms.seats[j].capital
	return a==b or net.realms.ties[net.realms.pair(a,b)].score>=net.realms.ALLY

static func _find(net,t,p,danger:Vector2i,used:Dictionary,risk:Danger=null) -> Vector2i:
	var best:=NONE
	var cost:=INF
	var family:=NONE
	for id in [p.mother,p.father,p.partner]+p.children:
		if id>=0 and t.people[id].service.refuge!=NONE:
			family=t.people[id].service.refuge
			break
	for i in net.realms.seats.size():
		if not _friendly(net,t.number,i): continue
		if i!=t.number and net.road(t.number,i)<0: continue
		var host=net.towns[i]
		for j in host.huts.size():
			var h=host.huts[j]
			var slot:=Vector2i(i,j)
			if capacity(host,h)<=used.get(slot,0): continue
			var safe:float=sqrt(risk.clearance(h.door)) if risk else h.door.distance_to(danger)
			if safe<(6. if h.kind==t.LODGE else 9.): continue
			var diff:=Vector2(h.door-p.cell)
			if diff.dot(Vector2(danger-p.cell))>0. and p.cell.distance_to(danger)<6.: continue
			var score:=diff.length()-minf(16.,safe)*.35+(14. if i!=t.number else 0.)
			if slot==family: score-=30.
			if i==t.number and j==p.home: score-=5.
			if h.kind==t.LODGE: score-=4.
			if score>=cost: continue
			best=slot
			cost=score
	return best

static func _tool(t,p) -> int:
	var book=t.trades
	for k in [p.trade,book.WOOD,book.BUILD,book.STONE,book.FARM,book.HAUL]:
		if k<0 or not book.knows(p,k): continue
		if k==book.FARM: return 1 if p.id%2 else 5
		if k==book.HAUL: return 6
		if k<=book.STONE: return k+1
	return 7 if p.cargo==t.WOOD or p.id%2 else 8

static func _route(t:Town,p:Town.Person,dest:Vector2i,risk:Danger) -> bool:
	if t.nav.barred.has(dest): return false
	var path:=t.nav.expedition(p.cell,dest)
	if path.is_empty(): return false
	# Don't send a family through a closed gate or across the fighting.
	var margin:=mini(9,risk.clearance(p.cell)) if risk else 0
	for k in range(1,path.size()):
		var c:=Vector2i(path[k])
		if t.nav.barred.has(c): return false
		if risk and k%2==1 and risk.clearance(c)<margin: return false
	return t._plan(p,t.ROAM,dest,1,{p.cell:path})

static func _escape(net,t:Town,p:Town.Person,danger:Vector2i,used:Dictionary,risk:Danger=null):
	var s:=p.service
	var hit:=s.hit
	Army.interrupt(t,p)
	s.reset()
	s.hit=hit
	s.alert=Army.FLEE
	var slot:=_find(net,t,p,danger,used,risk)
	if slot!=NONE:
		var h=net.towns[slot.x].huts[slot.y]
		if _route(t,p,h.door,risk):
			s.refuge=slot
			used[slot]=used.get(slot,0)+1
			if slot.x!=t.number:
				s.alert=Army.EXILE
				t.guard.evacuated+=1
			return
	var away:=Vector2(p.cell-danger).normalized()
	if away==Vector2.ZERO: away=Vector2.from_angle(p.id*2.4)
	var options:=[]
	var map=t.eco.map
	var timid:=temper(t,p)==TIMID
	for radius:int in ([23,16,10,6] if timid else [16,12,8,5]):
		for angle:float in [0.,.6,-.6,1.15,-1.15,1.6,-1.6]:
			var heading:=away.rotated(angle+(p.id%9-4)*.08)
			var dest:=p.cell+Vector2i((heading*radius).round())
			if not t.nav.walkable(dest) or t.nav.barred.has(dest): continue
			var safe:=risk.clearance(dest) if risk else dest.distance_squared_to(danger)
			if safe<64: continue
			var trees:float=map.forest[map.index(dest.x,dest.y)]
			var score:=minf(26.,sqrt(safe))+trees*18.-absf(angle)*2.-radius*.2
			options.append([score,dest])
	options.sort_custom(func(a,b): return a[0]>b[0])
	for option in options:
		if _route(t,p,option[1],risk): return
	# Surrender only when actually cornered, after exhausting escape routes.
	if timid and p.age>=18 and net.campaign is Dictionary and net.campaign.battle_at>=0 and p.cell.distance_squared_to(danger)<=16:
		s.alert=Army.SURRENDER
	else: s.alert=Army.HIDDEN

static func _exposed(t,p) -> bool:
	if p.service.unit or p.id in t.port.crew or p.task in [t.SAIL,t.SHIPWRIGHT]: return false
	if p.service.alert in [Army.RESIST,Army.DOWN,Army.RALLY,Army.SURRENDER]: return false
	return not p.booked or p.task in [t.ENGINEER,t.GRIND,t.BAKE,t.RAISE,t.FETCH,t.DOUSE]

# Decide once per theatre. A mixed coalition can include several species.
static func civil_defence(net,t:Town) -> bool:
	if net.realms.civil_combat: return true
	var residents:String=net.realms.species(t.number)
	if net.realms.species(net.origin)!=residents: return true
	if net.campaign is Dictionary and net.coalition:
		for f in net.network.strategy.fronts:
			if f.dest==t.number and f.battle_at>=0 and net.realms.species(f.origin)!=residents: return true
	return false

static func _alarm(net,t:Town,p:Town.Person,risk:Danger,used:Dictionary):
	var s:=p.service
	s.until=0
	if p.sheltered and s.refuge!=NONE: return # rehouse handles fires and breaches
	var c:=risk.closest(p.cell)
	var d:=p.cell.distance_squared_to(c)
	var nature:=temper(t,p)
	var fit:=risk.civil_defence and p.age>=Town.Family.ADULT and p.age<65 and p.energy>.2 and not p.due and s.health>55 and s.morale>=34
	var brave:=fit and nature==BRAVE
	var pressed:=fit and nature==NORMAL and (d<=16 or (t.tick-s.hit<20 and d<=64))
	var battle:bool=net.campaign.battle_at>=0
	if battle and ((brave and d<=144) or pressed):
		if s.refuge!=NONE: used[s.refuge]-=1
		Army.interrupt(t,p)
		s.refuge=NONE
		s.alert=Army.RESIST
		s.tool=_tool(t,p) if brave and d<=4 else 8
		s.position=p.current
		s.previous=s.position
		t.guard.resistance+=1
		return
	if brave and not battle and p.cell.distance_squared_to(t.site.store)<=256:
		if s.alert!=Army.WATCH:
			if s.refuge!=NONE: used[s.refuge]-=1
			Army.interrupt(t,p)
			s.reset()
			s.alert=Army.WATCH
		return
	if s.alert==Army.HIDDEN and (d>100 or (t.tick/3+p.id)%6!=0): return
	if s.alert in [Army.FLEE,Army.EXILE] and p.walking():
		var next:=Vector2i(p.path[p.waypoint])
		if not t.nav.barred.has(next) and risk.clearance(p.objective)>25 and (d>36 or risk.clearance(next)>=d): return
	if s.refuge!=NONE: used[s.refuge]-=1
	_escape(net,t,p,c,used,risk)

# Different sieges may reserve beds in the same allied town. Resolve lost
# capacity on the same tick as the gate closure or fire, before a save.
static func reservations(net) -> Dictionary:
	var used:={}
	for host in net.towns:
		for p:Town.Person in host.living:
			var slot:Vector2i=p.service.refuge
			if slot!=NONE: used[slot]=used.get(slot,0)+1
	return used

static func rehouse(net,host):
	var used:=reservations(net)
	if used.is_empty(): return
	for t in net.towns:
		for p:Town.Person in t.living:
			var s:=p.service
			var slot:Vector2i=s.refuge
			if slot.x!=host.number: continue
			var h=host.huts[slot.y]
			if used[slot]<=capacity(host,h): continue
			used[slot]-=1
			s.refuge=NONE
			if s.alert==Army.DOWN: continue
			var until:int=s.until
			_escape(net,t,p,h.door,used)
			s.until=until

static func update(net):
	var war=net.campaign
	if net.mode!=net.WAR or net.leg!=net.OUT: return
	var t:Town=net.towns[net.dest]
	if t.tick%3!=0 and war.battle_at!=t.tick: return
	var risk:=Danger.new()
	risk.civil_defence=civil_defence(net,t)
	var occupied:Dictionary[Vector2i,bool]={}
	for id in net.party:
		var enemy:=t.people[id]
		var s:=enemy.service
		if not enemy.alive or s.alert==Army.RALLY or s.alert==Army.DOWN: continue
		var cell:=enemy.cell if s.joined<0 else Vector2i(roundi(s.position.x),roundi(s.position.z))
		if occupied.has(cell): continue
		occupied[cell]=true
		risk.add(cell,t.site.store)
		if not risk.invaded and net.territory.at(cell)==t.number: risk.invaded=true
	if occupied.is_empty(): return
	risk.invaded=risk.invaded or risk.depth<=400 or war.battle_at>=0
	if risk.invaded: t.port.evacuate(t)
	var subjects:Array[Town.Person]=[]
	for p in t.living:
		if p.service.alert==Army.SURRENDER and risk.invaded: p.service.until=0
		if not _exposed(t,p): continue
		if not risk.invaded and risk.clearance(p.cell)>144: continue
		if p.service.refuge!=NONE and p.sheltered:
			p.service.until=0
			continue
		subjects.append(p)
	if subjects.is_empty(): return
	var used:=reservations(net)
	for minors in [true,false]:
		for p in subjects:
			if (p.age<18)==minors: _alarm(net,t,p,risk,used)

static func advance(t:Town,p:Town.Person):
	var s:=p.service
	if s.alert in [Army.DOWN,Army.RESIST,Army.RALLY]: return
	if s.until>0 and t.tick>=s.until:
		var home:Vector2i=t.huts[p.home].door if p.home>=0 else t.site.store
		Army.interrupt(t,p)
		s.reset()
		if p.cell!=home and t._plan(p,t.ROAM,home,1): s.alert=Army.RETURN
		return
	if p.walking():
		t._move(p)
		if p.task==t.IDLE: s.refuge=NONE
		return
	if s.alert==Army.RETURN:
		t._release(p)
		s.reset()
	elif s.refuge!=NONE and p.cell==p.objective and not p.sheltered:
		p.sheltered=true
		t.guard.sheltered+=1
		if s.alert!=Army.EXILE: s.alert=Army.COVER
		s.health=mini(100,s.health+8)
	elif s.alert==Army.FLEE and s.refuge==NONE and p.cell==p.objective:
		s.alert=Army.HIDDEN
