extends RefCounted
const Town=preload("res://simulation/settlement.gd")

const Army=preload("res://simulation/garrison.gd")
const NONE:=Vector2i(-1,-1)

# A slot is reserved from departure. A damaged curtain no longer protects
# the common house. No food, temporary tools or beds are created here.
static func capacity(t,h) -> int:
	if h.stage!=4 or (not t.damage.sites.is_empty() and not t.damage.available(t.Damage.HOUSE,t.huts.find(h))): return 0
	if h.kind==t.LODGE:
		var places:=5
		for gate in t.works.gates:
			if gate.level>0 and not gate.damaged and t.works.alarm<0: places+=2*gate.level
		return places
	return 3 if h.kind==t.HOUSE else int(h.kind==t.SHELTER)*2

static func _friendly(net,i:int,j:int) -> bool:
	if i==j: return true
	var a:int=net.realms.seats[i].capital
	var b:int=net.realms.seats[j].capital
	return a==b or net.realms.ties[net.realms.pair(a,b)].score>=net.realms.ALLY

static func _find(net,t,p,danger:Vector2i,used:Dictionary) -> Vector2i:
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
			var safe:float=h.door.distance_to(danger)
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

static func _escape(net,t,p,danger:Vector2i,used:Dictionary):
	var s=p.service
	Army.interrupt(t,p)
	s.reset()
	s.alert=Army.FLEE
	var slot:=_find(net,t,p,danger,used)
	if slot!=NONE:
		var h=net.towns[slot.x].huts[slot.y]
		if t._plan(p,t.ROAM,h.door,1):
			s.refuge=slot
			used[slot]=used.get(slot,0)+1
			if slot.x!=t.number:
				s.alert=Army.EXILE
				t.guard.evacuated+=1
			return
	var away:=Vector2(p.cell-danger).normalized()
	if away==Vector2.ZERO: away=Vector2.from_angle(p.id*2.4)
	for angle in [0.,.52,-.52,1.1,-1.1,1.56,-1.56]:
		var dest:Vector2i=p.cell+Vector2i((away.rotated(angle)*10.).round())
		if t.nav.walkable(dest) and t._plan(p,t.ROAM,dest,1): return

static func _exposed(t,p) -> bool:
	if p.service.unit or p.id in t.port.crew or p.task in [t.SAIL,t.SHIPWRIGHT]: return false
	if p.service.alert in [Army.RESIST,Army.DOWN,Army.RALLY,Army.SURRENDER]: return false
	return not p.booked or p.task in [t.ENGINEER,t.GRIND,t.BAKE,t.RAISE]

static func _alarm(net,t,p,c:Vector2i,used:Dictionary,defense:int) -> bool:
	var s=p.service
	if s.alert==Army.COVER or (s.alert==Army.EXILE and p.sheltered):
		var h=net.towns[s.refuge.x].huts[s.refuge.y]
		if capacity(net.towns[s.refuge.x],h)>0 and (h.kind==t.LODGE or p.cell.distance_squared_to(c)>9): return false
	if s.alert in [Army.FLEE,Army.EXILE] and p.walking() and p.objective.distance_squared_to(c)>36: return false
	var family:=false
	for id in p.children:
		var kid=t.people[id]
		if kid.alive and kid.age<18 and kid.village==t.number and kid.cell.distance_squared_to(c)<100:
			family=true
			break
	var brave:=hash(Vector2i(p.id,t.eco.map.world_seed))%100
	if net.campaign is Dictionary and s.alert==Army.CALM and p.age>=18 and not family and brave>=77 and p.cell.distance_squared_to(c)<26:
		Army.interrupt(t,p)
		s.reset()
		s.alert=Army.SURRENDER
		return false
	if defense<5 and s.alert==Army.CALM and p.age>=18 and p.age<65 and p.energy>.2 and not p.due and s.health>55 and brave<(45 if family else 24):
		Army.interrupt(t,p)
		s.alert=Army.RESIST
		s.tool=_tool(t,p)
		s.position=p.current
		s.previous=s.position
		t.guard.resistance+=1
		return true
	if s.refuge!=NONE: used[s.refuge]-=1
	_escape(net,t,p,c,used)
	return false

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
	for t in net.towns:
		for p in t.living:
			var s=p.service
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
	var used:=reservations(net)
	var defense:=0
	var subjects:=[]
	for p in t.living:
		if p.service.alert==Army.RESIST: defense+=1
		if not p.service.unit and _exposed(t,p): subjects.append(p)
	if subjects.is_empty(): return
	# Check just the invading column, never every individual in the world.
	var threats:Array[Vector2i]=[]
	var occupied:Dictionary[Vector2i,bool]={}
	for id in net.party:
		var enemy:=t.people[id]
		var s:=enemy.service
		if s.alert==Army.RALLY or s.alert==Army.DOWN: continue
		var cell:Vector2i=enemy.cell
		if s.alert==Army.ENGAGE: cell=Vector2i(roundi(s.position.x),roundi(s.position.z))
		if not occupied.has(cell):
			occupied[cell]=true
			threats.append(cell)
	if threats.is_empty(): return
	for minors in [true,false]:
		for p:Town.Person in subjects:
			if (p.age<18)!=minors: continue
			var nearest:=145
			var origin:=p.cell
			var danger:=Vector2i.ZERO
			for cell in threats:
				var d:=origin.distance_squared_to(cell)
				if d<nearest:
					danger=cell
					nearest=d
			if nearest==145: continue
			if _alarm(net,t,p,danger,used,defense): defense+=1

static func advance(t,p):
	var s=p.service
	if s.alert in [Army.DOWN,Army.RESIST,Army.RALLY]: return
	if s.until>0 and t.tick>=s.until:
		if (s.alert==Army.EXILE and p.cell.distance_squared_to(t.site.store)>64) or p.age<3:
			Army.interrupt(t,p)
			s.alert=Army.RETURN
			s.refuge=NONE
			s.until=0
			if t._plan(p,t.ROAM,t.huts[p.home].door if p.age<3 else t.site.store,1): return
		Army.interrupt(t,p)
		s.reset()
		return
	if p.walking():
		t._move(p)
		return
	if s.alert==Army.RETURN:
		t._release(p)
		s.reset()
	elif s.refuge!=NONE and p.cell==p.objective and not p.sheltered:
		p.sheltered=true
		t.guard.sheltered+=1
		if s.alert!=Army.EXILE: s.alert=Army.COVER
		s.health=mini(100,s.health+8)
