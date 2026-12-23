extends RefCounted

const Basin=preload("res://world/basin.gd")
const Ecosystem=preload("res://simulation/ecosystem.gd")
const Trails=preload("res://world/trails.gd")
const Settlement=preload("res://simulation/settlement.gd")
var town:Settlement
const Routes=preload("res://simulation/routes.gd")
var routes:=Routes.new()
const STEP:=.1
const GROUPS:=5
const SLICE:=STEP/GROUPS
const ACTIONS:=["Explorando","Busca fruta","Comiendo","Descansando","Observando","Cazando","Huyendo","Presa capturada","Comiendo presa","Pastando"]
enum {EXPLORE, SEEK, EAT, REST, IDLE, HUNT, FLEE, ABSENT, FEED, GRAZE}
enum {FOX,RABBIT,DEER,WOLF,BOAR,GOAT}
const SPECIES:=["Zorro","Conejo","Ciervo","Lobo","Jabalí","Cabra montés"]
const SIZE:=[.93,.61,1.46,1.12,.97,1.14]
const POPULATION:=[RABBIT,DEER,RABBIT,BOAR,GOAT,RABBIT,DEER,BOAR,RABBIT,FOX,DEER,RABBIT,GOAT,DEER,RABBIT,BOAR,RABBIT,WOLF]
const HABITATS:=[
	[Basin.WOODS,Basin.SCRUB,Basin.PRAIRIE],
	[Basin.PRAIRIE,Basin.RIPARIAN,Basin.SCRUB],
	[Basin.WOODS,Basin.PRAIRIE],
	[Basin.WOODS,Basin.HIGHLAND],
	[Basin.WOODS,Basin.RIPARIAN],
	[Basin.HIGHLAND]
]

class Animal:
	var kind:=0
	var home:=Vector2i.ZERO
	var prey:=-1
	var danger:=-1
	var cell:Vector2i
	var target:Ecosystem.Plant
	var path:=PackedVector2Array()
	var waypoint:=1
	var travel:=0.
	var appetite:=0.
	var energy:=0.
	var action:=IDLE
	var until:=0
	var hunger_rate:float
	var pace:float
	var target_expires:=0
	var avoid:Ecosystem.Plant

var map:Basin
var eco:Ecosystem
var nav:Trails
var rng:=RandomNumberGenerator.new()
var positions:=PackedVector3Array()
var previous:=PackedVector3Array()
var headings:=PackedFloat32Array()
var speeds:=PackedFloat32Array()
var animals:Array[Animal]=[]
var weather:=preload("res://simulation/weather.gd").new()
var powers:=preload("res://simulation/cataclysms.gd").new()
var wild:=preload("res://simulation/wilderness.gd").new()
var kills:=0
var arrivals:=0
var habitats:Array[Array]=[]
var tick:=0
var replans:=0
var rests:=0
var phase:=0
var cursor:=[0,0,0,0,0]

func _init(model:Basin,count:int,founders:=false):
	map=model
	eco=Ecosystem.new(map)
	nav=eco.trails
	if founders:
		town=Settlement.new(eco)
		routes.register(town)
		if map.version>1 and not town.people.is_empty(): routes.realms.sync(routes.towns)
		routes.campaign.sync(routes.realms)
		routes.territory.start(routes)
	rng.seed=model.world_seed+41
	var starts:Array[Vector2i]=[]
	var close:Array[Vector2i]=[]
	for kind in SPECIES.size(): habitats.append([])
	if map.edits.ocean: return
	var range_limit:=map.extent-20
	for z in range(-range_limit,range_limit+1):
		for x in range(-range_limit,range_limit+1):
			var c:=Vector2i(x,z)
			if not nav.walkable(c) or nav.sizes[nav.regions[nav.index(c)]]<32: continue
			starts.append(c)
			if map.version>1:
				var j:=map.index(x,z)
				for kind in SPECIES.size():
					if map.habitat[j] in HABITATS[kind] and not nav.clearings.has(c):
						habitats[kind].append(c)
			if absi(z)<=12 and model.distance_to_bank(x,z)<9.: close.append(c)
	for i in count:
		var a:=Animal.new()
		var pool:Array=close if i<14 and not close.is_empty() else starts
		a.kind=i%2
		if map.version>1:
			a.kind=POPULATION[i%POPULATION.size()]
			if habitats[a.kind].is_empty(): a.kind=RABBIT if not habitats[RABBIT].is_empty() else DEER
			pool=habitats[a.kind] if not habitats[a.kind].is_empty() else starts
		var best:=INF
		for attempt in (36 if map.version>1 and a.kind in [FOX,WOLF] else 10):
			var cell:Vector2i=pool[rng.randi_range(0,pool.size()-1)]
			if map.version>1 and a.kind in [FOX,WOLF]:
				var dist:=10000.
				for other in range(maxi(0,i-18),i):
					var animal:=animals[other]
					if not _edible(a,animal) or nav.regions[nav.index(cell)]!=nav.regions[nav.index(animal.cell)]: continue
					dist=minf(dist,absf(cell.distance_to(animal.cell)-7.))
				if dist>=best: continue
				best=dist
				a.cell=cell
			else:
				a.cell=cell
				if nav.occupied[nav.index(a.cell)]==0: break
		_add_animal(a,i,count)
	previous=positions.duplicate()

func _add_animal(a:Animal,i:int,count:int):
	a.home=a.cell
	nav.occupied[nav.index(a.cell)]+=1
	positions.append(Vector3(a.cell.x,nav.heights[nav.index(a.cell)],a.cell.y))
	a.appetite=rng.randf_range(.1,.92)
	a.energy=rng.randf_range(.42,1.)
	a.hunger_rate=rng.randf_range(.012,.019)
	a.pace=rng.randf_range(1.31,1.77) if i%2==0 else rng.randf_range(1.06,1.41)
	if map.version>1 and a.kind in [FOX,WOLF]:
		a.appetite=maxf(.61,a.appetite)
		a.hunger_rate*=.58
		a.pace=1.74
	a.until=tick+rng.randi_range(0,mini(40,2+count/36))
	animals.append(a)
	headings.append(rng.randf()*TAU)
	speeds.append(0.)


const HUMAN:=6
const PioneerSite=preload("res://world/pioneer_site.gd")
const JOIN_RADIUS:=24
const STREET_RADIUS:=10
func host(c:Vector2i) -> Settlement:
	if map.version<2 or not nav.walkable(c) or not town: return null
	var nearest:Settlement
	var best:=INF
	for t in routes.towns:
		# A party preparing a new destination has no settlement there yet.
		if t.huts.is_empty() or not t.settled(): continue
		if nav.regions[nav.index(c)]!=nav.regions[nav.index(t.site.store)]: continue
		var distance:=c.distance_squared_to(t.site.store)
		if distance==0: return t
		if distance>JOIN_RADIUS*JOIN_RADIUS:
			var closest:=INF
			for h in t.huts: closest=minf(closest,c.distance_squared_to(h.door))
			if closest>STREET_RADIUS*STREET_RADIUS: continue
			distance=roundi(closest)
		if distance<best:
			nearest=t
			best=distance
	return nearest

func human_limit_reached(c:Vector2i) -> bool:
	var t:=host(c)
	return t!=null and routes.growth_room(t.number)==0

func can_place(kind:int,c:Vector2i) -> bool:
	if not nav.walkable(c) or nav.wading.has(c): return false
	if kind==HUMAN:
		if map.version<2 or (town and town.huts.is_empty()): return false
		var t:=host(c)
		if t: return routes.growth_room(t.number)>0
		return nav.sizes[nav.regions[nav.index(c)]]>=PioneerSite.MIN_AREA
	return kind>=0 and kind<SPECIES.size()

func place(kind:int,c:Vector2i) -> bool:
	if kind==HUMAN:
		if not can_place(kind,c): return false
		var t:=host(c)
		var founding:=t==null
		if founding:
			if town and nav.streets.is_empty(): routes.protect_roads()
			var site:=PioneerSite.survey(eco,c)
			if not site: return false
			t=routes.found_here(site,tick)
			if not town: town=t
		var female:=t.family.rng.randi_range(0,1)==1
		if t.pioneer and t.living.size()==1: female=not t.living[0].female
		var p:Settlement.Person=t.family._newcomer(t,female,t.family.rng.randi_range(18,36),0)
		if t.pioneer: p.moved_at=t.tick
		t.family.arrivals+=1
		nav.occupied[nav.index(p.cell)]-=1
		p.cell=c
		p.previous=t.point(c)
		p.current=p.previous
		nav.occupied[nav.index(c)]+=1
		# Accept the arrival even when the last bed is already reserved.
		# Expansion uses the full census, including residents waiting for a home.
		p.home=-1
		if t.completed>=2 and t.living.size()<=t.family.beds(t) and t.family.expected(t)<=t.family.beds(t):
			t.family.house(t)
		elif t.living.size()>=24:
			# Everyone belongs to the town immediately. Spread first job
			# searches over two simulated seconds, including across saves.
			p.remaining=(t.living.size()*7+t.number*11)%20
		t.family.record(t,p.first_name+" llegó al valle")
		if founding or t.number>=routes.realms.seats.size() or routes.realms.seats[t.number].leader<0 or routes.realms.chief(t.number)<0:
			routes.realms.sync(routes.towns)
			routes.sovereignty.reconcile(routes)
			routes.campaign.sync(routes.realms)
		if founding:
			routes.territory.found(routes)
			routes.territory.active=true
			routes.territory._process(routes,routes.territory.BUDGET)
			var news:=p.first_name+" fundó "+Routes.Realms.place_name(t.number)
			routes.note(news)
			routes.realms.record(t.family.clock,news)
	else:
		if not can_place(kind,c): return false
		var a:=Animal.new()
		a.cell=c
		a.kind=kind
		_add_animal(a,animals.size(),animals.size()+1)
		previous.append(positions[-1])
	return true

func _release(a:Animal):
	if a.target:
		eco.reserve(a.target,-1)
		a.target=null

func _stop(a:Animal,action:int,duration:int):
	a.action=action
	a.until=tick+duration
	a.path.clear()
	a.waypoint=1

func _seek(a:Animal) -> bool:
	var key:=eco.tile(a.cell)
	var best:=145.
	var chosen:Ecosystem.Plant
	var goal:=Vector2i.ZERO
	var side:=nav.bank[nav.index(a.cell)]
	var region:=nav.regions[nav.index(a.cell)]
	for y in range(key.y-1,key.y+2):
		for x in range(key.x-1,key.x+2):
			var group:=Vector2i(x,y)
			if not eco.tiles.has(group): continue
			for t:Ecosystem.Plant in eco.tiles[group]:
				if t.fruit<=t.reserved or t==a.avoid: continue
				var d:=a.cell.distance_squared_to(t.cell)
				if d>=best or nav.bank[nav.index(t.cell)]!=side: continue
				var nearest:=INF
				for dir:Vector2i in Ecosystem.NEAR:
					var c:=t.cell+dir
					var cost:=a.cell.distance_squared_to(c)
					if cost>=nearest or not nav.walkable(c): continue
					if nav.regions[nav.index(c)]!=region: continue
					if absf(nav.heights[nav.index(c)]-t.point.y)>1.: continue
					nearest=cost
					goal=c
					chosen=t
					best=d
	a.avoid=null
	if not chosen: return false
	var path:=nav.path(a.cell,goal)
	if path.is_empty():
		a.avoid=chosen
		return false
	a.target=chosen
	eco.reserve(chosen,1)
	a.target_expires=tick+300
	a.action=SEEK
	a.path=path
	a.waypoint=1
	return true

func living() -> int:
	return animals.size()-kills+arrivals

func _edible(predator:Animal,prey:Animal) -> bool:
	if prey.action==ABSENT: return false
	if predator.kind==FOX: return prey.kind==RABBIT
	return predator.kind==WOLF and prey.kind in [DEER,RABBIT,GOAT,BOAR]

func _hunt(index:int,hunter:Animal) -> bool:
	var distance:=169.
	var chosen:=-1
	var region:=nav.regions[nav.index(hunter.cell)]
	for id in animals.size():
		var prey:=animals[id]
		if not _edible(hunter,prey): continue
		var d:=hunter.cell.distance_squared_to(prey.cell)
		if d>=distance or nav.regions[nav.index(prey.cell)]!=region: continue
		chosen=id
		distance=d
	if chosen<0: return false
	var victim:=animals[chosen]
	var route:=nav.path(hunter.cell,victim.cell)
	if route.is_empty() or route.size()>21: return false
	hunter.path=route
	hunter.waypoint=1
	hunter.action=HUNT
	hunter.prey=chosen
	hunter.target_expires=tick+127
	if distance<36.: victim.danger=index
	return true

func _evade(a:Animal):
	var hunter:=animals[a.danger]
	a.danger=-1
	if hunter.action!=HUNT or a.cell.distance_squared_to(hunter.cell)>49: return
	var away:=Vector2(a.cell-hunter.cell).normalized()
	for turn in [0.,.61,-.61,1.18,-1.18]:
		var dest:=a.cell+Vector2i((away.rotated(turn)*6.).round())
		var path:=nav.path(a.cell,dest)
		if path.size()<2 or path.size()>10: continue
		_release(a)
		a.path=path
		a.waypoint=1
		a.action=FLEE
		return

# At contact, release the prey's fruit claim and every reserved part of
# its unfinished edge. Its slot remains stable for camera and save IDs.
func take_prey(index:int,hunted:=false):
	var victim:=animals[index]
	# Fire, lightning and powers also remove animals through this function.
	if hunted and victim.kind==RABBIT: eco.sounds.rabbit_caught(positions[index])
	wild.risk.burns.erase(-1-index)
	_release(victim)
	if victim.travel>0.:
		nav.reserve(victim.cell,Vector2i(victim.path[victim.waypoint]),-1)
		victim.travel=0.
	nav.occupied[nav.index(victim.cell)]-=1
	_stop(victim,ABSENT,rng.randi_range(470,920))
	speeds[index]=0.
	victim.danger=-1
	victim.prey=-1
	kills+=1

func _pursue(index:int,hunter:Animal) -> bool:
	var victim:=animals[hunter.prey]
	if _edible(hunter,victim) and tick<hunter.target_expires:
		if victim.cell.distance_squared_to(hunter.cell)<=1 and positions[index].distance_to(positions[hunter.prey])<=1.16:
			take_prey(hunter.prey,true)
			speeds[index]=0.
			hunter.prey=-1
			hunter.appetite=.035
			_stop(hunter,FEED,32)
			return false
		if victim.cell.distance_squared_to(hunter.cell)<36 and victim.action!=FLEE: victim.danger=index
		if hunter.waypoint<hunter.path.size() and Vector2i(hunter.path[-1])==victim.cell: return true
		var path:=nav.path(hunter.cell,victim.cell)
		if path.size()>1 and path.size()<=21:
			hunter.path=path
			hunter.waypoint=1
			return true
	hunter.prey=-1
	speeds[index]=0.
	_stop(hunter,IDLE,8)
	return false

func _immigrate(index:int,a:Animal):
	var bank:=nav.bank[nav.index(a.home)]
	var pool:=habitats[a.kind]
	if pool.is_empty(): return
	for trial in 12:
		var c:Vector2i=pool[rng.randi_range(0,pool.size()-1)]
		if not nav.walkable(c) or nav.bank[nav.index(c)]!=bank or nav.occupied[nav.index(c)]!=0: continue
		nav.occupied[nav.index(c)]+=1
		a.cell=c
		a.home=c
		positions[index]=Vector3(c.x,nav.heights[nav.index(c)],c.y)
		previous[index]=positions[index]
		a.avoid=null
		a.appetite=.28
		a.energy=.95
		_stop(a,IDLE,12)
		arrivals+=1
		return
	a.until=tick+50

func _decide(a:Animal,index:int):
	if a.energy<.18:
		_stop(a,REST,rng.randi_range(32,64))
		rests+=1
		return
	if a.appetite>=.53:
		if map.version>1 and a.kind in [FOX,WOLF]:
			if _hunt(index,a): return
		elif _seek(a): return
		elif map.version>1 and a.kind in [RABBIT,DEER,GOAT] and map.fertility[map.index(a.cell.x,a.cell.y)]>.36:
			_stop(a,GRAZE,23)
			return
	for k in 6:
		var destination:=a.cell+Vector2i(rng.randi_range(-8,8),rng.randi_range(-8,8))
		if destination==a.cell or not nav.walkable(destination): continue
		var path:=nav.path(a.cell,destination)
		if path.size()>1:
			a.path=path
			a.action=EXPLORE
			a.waypoint=1
			return
	_stop(a,IDLE,rng.randi_range(6,17))

func _step(i:int,a:Animal):
	# Commit to one edge. At its end, validate the next edge against live obstacles.
	if a.travel==0.:
		if a.action==HUNT and not _pursue(i,a): return
		if a.target and (not a.target.alive or tick>=a.target_expires):
			_release(a)
			_stop(a,IDLE,1)
			replans+=1
		if a.waypoint>=a.path.size():
			speeds[i]=0.
			if a.target and a.cell.distance_squared_to(a.target.cell)==1:
				_stop(a,EAT,10)
			else:
				_release(a)
				_stop(a,IDLE,rng.randi_range(3,17))
			return
		var dest:=Vector2i(a.path[a.waypoint])
		if not nav.edge_clear(a.cell,dest):
			_release(a)
			_stop(a,IDLE,1)
			speeds[i]=0.
			replans+=1
			return
		nav.reserve(a.cell,dest,1)
		headings[i]=Vector2(dest-a.cell).angle()
		speeds[i]=a.pace
		if a.action==HUNT: speeds[i]*=1.6
		if a.action==FLEE: speeds[i]*=1.67
	var to:=a.path[a.waypoint]
	var diagonal:=to.x!=a.cell.x and to.y!=a.cell.y
	a.travel+=(a.pace*(1.6 if a.action==HUNT else (1.67 if a.action==FLEE else 1.)))*STEP*(.70710678 if diagonal else 1.)*nav.slowdown.get(Vector2i(to),1.)
	var pos:=Vector2(a.cell).lerp(to,minf(1.,a.travel))
	var h:float
	if a.travel>=1.:
		var end:=Vector2i(to)
		nav.reserve(a.cell,end,-1)
		nav.occupied[nav.index(a.cell)]-=1
		nav.occupied[nav.index(end)]+=1
		a.cell=end
		a.waypoint+=1
		a.travel=0.
		h=nav.heights[nav.index(end)]
	elif nav.bank[nav.index(a.cell)]==0 or nav.bank[nav.index(Vector2i(to))]==0:
		h=lerpf(nav.heights[nav.index(a.cell)],nav.heights[nav.index(Vector2i(to))],a.travel)
	else:
		h=map.height(pos.x,pos.y)
	positions[i]=Vector3(pos.x,h,pos.y)
	a.energy=maxf(0.,a.energy-.0022)

# A patrol can break a wolf's hunt near inhabitants. Use the animal's
# existing escape action, only at a free edge to keep reservations balanced.
func _watch():
	for a in animals:
		if a.kind!=WOLF or a.action!=HUNT or a.travel>0.: continue
		for t in routes.towns:
			if t.site.store.distance_squared_to(a.cell)>1296: continue
			var sentinel
			for p in t.living:
				if not p.service.unit or p.booked or p.cell.distance_squared_to(a.cell)>81: continue
				sentinel=p
				break
			if not sentinel: continue
			var away:=Vector2(a.cell-sentinel.cell).normalized()
			for angle in [0.,.72,-.72,1.3,-1.3]:
				var dest:=a.cell+Vector2i((away.rotated(angle)*6.).round())
				var path:=nav.path(a.cell,dest)
				if path.size()<2 or path.size()>10: continue
				a.prey=-1
				a.path=path
				a.waypoint=1
				a.action=FLEE
				t.guard.repelled+=1
				break
			if a.action==FLEE: break

func advance():
	for i in GROUPS: advance_slice()

func interpolated(i:int,fraction:float) -> Vector3:
	var blend:=(posmod(phase-1-i,GROUPS)+fraction)/GROUPS
	return previous[i].lerp(positions[i],blend)

# Spread each 100 ms tick over five deterministic 20 ms groups. A group
# revisits each of its members at 10 Hz regardless of the camera or frame rate.
func advance_slice():
	if phase==0:
		tick+=1
		eco.advance(tick)
		if map.version>1:
			weather.advance(self)
			wild.advance(self)
			powers.advance(self)
		if town:
			routes.advance()
			if tick%12==0 and not routes.strategy.enemies.is_empty(): _patrol()
			for village in routes.towns:
				if village.family.famine.is_empty(): continue
				for id in village.family.famine:
					var p:=village.people[id]
					if not p.alive or p.service.health<=0: continue
					p.service.health=0
					wild.risk.burns.erase(id)
					wild.risk._loss(self,p,"hambre")
				village.family.famine.clear()
				if village.completed>=2: village.family.house(village)
				routes.realms.sync(routes.towns)
				routes.sovereignty.reconcile(routes)
			if not nav.boardwalk.is_empty():
				for village in routes.towns:
					if not village.damage.sites.is_empty(): village.damage.collapse_bridge(village,self)
			if map.version>1: wild.Brigade.advance(self)
			if tick%5==0: _watch()
	var size:=(animals.size()+GROUPS-1-phase)/GROUPS
	var budget:=maxi(2,ceili(size/31.))
	var offset:int=cursor[phase]
	for j in size:
		var slot:=(offset+j)%size
		var i:=phase+slot*GROUPS
		previous[i]=positions[i]
		var a:=animals[i]
		if a.action==ABSENT:
			if tick>=a.until: _immigrate(i,a)
			continue
		if a.danger>=0 and a.travel==0.: _evade(a)
		a.appetite=minf(1.,a.appetite+a.hunger_rate*STEP)
		if a.action in [EXPLORE,SEEK,HUNT,FLEE]:
			_step(i,a)
			continue
		if a.action==REST: a.energy=minf(1.,a.energy+.024)
		if tick<a.until: continue
		if a.action==EAT:
			if a.target and a.cell.distance_squared_to(a.target.cell)==1 and eco.consume(a.target):
				a.appetite=maxf(0.,a.appetite-.72)
				a.target=null
			else:
				_release(a)
			_stop(a,IDLE,5)
		elif a.action==GRAZE:
			a.appetite=maxf(0.,a.appetite-.41)
			_stop(a,IDLE,6)
		elif budget>0:
			_decide(a,i)
			budget-=1
			if budget==0: cursor[phase]=(slot+1)%size
	phase=(phase+1)%GROUPS

# Only index the cells around actual trespassers. Formal battles own their
# participants and casualties, including crews and strategic columns.
func _patrol():
	const Combat=preload("res://simulation/skirmish.gd")
	var r:=routes.realms
	var contacts:={}
	for t in routes.towns:
		var home:=r.crown_of(t.number)
		if home<0: continue
		for p in t.living:
			if p.age<18 or p.sheltered or p.booked or p.service.joined>=0 or p.id in routes.strategy.deployed or p.task==Settlement.SAIL: continue
			var owner:=routes.territory.at(p.cell)
			if owner<0 or owner==t.number: continue
			var rival:=r.crown_of(owner)
			if rival<0 or rival==home or not routes.strategy.enemies.has(r.pair(home,rival)): continue
			if not r.civil_combat and r.species(owner)==r.species(t.number): continue
			contacts.get_or_add(owner,{}).get_or_add(p.cell,[]).append(p)
	if contacts.is_empty(): return
	var fallen:=[]
	for t in routes.towns:
		if not contacts.has(t.number): continue
		var local:Dictionary=contacts[t.number]
		for p in t.living:
			var s:=p.service
			if p.age<18 or p.sheltered or p.booked or s.joined>=0 or s.health<55 or p.task==Settlement.SAIL or p.id in routes.strategy.deployed: continue
			if routes.territory.at(p.cell)!=t.number: continue
			var target:Settlement.Person
			var distance:=Combat.DISTANCE*Combat.DISTANCE
			for x in range(-1,2):
				for y in range(-1,2):
					var cell:=p.cell+Vector2i(x,y)
					if not local.has(cell): continue
					for q in local[cell]:
						var d:=p.current.distance_squared_to(q.current)
						if d<distance and q.service.health>0 and q.service.hit!=t.tick:
							target=q
							distance=d
			if not target: continue
			s.strike=t.tick
			s.style=Combat.CUT
			s.face=(target.current-p.current).normalized()
			Combat._wound(t,p,target,Combat.CUT,true)
			if target.service.health==0: fallen.append(target)
	for q in fallen:
		wild.risk.burns.erase(q.id)
		wild.risk._loss(self,q,"combate fronterizo")
	if not fallen.is_empty():
		r.sync(routes.towns)
		routes.sovereignty.reconcile(routes)
