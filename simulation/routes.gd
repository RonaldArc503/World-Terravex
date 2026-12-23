extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Charter=preload("res://world/charter.gd")
const LIMIT:=8191 # 13-bit owner in the territorial grid
var scouting:=false
var surveyed:=Town.Site.NONE
const FOUND_POPULATION:=Town.Family.Rules.COLONY_ADULTS
const FOUND_BUILDINGS:=Town.Family.Rules.COLONY_BUILDINGS
const FOUND_MATERIALS:=Vector2i(11,6)
const FOUND_REACH:=32
const ISLAND_GRAIN:=10
var fishery:=preload("res://simulation/fishery.gd").new()
const Realms=preload("res://simulation/realms.gd")
const HUMAN_LIMIT:=Realms.HUMAN_LIMIT
const NAMES:=Realms.NAMES
var realms:=Realms.new()
var heraldry:=preload("res://simulation/heraldry.gd").new()
var sovereignty:=preload("res://simulation/sovereignty.gd").new()

func has_office(i:int,id:int) -> bool:
	return id>=0 and i<realms.seats.size() and id in [realms.king(i),realms.chief(i)]

const Territory=preload("res://world/territory.gd")
var territory:=Territory.new()
var strategy:=preload("res://simulation/strategy.gd").new()
var campaign:=preload("res://simulation/campaign.gd").new()
const YEAR:=Town.Family.YEAR
const KIT:=[Vector2i(Town.GRAIN,8),Vector2i(Town.WOOD,6),Vector2i(Town.STONE,3)]
enum {IDLE, FOUND, MOVE, TRADE, WAR}
enum {GATHER, OUT, BACK}
var towns:Array[Town]=[]
var charter:=Charter.new()
var roads:Array[PackedVector2Array]=[]
# Paving and fortifications own permanent section indices. Keep diversions
# separate, with an empty path denoting a temporarily severed link.
var detours:Dictionary[int,PackedVector2Array]={}
var links:Array[Vector2i]=[]
var uses:=PackedInt32Array()
var party:Array[int]=[]
var mode:=IDLE
var leg:=GATHER
var origin:=-1
var dest:=-1
var started:=0
var next_decision:=0
var next_move:=0
var next_found:=0
var give:=Vector2i.ZERO
var take:=Vector2i.ZERO
var swaps:=0
var migrants:=0
var settlers:=0
var exchanged:=PackedInt32Array([0,0,0,0,0])
var notices:=PackedStringArray()
var news_at:=-100

# Local counters are invalidated by demographic and military events. Sum
# each resident only once per ancestor, even after a nested annexation.
var _local:Dictionary={}
var soldiers:Dictionary={}
var roster_revision:=0
var _road_index:Dictionary={}
var _indexed:=0
var _reports:Dictionary={}
var _revision:=-1
var _flags:=PackedInt32Array()

func refresh_loyalty():
	_reports.clear()

func changed(i:int):
	_local.erase(i)
	roster_revision+=1
	_reports.clear()

func census(i:int) -> Dictionary:
	if _revision!=realms.revision or _reports.is_empty():
		_revision=realms.revision
		_reports.clear()
		for id in realms.seats.size():
			if not _local.has(id):
				var residents:=0
				var troops:=0
				var ids:Array[int]=[]
				var fit:=0
				for p in towns[id].living:
					if p.service.health==0: continue
					residents+=1
					if p.service.unit:
						troops+=1
						ids.append(p.id)
						if p.service.health>=55: fit+=1
				soldiers[id]=ids
				_local[id]=Vector3i(residents,troops,fit)
			var own:Vector3i=_local[id]
			_reports[id]={"own":own.x,"own_army":own.y,"total":0,"army":0,"capacity":0,"houses":0,"cities":0,"villages":0}
		for id in realms.seats.size():
			var local:Vector3i=_local[id]
			if local.x==0: continue
			var cursor:=id
			var willing:=true
			while true:
				var row:Dictionary=_reports[cursor]
				row.total+=local.x
				row.army+=local.y
				if willing: row.capacity+=local.z
				if id!=cursor: row.houses+=1
				if local.x>=50: row.cities+=1
				else: row.villages+=1
				if realms.lord(cursor)==cursor: break
				willing=willing and campaign.loyalty(cursor)>=campaign.LEVY
				cursor=realms.lord(cursor)
	return _reports[i]

func register(t:Town):
	t.guard.network=weakref(self)
	t.number=towns.size()
	if not towns.is_empty():
		var first:=towns[0]
		t.people=first.people
		t.family.names_used=first.family.names_used
		t.claims=first.claims
		t.steps=first.steps
		t.dirty_steps=first.dirty_steps
		t.trades.workshops=first.trades.workshops
		t.trades.workshops.append(t.trades.tools)
	towns.append(t)

func total() -> int:
	var count:=0
	for t in towns: count+=t.living.size()
	return count

# Travellers still live at their origin. Only a move between crowns needs
# a reservation. Founding a daughter village just redistributes residents.
func growth_room(i:int,planning:=false) -> int:
	if strategy.pending_annexations.has(i): return 0
	var room:=realms.free_slots(i,planning)
	if mode==MOVE and realms.crown_of(dest)==realms.crown_of(i) and realms.crown_of(origin)!=realms.crown_of(dest):
		room-=party.size()
	return maxi(0,room)

func migration_room(a:int,b:int,rooms:Dictionary={}) -> int:
	var root:=realms.crown_of(b)
	if realms.crown_of(a)==root: return maxi(HUMAN_LIMIT,towns[a].living.size())
	if not rooms.has(root): rooms[root]=realms.free_slots(root)
	return rooms[root]

# The registry includes the dead. Regional labels count living subjects
# in the whole domain even if the capital itself is temporarily empty.
func inhabited(id:int,domain:=false) -> bool:
	if id<0 or id>=towns.size(): return false
	if id>=realms.seats.size(): return not towns[id].living.is_empty()
	var row:=census(id)
	return row.total>0 if domain else row.own>0

func note(text:String):
	news_at=towns[0].tick
	if notices.size()>=5: notices.remove_at(0)
	notices.append(text)

func road(a:int,b:int) -> int:
	var edge:=link_index(a,b)
	return -1 if detours.has(edge) and detours[edge].is_empty() else edge

func route_path(edge:int) -> PackedVector2Array:
	return detours.get(edge,roads[edge])

func link_index(a:int,b:int) -> int:
	# Links are appended as villages settle and rebuilt in order on load.
	while _indexed<links.size():
		_road_index[links[_indexed]]=_indexed
		_indexed+=1
	return _road_index.get(Vector2i(mini(a,b),maxi(a,b)),-1)

func _clear(path:PackedVector2Array) -> bool:
	var n:=towns[0].nav
	if path.size()<2 or not n.walkable(Vector2i(path[0])): return false
	for j in range(1,path.size()):
		if not n.edge_clear(Vector2i(path[j-1]),Vector2i(path[j])): return false
	return true

func resurvey(opened:bool):
	if towns.size()<2: return
	var n:=towns[0].nav
	var changed:=false
	for edge in links.size():
		var pair:=links[edge]
		if _clear(roads[edge]):
			if not detours.erase(edge): continue
		else:
			var a:=towns[pair.x].site.store
			var b:=towns[pair.y].site.store
			if detours.has(edge):
				if _clear(detours[edge]): continue
				if detours[edge].is_empty() and (not opened or n.regions[n.index(a)]!=n.regions[n.index(b)]): continue
			detours[edge]=n.expedition(a,b)
		changed=true
		if mode!=IDLE and origin in [pair.x,pair.y] and dest in [pair.x,pair.y] and not by_river():
			if mode==WAR and leg!=BACK:
				strategy._adopt_campaign(self,realms.seats[origin].capital,realms.seats[dest].capital)
			else: interrupt_journey()
	if opened:
		var old:=links.size()
		for i in towns.size():
			if not towns[i].settled(): continue
			for j in i:
				if not towns[j].settled() or link_index(j,i)>=0: continue
				if n.regions[n.index(towns[i].site.store)]==n.regions[n.index(towns[j].site.store)]: _connect(j,i)
		changed=changed or links.size()!=old
	if not changed: return
	for f in strategy.fronts.duplicate():
		if f.phase!=strategy.RETURN and not f.get("sea",0) and road(f.origin,f.dest)<0:
			strategy.withdraw(self,f,"Camino cortado")
	protect_roads(false)

func protect_roads(refresh_layout:=true):
	var nav:=towns[0].nav
	var streets:=nav.streets
	streets.clear()
	if refresh_layout: nav.layout.rebuild(towns)
	for t in towns:
		t.wards.protect(t)
		for i in t.mill.sites.size(): streets[t.mill.door(i)]=true
	var paths:=roads.duplicate()
	for path in detours.values():
		if not path.is_empty(): paths.append(path)
	# From the yard to the regional road, keep the whole marching column
	# clear of new houses and trees. Recover the same lanes after loading.
	if mode==WAR and leg==OUT:
		var edge:=road(origin,dest)
		if edge>=0:
			for id in party:
				var path:=towns[0].people[id].path
				var prefix:=path.size()-war_path().size()
				if prefix>0: paths.append(path.slice(0,prefix+1))
	if scouting and not party.is_empty():
		var path:=towns[0].people[party[0]].path
		if not path.is_empty(): paths.append(path)
	for id in strategy.deployed:
		var p:=towns[0].people[id]
		if not p.path.is_empty(): paths.append(p.path)
	for road_path in paths:
		var previous:=Vector2i(road_path[0])
		for point in road_path:
			var c:=Vector2i(point)
			streets[c]=true
			streets[Vector2i(c.x,previous.y)]=true
			streets[Vector2i(previous.x,c.y)]=true
			previous=c

func _connect(a:int,b:int):
	if link_index(a,b)>=0: return
	var nav:=towns[a].nav
	var from:=towns[a].site.store
	var path:=nav.expedition(from,towns[b].site.store)
	if path.is_empty(): return
	for step in path:
		var c:=Vector2i(step)
		nav.clearings[c]=true
		nav.clearings[Vector2i(c.x,from.y)]=true
		nav.clearings[Vector2i(from.x,c.y)]=true
		from=c
	links.append(Vector2i(a,b))
	roads.append(path)
	uses.append(0)

static func founding_grain(t:Town) -> int:
	if t.eco.map.edits.ocean: return ISLAND_GRAIN
	# Only the kit must travel as grain. Free meals at home can come from
	# any of the three stores, excluding food already promised to a resident.
	var fresh:=t.pantry-t.held_meals+t.port.fish-t.port.held
	return KIT[0].y+maxi(0,maxi(6,t.living.size()/2)-fresh)

func colony_authorized(t:Town) -> bool:
	if t.number>=realms.seats.size() or t.living.size()<FOUND_POPULATION: return false
	var cap:=realms.crown_of(t.number)
	var king:=realms.king(t.number)
	if mode==WAR or strategy.at_war(cap) or king<0: return false
	var ruler:=t.people[king]
	if ruler.village!=cap or not ruler.alive or ruler.age<Town.Family.ADULT: return false
	var count:=0
	for p in t.living:
		if p.age>=Town.Family.ADULT and p.service.health>0:
			count+=1
			if count>=FOUND_POPULATION: return true
	return false

func _ready_to_found(t:Town) -> bool:
	if t.lodge<0 or t.completed<FOUND_BUILDINGS or not colony_authorized(t): return false
	var free:=t.trades._free(t)
	if free.x<FOUND_MATERIALS.x or free.y<FOUND_MATERIALS.y: return false
	# An explored island can start gathering while provisions are being
	# harvested. Actual grain and materials are checked again at embarkation.
	if t.eco.map.edits.ocean and t.port.ready() and t.port.surveys>0 and t.harvested>0: return true
	return t.grain-t.held_grain>=founding_grain(t)

# A household moves together. Defer the journey until infants can walk,
# pregnancies end and all members are free to leave.
func _household(t:Town,p:Town.Person) -> Array[int]:
	var group:Array[int]=[]
	if p.age<18 or p.age>52 or p.partner>=0 and p.partner<p.id: return group
	if t.promised==p.id: return group
	if has_office(t.number,p.id) or has_office(t.number,p.partner): return group
	var adults:=[p]
	if p.partner>=0: adults.append(t.people[p.partner])
	for adult:Town.Person in adults:
		if adult.service.unit or adult.service.alert or adult.booked or adult.due>0 or adult.age>56 or t.tick-adult.moved_at<8*YEAR: return []
		group.append(adult.id)
		for id in adult.children:
			var kid:=t.people[id]
			if not kid.alive or kid.age>=18 or id in group: continue
			if kid.service.alert or kid.booked or kid.age<3 or kid.village!=t.number or has_office(t.number,id): return []
			group.append(id)
	return group

func _pioneers(t:Town) -> Array[int]:
	var groups:Array[Array]=[]
	for p in t.living:
		var group:=_household(t,p)
		if not group.is_empty(): groups.append(group)
	groups.sort_custom(func(a,b):
		var x:=t.people[a[0]]
		var y:=t.people[b[0]]
		var ax:=x.age+(12 if x.partner<0 else 0)
		var ay:=y.age+(12 if y.partner<0 else 0)
		return ax<ay if ax!=ay else x.id<y.id)
	var result:Array[int]=[]
	var kids:Array[int]=[]
	var sexes:={}
	for group in groups:
		var adults:=1 if t.people[group[0]].partner<0 else 2
		if result.size()+kids.size()+group.size()+maxi(0,3-result.size()-adults)>6: continue
		for id in group:
			var p:=t.people[id]
			if p.age<18: kids.append(id)
			else:
				sexes[p.female]=true
				result.append(id)
		if result.size()>=3 and result.size()+kids.size()>=4 and sexes.size()==2:
			result.append_array(kids)
			return result
	return []

func by_river() -> bool:
	if origin<0 or origin>=towns.size(): return false
	var port:=towns[origin].port
	return port.job in [port.BARTER,port.COLONY]

func _plan(kind:int,a:int,b:int,group:Array[int]):
	started=towns[0].tick
	mode=kind
	origin=a
	dest=b
	leg=GATHER
	party=group
	for id in party: towns[0].people[id].booked=true
	if kind==FOUND: charter.begin(a)
	if kind==MOVE: towns[b].arrivals_due=party.size()

# Close the two sides of a trade together if the carrier dies on the road.
func interrupt_journey():
	var a:=towns[origin]
	if mode==TRADE and leg!=GATHER:
		var b:=towns[dest]
		if leg==OUT:
			_add(b,take.x,take.y)
			b.imports[give.x]=0
		a.imports[take.x]=0
	if mode==FOUND and leg==OUT:
		# A blocked landing must not claim the island forever. Discard the
		# two reserved lots if the outpost has no residents, roads or seat.
		var landing:=towns[dest]
		if by_river() and dest==towns.size()-1 and dest>=realms.seats.size() and landing.living.is_empty() and not links.any(func(edge): return edge.y==dest):
			for lot in landing.site.plots:
				for step in Town.Site.FOOTPRINT: a.nav.block(lot+step,false)
			towns.pop_back()
			a.trades.workshops.pop_back()
			changed(dest)
			protect_roads()
		else:
			landing.founded=a.tick
			if by_river(): landing.port.parent=origin
	for id in party:
		var p:=a.people[id]
		if p.task in [Town.EXPORT,Town.RETURNING,Town.MIGRATE,Town.SAIL] and p.cargo!=Town.EMPTY:
			_add(a,p.cargo,p.load_count)
			p.cargo=Town.EMPTY
			p.load_count=0
	_finish()

func _finish():
	if mode==MOVE: realms.court.finish_marriage(self,false)
	var t:=towns[origin]
	for id in party:
		var p:=t.people[id]
		p.booked=false
		if p.task>=Town.MEET:
			if p.travel>0.:
				t.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
				p.travel=0.
				p.current=t.point(p.cell)
			t._release(p)
	if mode==MOVE:
		var receiving:=towns[dest]
		receiving.arrivals_due=0
		# A cancelled move releases the beds reserved before any manual arrivals.
		if leg==GATHER: receiving.family.house(receiving)
	if leg==GATHER and by_river(): t.port._release(t)
	if mode==FOUND:
		charter.begin(-1)
		scouting=false
		surveyed=Town.Site.NONE
	party.clear()
	mode=IDLE
	leg=GATHER
	origin=-1
	dest=-1
	take=Vector2i.ZERO
	give=Vector2i.ZERO
	next_decision=t.tick+48

# An intercepted army marches only to the outside of the gate. Survivors
# retrace those very cells when withdrawing, even if the gate was breached.
func war_path() -> PackedVector2Array:
	var path:=route_path(road(origin,dest)).duplicate()
	if origin>dest: path.reverse()
	var w:=towns[dest].works
	if w.alarm>=0:
		var k:=path.find(Vector2(w.gates[w.alarm].cell))
		if k>=2: path=path.slice(0,k-1)
	return path

func _dispatch():
	var back:=leg==OUT
	leg=BACK if back else OUT
	var a:=dest if back else origin
	var b:=origin if back else dest
	if by_river():
		var t:=towns[origin]
		var land:=towns[dest]
		if back: t.port.turn()
		else: t.port.sail(t,land.port.berth(land,mode!=TRADE))
		return
	var index:=road(a,b)
	var path:=war_path() if mode==WAR else route_path(index).duplicate()
	if (back if mode==WAR else a>b): path.reverse()
	uses[index]+=party.size()
	for id in party:
		var p:=towns[0].people[id]
		p.path=path
		if mode==WAR and p.cell!=Vector2i(path[0]):
			var approach:=towns[a].nav.expedition(p.cell,Vector2i(path[0]))
			approach.append_array(path.slice(1))
			p.path=approach
		p.waypoint=1
		p.objective=Vector2i(path[-1])
		if mode==WAR: p.task=Town.WITHDRAW if back else Town.MARCH
		else: p.task=Town.MIGRATE if mode!=TRADE else (Town.RETURNING if back else Town.EXPORT)

	if mode==WAR: protect_roads()

func _settle():
	var a:=towns[origin]
	var b:=towns[dest]
	# An old save or a change of allegiance can invalidate the reservation.
	if mode==MOVE and party.size()>migration_room(origin,dest):
		if by_river() and leg==OUT: a.port._release(a)
		_finish()
		b.family.house(b)
		note("Mudanza cancelada · límite de población del reino")
		return
	if mode==FOUND:
		var voyage:=by_river()
		if voyage:
			a.port.deliver(a,b)
			if a.eco.map.channels.is_empty() and not a.nav.boardwalk.is_empty():
				for older in dest: _connect(older,dest)
				protect_roads()
			a.port.last="Fundación de "+Realms.place_name(dest)+(" por mar" if a.eco.map.channels.is_empty() else " por río")
		b.founded=a.tick
		b.seeds=Town.SEED_BAGS
		b.grain=KIT[0].y-b.seeds
		b.huts[0].delivered=Vector2i(KIT[1].y,KIT[2].y)
		settlers+=party.size()
		realms.sync(towns)
		realms.pledge(dest,origin)
		realms.set_species(dest,realms.species(origin))
		var via:=(" por mar" if a.eco.map.channels.is_empty() else " por río") if voyage else ""
		realms.record(a.family.clock,"Fundación de %s%s · Casa de %s · %d colonos"%[Realms.place_name(dest),via,Realms.place_name(origin),party.size()])
		next_found=a.tick+(4 if a.priority==Town.Policy.COLONY else 6)*YEAR
		note("%s y su grupo fundaron %s"%[a.people[party[0]].first_name,Realms.place_name(dest)])
	else:
		if by_river():
			a.port.deliver(a,b,false)
			a.port.last="Nuevos vecinos en "+Realms.place_name(dest)
			realms.record(a.family.clock,("Mudanza marítima a " if a.eco.map.channels.is_empty() else "Mudanza fluvial a ")+Realms.place_name(dest))
		realms.contact(origin,dest,a.family.clock,false)
		migrants+=party.size()
		var who:=a.people[party[0]].first_name+" se muda" if party.size()==1 else "%d se mudan"%party.size()
		note("%s de %s a %s"%[who,Realms.place_name(origin),Realms.place_name(dest)])
	next_move=a.tick+3*YEAR
	for id in party:
		var p:=a.people[id]
		p.cargo=Town.EMPTY
		p.load_count=0
		p.village=dest
		p.moved_at=a.tick
		p.home=b.living.size()%2
		if p.state_page: p.attach_state(null,-1)
		a.state_dirty=true
		b.state_dirty=true
		a.living.erase(p)
		b.living.append(p)
		a.emigrants+=1
		b.immigrants+=1
	changed(origin)
	changed(dest)
	b.living.sort_custom(func(x,y): return x.id<y.id)
	if mode==MOVE: realms.court.finish_marriage(self,true)
	# The old house stays in its village. Relatives remaining there get priority.
	for i in a.huts.size():
		var h:=a.huts[i]
		if h.owner not in party: continue
		var heirs:=a.trades._heirs(a,a.people[h.owner])
		h.owner=a.trades._successor(a,heirs,i,-1)
		if h.owner<0: a.trades.grant(a,i)
	a.family.record(a,"%d salieron hacia %s"%[party.size(),Realms.place_name(dest)])
	b.family.record(b,"%d llegaron de %s"%[party.size(),Realms.place_name(origin)])
	_finish()
	a.family.house(a)
	if b.completed>=2: b.family.house(b)

func automatic_count() -> int:
	var n:=0
	for t in towns:
		if not t.pioneer: n+=1
	return n

func _settlement(t:Town,site:Town.Site) -> Town:
	var b:=Town.new(t.eco,site)
	register(b)
	b.tick=t.tick
	b.family.clock=t.family.clock
	b.family.rng.seed=t.eco.map.world_seed+86491+b.number*317
	b.rng.seed=t.eco.map.world_seed+1729+b.number*713
	return b

func found_here(site:Town.Site,world_tick:=0) -> Town:
	var b:Town
	if towns.is_empty():
		b=Town.new(site.eco,site)
		register(b)
		b.tick=world_tick
		b.family.clock=world_tick
		b.family.rng.seed=site.eco.map.world_seed+86491
	else:
		b=_settlement(towns[0],site)
	b.pioneer=true
	b.founded=b.tick
	b.specialty=Town.GRAIN
	for older in b.number: _connect(older,b.number)
	protect_roads()
	return b

func _launch(site:Town.Site):
	var t:=towns[origin]
	var b:=_settlement(t,site)
	dest=b.number
	# The first valley supplies grain. A new orchard and a timber or stone
	# producer complement it, depending on the third site's local resources.
	towns[0].specialty=Town.GRAIN
	b.specialty=Town.FRUIT
	if b.number>=2:
		var ore:=0
		for c in t.eco.stones:
			if c.distance_squared_to(site.store)<225: ore+=t.eco.stone_yield(c)
		b.specialty=Town.STONE if ore>=32 else Town.WOOD
	# Do not register roads from a pier to a proposed settlement until
	# its passengers actually arrive. The player may close the landing.
	if not by_river() or not t.eco.map.channels.is_empty():
		for older in dest: _connect(older,dest)
	protect_roads()
	for i in KIT.size():
		var p:=t.people[party[i]]
		p.cargo=KIT[i].x
		p.load_count=KIT[i].y
		_add(t,p.cargo,-p.load_count)
	charter.begin(-1)
	var kind:=("Expedición marítima" if t.eco.map.channels.is_empty() else "Expedición fluvial") if by_river() else "Expedición"
	note(kind+" de %s hacia %s"%[Realms.place_name(origin),Realms.place_name(dest)])
	_dispatch()

func _reinforce() -> bool:
	# Founding by boat can leave an isolated community without a road. Once
	# its founders grow old, send a willing household to the original landing.
	for b in towns:
		if b.port.parent<0 or b.living.size()>=3 or b.completed<2: continue
		var a:=towns[b.port.parent]
		if not a.port.ready() or a.living.size()<11 or campaign.hostile(realms,a.number,b.number): continue
		if not a.port.navigable(a,b.port.berth(b,true)): continue
		var room:=mini(b.family.beds(b)-b.family.expected(b),migration_room(a.number,b.number))
		if room<1 or b.family._free_food(b)<5: continue
		for p in a.living:
			var group:=_household(a,p)
			if group.is_empty() or group.size()>mini(6,room): continue
			if not a.port.reserve(a,a.port.COLONY,group): continue
			_plan(MOVE,a.number,b.number,group)
			return true
	return false

# Relieve the largest population imbalance first. A convoy is made up of
# whole households. Dormant provinces can receive settlers without a lodge.
func _resettle() -> bool:
	var links_by_need:=[]
	for a in towns:
		var count:=a.living.size()
		if count<40 or a.completed<2 or a.number>=realms.seats.size() or not strategy.siege(a.number).is_empty(): continue
		for b in towns:
			if a==b or b.number>=realms.seats.size() or b.completed<2: continue
			if realms.seats[a.number].capital!=realms.seats[b.number].capital: continue
			if road(a.number,b.number)<0 or not strategy.siege(b.number).is_empty(): continue
			var gap:=count-b.living.size()
			if gap<maxi(16,count/4): continue
			links_by_need.append([gap,a,b])
	links_by_need.sort_custom(func(x,y): return x[0]>y[0])
	for link in links_by_need:
		var a:Town=link[1]
		var b:Town=link[2]
		var target:=ceili(link[0]*.18)
		var group:Array[int]=[]
		for p in a.living:
			if p.age<18 or p.age>=60 or (p.partner>=0 and p.partner<p.id): continue
			var family:Array[int]=[p.id]
			if p.partner>=0: family.append(p.partner)
			for adult in family.duplicate():
				for id in a.people[adult].children:
					var child:=a.people[id]
					if child.alive and child.age<18 and child.village==a.number and id not in family: family.append(id)
			if group.size()+family.size()>link[0]/2: continue
			var ready:=true
			for id in family:
				var person:=a.people[id]
				if has_office(a.number,id) or id==a.promised or person.village!=a.number or person.service.alert or person.service.joined>=0 or person.due or person.booked or person.cargo or person.peer>=0 or a.tick-person.moved_at<2*YEAR:
					ready=false
					break
			if not ready: continue
			group.append_array(family)
			if group.size()>=target: break
		if group.is_empty(): continue
		for id in group:
			var p:=a.people[id]
			Town.Army.interrupt(a,p)
			a.tech.release(a,id)
			p.service.unit=Town.Army.CIVIL
			p.service.army=-1
		changed(a.number)
		_plan(MOVE,a.number,b.number,group)
		b.family.house(b)
		note("Mudanza imperial · %d vecinos hacia %s"%[group.size(),Realms.place_name(b.number)])
		return true
	return false

func _migration() -> bool:
	if _reinforce(): return true
	# Reuse each crown's count across all routes in this decision only.
	var rooms:={}
	var best:=0.
	var group:Array[int]=[]
	var start:=-1
	var end:=-1
	for a in towns:
		if a.living.size()<11 or a.lodge<0: continue
		for b in towns:
			if b==a or b.completed<2 or road(a.number,b.number)<0: continue
			if campaign.hostile(realms,a.number,b.number): continue
			var room:=mini(b.family.beds(b)-b.family.expected(b),migration_room(a.number,b.number,rooms))
			var food:=b.family._free_food(b)
			if room<=0 or food<maxi(5,b.living.size()/2): continue
			var pressure:=a.living.size()-b.living.size()
			if pressure<4 and a.family.expected(a)<a.family.beds(a)-1: continue
			var staffed:={}
			for worker in b.living:
				if worker.age>=18: staffed[worker.trade]=true
			for p in a.living:
				var candidates:=_household(a,p)
				if candidates.is_empty() or candidates.size()>6 or candidates.size()>room or pressure<candidates.size()*2: continue
				var score:=pressure+room*.6+food*.08-p.age*.05
				if p.trade>=0 and not staffed.has(p.trade): score+=6.
				if p.partner<0 and b.family._partner(b,p)>=0: score+=8.
				if score<=best: continue
				best=score
				start=a.number
				end=b.number
				group=candidates
	if start<0: return false
	_plan(MOVE,start,end,group)
	return true

func _add(t:Town,good:int,amount:int):
	# A young settlement may need to import stone before it has a depot.
	# Its last worksite is the reserved destination until the delivery.
	if t.depot<0 and amount>0 and good in [Town.WOOD,Town.STONE]:
		var h:=t.huts.back() as Town.Hut
		if good==Town.WOOD: h.delivered.x+=amount
		else: h.delivered.y+=amount
		h.deliveries+=1
		return
	match good:
		Town.GRAIN: t.grain+=amount
		Town.FRUIT: t.pantry+=amount
		Town.WOOD: t.stock.x+=amount
		Town.STONE: t.stock.y+=amount

func _available(t:Town,good:int) -> int:
	match good:
		Town.GRAIN: return t.grain-t.held_grain
		Town.FRUIT: return t.pantry-t.held_meals
		Town.WOOD: return t.trades._free(t).x
		Town.STONE: return t.trades._free(t).y
	return 0

func _space(t:Town,good:int) -> int:
	if good==Town.FRUIT: return 12-t.pantry-t.incoming(good,-1)
	if good==Town.GRAIN:
		if t.granary<0: return 0
		var space:=t.grain_capacity()-t.grain
		for p in t.living:
			if p.task==Town.REAP: space-=t.fields[p.plot].output-1
			elif p.cargo==Town.GRAIN and p.task<Town.MEET: space-=p.load_count-1
		return space
	if t.depot<0:
		if t.completed<2 or t.completed==t.huts.size() or t.tick-t.founded<8*YEAR: return 0
		var h:=t.huts.back() as Town.Hut
		var need:=h.total()-h.delivered
		return (need.x if good==Town.WOOD else need.y)-t.incoming(good,t.huts.size()-1)
	var capacity:=Town.DEPOT_LIMIT-t.stock
	return (capacity.x if good==Town.WOOD else capacity.y)-t.incoming(good,t.depot)

# Find complementary shortages. Do not resell a neighbour's main product
# back to them. Outgoing cargo never includes a meal or a builder's claim.
func _offer(a:Town,b:Town,except:int=0) -> Vector2i:
	var best:=0.
	var stack:=Vector2i.ZERO
	for good:int in [Town.GRAIN,Town.FRUIT,Town.WOOD,Town.STONE]:
		if good==except or (b.specialty==good and b.depot>=0): continue
		var keep:int=[0,3,14,7,12][good]
		var want:int=[0,6,18,10,26][good]
		var available:=_available(a,good)-keep
		var shortage:=want-_available(b,good)
		if a.specialty!=good:
			if good in [Town.GRAIN,Town.FRUIT]:
				if a.depot>=0 or a.tick-a.founded<8*YEAR: continue
			elif b.depot>=0:
				if shortage<5: continue
				available-=3
		var amount:=mini(4,mini(available,mini(shortage,_space(b,good))))
		if amount<2: continue
		var score:=float(shortage)/want+amount*.15
		if score>best:
			stack=Vector2i(good,amount)
			best=score
	return stack

func _merchant(t:Town) -> int:
	var chosen:=-1
	var best:=-INF
	for p in t.living:
		if p.service.unit or p.service.alert or p.booked or p.age<18 or p.age>=60 or p.due>0 or p.energy<.45 or p.appetite>.48 or p.thirst>.54: continue
		var score:=p.skill[Town.Trades.HAUL]*.4+p.energy*7.-p.cell.distance_to(t.site.store)
		if p.trade==Town.Trades.HAUL: score+=40.
		if score>best:
			chosen=p.id
			best=score
	return chosen

func _barter() -> bool:
	# Alternate preferential rounds and open rounds to keep new markets accessible.
	var selected:=Vector2i(-1,-1)
	var trader:=-1
	var best:=-2
	var waterways:=false
	var pairs:=realms.ties.keys()
	for i in pairs.size():
		var pair:Vector2i=pairs[(swaps+i)%pairs.size()]
		var a:=towns[pair.x]
		var b:=towns[pair.y]
		if not a.port.connects(a,b) and b.port.connects(b,a):
			a=towns[pair.y]
			b=towns[pair.x]
		var water:=a.port.connects(a,b)
		if not water and road(pair.x,pair.y)<0: continue
		if a.granary<0 or b.completed<2 or a.living.is_empty() or b.living.is_empty(): continue
		if b.granary<0 and b.tick-b.founded<8*YEAR: continue
		if campaign.hostile(realms,pair.x,pair.y): continue
		if not a.damage.available(Town.Damage.HOUSE,a.depot) or not b.damage.available(Town.Damage.HOUSE,b.depot): continue
		var goods:=_offer(a,b)
		if goods.y==0 or _offer(b,a,goods.x).y==0: continue
		var id:=_merchant(a)
		if id<0: continue
		var rank:=realms.priority(pair) if swaps%2==0 else 0
		if realms.court.trades(pair) or a.priority==Town.Policy.TRADE or b.priority==Town.Policy.TRADE: rank+=2
		if water: rank+=1
		if rank>best:
			best=rank
			waterways=water
			selected=Vector2i(a.number,b.number)
			trader=id
	if trader<0: return false
	if waterways:
		var a:=towns[selected.x]
		a.port.reserve(a,a.port.BARTER,[trader])
	_plan(TRADE,selected.x,selected.y,[trader])
	return true

func _load():
	var a:=towns[origin]
	var b:=towns[dest]
	give=_offer(a,b)
	take=_offer(b,a,give.x)
	if give.y<2 or take.y<2:
		_finish()
		return
	var p:=a.people[party[0]]
	# Only cargo on the road is on the person's inventory. The return load
	# waits in escrow at b until the trader arrives. Both stores reserve space.
	_add(a,give.x,-give.y)
	_add(b,take.x,-take.y)
	b.imports[give.x]=give.y
	a.imports[take.x]=take.y
	p.cargo=give.x
	p.load_count=give.y
	_dispatch()

func _exchange():
	var a:=towns[origin]
	var b:=towns[dest]
	var p:=a.people[party[0]]
	var receiver:=b if leg==OUT else a
	_add(receiver,p.cargo,p.load_count)
	receiver.imports[p.cargo]=0
	exchanged[p.cargo]+=p.load_count
	if leg==OUT:
		p.cargo=take.x
		p.load_count=take.y
		_dispatch()
		return
	if by_river():
		a.port.deliver(a,b)
		realms.record(a.family.clock,"Trueque fluvial · %s y %s"%[Realms.place_name(origin),Realms.place_name(dest)])
	p.cargo=Town.EMPTY
	p.load_count=0
	p.trips+=1
	a.trades.learn(a,p,Town.Trades.HAUL,6)
	swaps+=1
	realms.contact(origin,dest,a.family.clock,true)
	note("%s ↔ %s · %d %s por %d %s"%[Realms.place_name(origin),Realms.place_name(dest),give.y,Town.GOODS[give.x],take.y,Town.GOODS[take.x]])
	_finish()

# During survey the only booked resident is a scout. A shortlist is a
# hypothesis. Only sites inspected on foot can become a land settlement.
func _explore(a:Town):
	var p:=a.people[party[0]]
	if not p.alive or p.service.alert or a.tick-started>4*YEAR:
		_finish()
		return
	if charter.cursor<Charter.SIDE*Charter.SIDE:
		charter.scan(towns)
		return
	if p.task!=Town.MEET or p.walking(): return
	if surveyed==Town.Site.NONE:
		if charter.attempt>=charter.shortlist.size():
			_finish()
			return
		var candidate:=charter.shortlist[charter.attempt]
		charter.attempt+=1
		var target:=candidate+Town.Site.DOOR
		if territory.at(target)>=0 or not charter._lot(a,candidate): return
		if not a._plan(p,Town.MEET,target,0): return
		surveyed=target
		protect_roads(false)
		return
	if p.cell!=surveyed:
		surveyed=Town.Site.NONE
		return
	var report:=charter.report(a,self,surveyed)
	realms.record(a.family.clock,Realms.place_name(origin)+" · "+p.first_name+" explora "+report)
	note("Exploración · "+report)
	var nearby:Array[Vector2i]=[]
	var scores:=PackedFloat32Array()
	for j in charter.shortlist.size():
		var lot:=charter.shortlist[j]
		if lot.distance_squared_to(surveyed)>100 or territory.at(lot)>=0: continue
		if not charter.vacant(self,lot): continue
		nearby.append(lot)
		scores.append(charter.scores[j])
	p.booked=false
	a._release(p)
	a._plan(p,Town.ROAM,a.site.store,1)
	party.clear()
	scouting=false
	var group:=_pioneers(a)
	if group.is_empty() or nearby.is_empty():
		_finish()
		return
	charter.shortlist=nearby
	charter.scores=scores
	charter.attempt=0
	party=group
	for id in party: a.people[id].booked=true
	started=a.tick

func _progress():
	var a:=towns[origin]
	if leg==GATHER:
		if scouting:
			_explore(a)
			return
		if a.tick-started>1200:
			_finish()
			return
		if mode==FOUND and charter.cursor<Charter.SIDE*Charter.SIDE: charter.scan(towns)
		if mode==FOUND and charter.cursor>=Charter.SIDE*Charter.SIDE and charter.shortlist.is_empty():
			_finish()
			return
		if by_river() and not a.port.gathered(a): return
		for id in party:
			var p:=a.people[id]
			if p.task!=Town.MEET or p.walking(): return
			if mode==FOUND and not by_river() and p.cell!=a.site.store:
				a._plan(p,Town.MEET,a.site.store,0)
				return
		if mode==FOUND:
			# The survey and gathering can outlive a king or a treaty.
			# Recheck at embarkation, before spending the kit or reserving a site.
			if not colony_authorized(a):
				_finish()
				return
			var stock:=a.trades._free(a)
			if stock.x<KIT[1].y or stock.y<KIT[2].y or a.grain-a.held_grain<KIT[0].y+2 or not strategy.siege(origin).is_empty(): return
			if charter.attempt<charter.shortlist.size() and not charter.vacant(self,charter.shortlist[charter.attempt]):
				charter.attempt+=1
				return
			var site:=charter.scan(towns)
			if site: _launch(site)
			elif charter.source<0: _finish()
		elif mode==TRADE: _load()
		elif mode==WAR: campaign.launch(self)
		else: _dispatch()
		return
	if by_river() and not a.port._at_sea(a): return
	for id in party:
		if a.people[id].walking(): return
	if mode==WAR: campaign.clash(self)
	elif mode==TRADE: _exchange()
	else: _settle()

# Count each physical unit once, including unplanted bags, loads in transit
# and the payment held at the far market before the outbound delivery.
func balanced() -> bool:
	if towns.is_empty(): return true
	var eco:=towns[0].eco
	var delta:=[0,-eco.foraged,-eco.logged,-eco.quarried,0 if towns[0].pioneer else -Town.SEED_BAGS]
	if mode==TRADE and leg==OUT: delta[take.x]+=take.y
	for t in towns:
		delta[Town.FRUIT]+=t.pantry+t.meals-t.grain_meals-t.port.eaten
		delta[Town.GRAIN]+=t.grain+t.grain_meals+t.mill.flour+t.mill.bread+t.seeds+t.sown-t.harvested
		var materials:=t.stock+Town.Trades.TOOL_COST*t.trades.tools.size()+t.tech.materials()+t.culture.materials()+t.crossing.materials()+t.port.materials()+t.wards.materials()+t.mill.materials()+t.works.materials()+t.damage.spent
		for h in t.huts: materials+=h.delivered
		delta[Town.WOOD]+=materials.x
		delta[Town.STONE]+=materials.y
		for p in t.living:
			if p.cargo==Town.SEED: delta[Town.GRAIN]+=p.load_count
			elif p.cargo in [Town.FRUIT,Town.GRAIN,Town.STONE,Town.WOOD]: delta[p.cargo]+=p.load_count
	return delta==[0,0,0,0,0] and fishery.balanced(towns)

func advance():
	if mode==WAR and leg==OUT: Town.Evac.update(self)
	if towns[0].nav.streets.is_empty() and towns[0].eco.map.version>1: protect_roads()
	for t in towns:
		var calendar:Town.Family.Calendar
		if t.eco.map.version>1:
			t.guard.prepare(t,self)
			t.prepare_state()
			if t.state:
				calendar=Town.Family.Calendar.new([],t.family.clock+1)
			elif t.living.size()>=1600 and OS.get_processor_count()>=4:
				var bounds:=t.nav.area if Town.Motion.available and Town.Motion.has_population else Rect2i()
				calendar=Town.Family.Calendar.new(t.living,t.family.clock+1,bounds)
			t.wards.prepare(t,self,calendar)
		if t.living.is_empty() and not t.people.is_empty() and t.eco.map.version>1: t.family.clock+=1
		t.advance(calendar)
	var t:=towns[0]
	if t.eco.map.version==1 or t.people.is_empty(): return
	for village in towns:
		village.port.advance(village,self)
		village.crossing.build_seaway(village,self)
		village.wards.develop(village,self)
		village.mill.develop(village)
		village.works.develop(village,self)
	_decide(t)
	if not realms.court.active and mode!=WAR: realms.court.start(self)
	if mode==WAR: realms.sync(towns)
	else: realms.advance(towns,campaign.truce)
	campaign.sync(realms)
	campaign.active=true
	sovereignty.reconcile(self)
	if mode!=WAR: realms.court.advance(self)
	campaign.yearly(self)
	if mode!=WAR:
		strategy.review(self)
		strategy.advance(self)
	else:
		for village in towns: village.damage.advance(village,village.number==dest)
	while _flags.size()<realms.seats.size(): _flags.append(-1)
	for village in towns:
		if village.number>=realms.seats.size(): continue
		village.guard.enforce(village,self)
		var flag:int=realms.seats[village.number].capital
		if _flags[village.number]==flag: continue
		_flags[village.number]=flag
		for resident in village.living:
			if resident.service.unit and resident.service.army!=flag: resident.service.army=flag
	if t.family.clock%YEAR==0:
		fishery.renew()
		for village in towns:
			village.tech.research(village,realms)
			village.culture.advance(village,self)
			village.crossing.advance(village,self)
			village.wards.protect(village)
	territory.advance(self)
	heraldry.sync(self)

func _decide(t:Town):
	if mode!=IDLE:
		_progress()
		return
	if t.tick<next_decision: return
	next_decision=t.tick+60
	if towns.size()>1 and _resettle(): return
	if t.tick>=next_found and automatic_count()<LIMIT:
		for offset in towns.size():
			var a:=towns[(offset+t.tick/YEAR)%towns.size()]
			if not _ready_to_found(a) or not strategy.siege(a.number).is_empty(): continue
			var group:=_pioneers(a)
			if group.is_empty(): continue
			var sea:=a.eco.map.channels.is_empty()
			var water:=a.port.ready() and (a.port.surveys>0 if sea else a.port.reach.y-a.port.reach.x>=FOUND_REACH)
			if water: water=a.port.reserve(a,a.port.COLONY,group)
			if not water:
				# A marine expedition waiting for a pilot must not turn into a
				# costly overland search on the same island.
				if a.eco.map.edits.ocean and (a.port.built>0 or a.grain-a.held_grain<founding_grain(a)): continue
				scouting=true
				group.resize(1)
			_plan(FOUND,a.number,-1,group)
			next_found=t.tick+(YEAR/2 if a.priority in [Town.Policy.EXPLORE,Town.Policy.COLONY] else YEAR)
			return
	if towns.size()<2: return
	if t.tick>=next_move and _migration(): return
	_barter()
