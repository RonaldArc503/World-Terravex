extends RefCounted
const Town=preload("res://simulation/settlement.gd")

const Site=preload("res://world/settlement_site.gd")
const NONE=Site.NONE
const WELL:=Vector2i(3,3)
const YARD:=Vector2i(6,2)
const TOWER:=Vector2i(8,4)
const FIELDS:=[&"wells",&"yard",&"towers",&"draws",&"irrigated",&"drills",&"volleys"]
const RING:=[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1)]
var wells:Array[Vector2i]=[]
var yard:=NONE
var towers:Array[Vector2i]=[]
var draws:=0
var irrigated:=0
var drills:=0
var volleys:=0
# Rebuilt from current travel orders. These are hints, never hard locks.
var arrivals:Dictionary[Vector2i,int]={}
var soldiers:=PackedInt32Array()
var practice:=0
var native_censuses:=0
var native_pages:=0
var native_strolls:=0
var native_meals:=0
var native_waters:=0
static var has_sites:=ClassDB.class_exists(&"AmberMotion") and ClassDB.class_has_method(&"AmberMotion",&"sites")
enum { STROLL, MEAL, WATER }
const SITE_FALLBACK:=-2
var _census_grid:=PackedFloat64Array()
var _grid_start:=0

func materials() -> Vector2i:
	return WELL*wells.size()+TOWER*towers.size()+(YARD if yard!=NONE else Vector2i.ZERO)

func prepare(t:Town,net,calendar:Town.Family.Calendar=null):
	arrivals.clear()
	practice=0
	soldiers.clear()
	if net.mode==net.WAR:
		if t.number==net.origin: soldiers=PackedInt32Array(net.party)
		elif t.number==net.dest: soldiers=net.campaign.defenders.duplicate()
	var recovery_slot:=posmod(-t.tick,30)
	_grid_start=0
	t._prepared_tick=-1
	if t.state and calendar and calendar.parts.is_empty():
		var result:=t.state.census(t.family.clock+1,recovery_slot,t.nav.area)
		if not result.is_empty():
			_apply(t,result,int(result[0]),calendar)
			native_pages+=1
			return
		# A journey beyond this grid requires the sparse arrival map.
		# Preserve the ordered family queue even on that fallback.
		for person in t.living:
			if person.due==t.family.clock+1 or person.birthday==t.family.clock+1 or person.birthday<0 or person.age>=person.lifespan:
				calendar.ordered.append(person)
	elif Town.Motion.available and Town.Motion.has_population and t.living.size()>=Town.Motion.MIN_RESIDENTS and _census(t,recovery_slot,calendar): return
	for p:Town.Person in t.living:
		if p.task==Town.TRAIN: practice+=1
		if p.waypoint<p.path.size():
			var target:=p.objective
			arrivals[target]=arrivals.get(target,0)+1
		if p.id%30==recovery_slot: _recover(t,p)

func _recover(t:Town,p:Town.Person):
	var s:=p.service
	if s.alert==Town.Army.CALM and p.appetite<Town.Family.Rules.HUNGER_THRESHOLD:
		if s.unit and s.health>=55-Town.Family.Rules.RECOVERY and s.health<55: t.guard.changed(t.number)
		s.health=mini(100,s.health+Town.Family.Rules.RECOVERY)
		if s.morale<90: s.morale=mini(90,s.morale+2)

# Initial arrivals are a dense grid. New orders still enter the sparse
# arrivals map immediately, so later residents see earlier reservations.
func _census(t:Town,recovery_slot:int,calendar:Town.Family.Calendar) -> bool:
	var rect:=t.nav.area
	var cells:=rect.get_area()
	if cells<=0 or cells>262144: return false
	var data:=PackedFloat64Array([cells,recovery_slot,0,0])
	if calendar:
		calendar.join()
		for part in calendar.parts: data.append_array(part.records)
	else:
		var part:=Town.Family.Calendar.Chunk.new()
		Town.Family.Calendar.snapshot(t.living,0,t.living.size(),rect,-1,part)
		data.append_array(part.records)
	var j:=data.size()
	if j!=4+3*t.living.size(): return false
	var result:PackedFloat64Array=ClassDB.class_call_static(Town.Motion.CLASS,&"census",data)
	if result.size()!=j+cells or result[0]!=-1.: return false
	_apply(t,result,j)
	return true

func _apply(t:Town,result:PackedFloat64Array,j:int,calendar:Town.Family.Calendar=null):
	_census_grid=result
	_grid_start=j
	practice=int(result[3])
	t._carriers.clear()
	for i in range(4,4+int(result[2])):
		var event:=int(result[i])
		var p:=t.living[event>>(3 if calendar else 2)]
		if calendar and event&4: calendar.ordered.append(p)
		if event&1: t._carriers.append(p)
		if event&2: _recover(t,p)
	t._pending_births=int(result[1])
	t._prepared_tick=t.tick+1
	native_censuses+=1

func reserve(c:Vector2i):
	arrivals[c]=arrivals.get(c,0)+1

func _busy(t:Town,c:Vector2i) -> int:
	var i:=t.nav.index(c)
	return t.nav.occupied[i]+arrivals.get(c,0)+(int(_census_grid[_grid_start+i]) if _grid_start else 0)

func _reachable(t:Town,c:Vector2i) -> bool:
	return t.nav.walkable(c) and t.nav.regions[t.nav.index(c)]==t.nav.regions[t.nav.index(t.site.store)]

func _neighbour(t:Town,c:Vector2i,seed_id:int) -> Vector2i:
	var best:=NONE
	var least:=999999
	for j in 8:
		var v:Vector2i=c+RING[(seed_id+j)%8]
		if not _reachable(t,v): continue
		var cost:=_busy(t,v)
		if cost>=least: continue
		best=v
		least=cost
		if cost==0: break
	return best

# Only the small request is assembled here. The extension reads the live
# lists without retaining them or mutating the town's occupancy/reservations.
func _site(t:Town,p:Town.Person,kind:int,focus:Vector2i,field:=NONE) -> int:
	var nav:=t.nav
	var rect:=nav.area
	var store:=t.site.store
	var request:=PackedInt32Array([kind,rect.position.x,rect.position.y,rect.size.x,rect.size.y,
		_grid_start,store.x,store.y,p.cell.x,p.cell.y,p.id%8,focus.x,focus.y,field.x,field.y])
	if kind==WATER:
		for i in wells.size():
			var c:=wells[i]
			if c==focus or not t.damage.available(Town.Damage.WELL,i): continue
			request.append(c.x)
			request.append(c.y)
	return ClassDB.class_call_static(Town.Motion.CLASS,&"sites",
		[request,nav.regions,nav.costs,nav.occupied,_census_grid,nav.obstacles,arrivals,t.rng])

func _cell(t:Town,index:int) -> Vector2i:
	var area:=t.nav.area
	return area.position+Vector2i(index%area.size.x,index/area.size.x)

func water(t:Town,p:Town.Person,field:=NONE) -> Vector2i:
	var best:Vector2i=t.site.water
	if wells.is_empty(): return best
	if _grid_start and has_sites and Town.Motion.available:
		var cell:=_site(t,p,WATER,best,field)
		if cell>=0:
			native_waters+=1
			return _cell(t,cell)
	var score:=INF
	for i in range(-1,wells.size()):
		var c:=t.site.water if i<0 else wells[i]
		if c!=t.site.water and not t.damage.available(Town.Damage.WELL,i): continue
		var v:=c if c==t.site.water else _neighbour(t,c,p.id)
		if v==NONE: continue
		var cost:float=p.cell.distance_to(v)+5.*_busy(t,v)
		if field!=NONE: cost+=field.distance_to(v)
		if cost<score:
			score=cost
			best=v
	return best

func meal(t,p,store:Vector2i) -> Vector2i:
	if t.living.size()<16: return store
	# Eat a reserved ration near the household or a neighbourhood table.
	var focus:Vector2i=t.huts[p.home].door if p.home>=0 else t.huts[p.id%t.huts.size()].door
	if _grid_start and has_sites and Town.Motion.available:
		var cell:=_site(t,p,MEAL,focus)
		if cell!=SITE_FALLBACK:
			native_meals+=1
			return _cell(t,cell) if cell>=0 else store
	var v:=_neighbour(t,focus,p.id)
	return v if v!=NONE else store

func stroll(t:Town,p:Town.Person) -> bool:
	var home:int=p.home if p.home>=0 else p.id%t.huts.size()
	var anchor:Vector2i=t.huts[home].door
	var n:int=p.id+t.tick/80
	if not t.fields.is_empty() and n%3==0: anchor=t.fields[n%t.fields.size()].gate
	elif p.age>=18 and n%3==1: anchor=t.huts[(n/3)%t.huts.size()].door
	if _grid_start and has_sites and Town.Motion.available:
		var cell:=_site(t,p,STROLL,anchor)
		if cell!=SITE_FALLBACK:
			native_strolls+=1
			if cell<0: return false
			return t._plan(p,t.ROAM,_cell(t,cell),t.rng.randi_range(28,76))
	var best:=NONE
	var least:=INF
	var nav:=t.nav
	var store:=t.site.store
	var region:=nav.regions[nav.index(store)]
	var rng:=t.rng
	var origin_cell:=p.cell
	for j in 12:
		var c:=anchor+Vector2i(rng.randi_range(-6,6),rng.randi_range(-6,6))
		if not nav.area.has_point(c): continue
		var i:=nav.index(c)
		if nav.regions[i]!=region or nav.costs[i]<=0. or nav.obstacles.has(c): continue
		var busy:int=nav.occupied[i]+arrivals.get(c,0)+(int(_census_grid[_grid_start+i]) if _grid_start else 0)
		var cost:float=12*busy+.08*origin_cell.distance_to(c)+maxf(0.,6.-c.distance_to(store))
		if cost<least:
			best=c
			least=cost
	if best==NONE: return false
	return t._plan(p,t.ROAM,best,t.rng.randi_range(28,76))

func post(index:int) -> Vector2i:
	return yard+Vector2i((index%3-1)*2,1-index/3*2)

func muster(t,id:int) -> Vector2i:
	var i:=soldiers.find(id)
	if i>=0 and t.works.alarm>=0:
		var g:Dictionary=t.works.gates[t.works.alarm]
		var at:Vector2i=g.cell-g.face*(1+i/3)+t.works.side(g)*(i%3-1)
		return at if _reachable(t,at) else g.cell
	return post(i%6) if i>=0 and yard!=NONE else t.site.store

func train(t,p) -> bool:
	if not t.damage.available(t.Damage.BARRACKS) or not p.service.unit or yard==NONE or not soldiers.is_empty() or practice>=3: return false
	if p.age<18 or p.age>=58 or p.due>0 or p.energy<.5 or p.thirst>.45 or p.appetite>.42: return false
	if t.living.size()<10 or t.completed<t.huts.size() and t.living.size()<20: return false
	for i in 3:
		var c:=post(i)
		if _busy(t,c)>0: continue
		if t._plan(p,t.TRAIN,c,100):
			p.booked=true
			practice+=1
			return true
	return false

func _yard_site(t) -> Vector2i:
	var center:Vector2i=t.site.store
	var best:=NONE
	var score:=INF
	for y in range(-16,17,2):
		for x in range(-16,17,2):
			var c:=center+Vector2i(x,y)
			var d:=c.distance_to(center)
			var cost:=absf(10.-d)
			if cost>=score or not _reachable(t,c): continue
			if not t.nav.layout.fits(c-Vector2i(2,1),Vector2i(5,3)): continue
			var ok:=true
			for j in range(-1,2):
				for i in range(-2,3):
					var cell:=c+Vector2i(i,j)
					if not _reachable(t,cell) or t.nav.streets.has(cell) or absf(t.point(c).y-t.point(cell).y)>.45:
						ok=false
						break
				if not ok: break
			if ok:
				best=c
				score=cost
	return best

func protect(t):
	var roads:Dictionary=t.nav.streets
	roads[t.site.water]=true
	if t.culture.dock!=t.Site.NONE: roads[t.culture.dock]=true
	roads[t.site.store]=true
	for h in t.huts: roads[h.door]=true
	for f in t.fields: roads[f.gate]=true
	if t.crossing.span!=Vector2i.ZERO:
		for x in range(t.crossing.span.x,t.crossing.span.y+1): roads[Vector2i(x,t.crossing.row)]=true
	if t.crossing.seaway:
		for c in t.crossing.seaway.line: roads[c]=true
	if yard!=NONE:
		for j in range(-1,2):
			for i in range(-2,3):
				var cell:=yard+Vector2i(i,j)
				roads[cell]=true
				t.nav.clearings[cell]=true

func _edge(t,for_water:bool) -> Vector2i:
	var best:Vector2i=t.site.store
	var top:=-INF
	var pool:Array[Vector2i]=[]
	for h in t.huts: pool.append(h.door)
	for f in t.fields: pool.append(f.gate)
	for c in pool:
		var score:float=c.distance_to(t.site.water if for_water else t.site.store)
		for v in wells if for_water else towers: score=minf(score,c.distance_to(v))
		if score>top:
			top=score
			best=c
	return best

func develop(t,net):
	if t.depot<0 or t.living.size()<6 or t.tick%180!=0: return
	var free:Vector2i=t.trades._free(t)
	var scarcity:bool=t.family.expected(t)>t.family.beds(t)
	var keep:=Vector2i(4,2) if scarcity else Vector2i(3,1)
	var cost:=WELL
	var target:=maxi(1,ceili(t.living.size()/20.))
	var title:=""
	if wells.size()<target and (wells.is_empty() or yard!=NONE or not t.tech.known(t.tech.FLINT)):
		if free.x<keep.x+cost.x or free.y<keep.y+cost.y: return
		var cell:Vector2i=t.culture._site(t,net,_edge(t,true),wells)
		if cell==NONE: return
		wells.append(cell)
		title="Pozo %d"%wells.size()
	elif t.lodge>=0 and yard==NONE and t.tech.known(t.tech.FLINT):
		cost=YARD
		if free.x<keep.x+cost.x or free.y<keep.y+cost.y: return
		yard=_yard_site(t)
		if yard==NONE: return
		t.nav.layout.add(yard-Vector2i(2,1),Vector2i(5,3))
		protect(t)
		title="Patio de armas"
	elif yard!=NONE and t.tech.known(t.tech.LAMELLAR) and towers.size()<ceili(t.living.size()/40.):
		cost=TOWER
		if free.x<keep.x+cost.x or free.y<keep.y+cost.y: return
		var point:Vector2i=t.culture._site(t,net,_edge(t,false),towers)
		if point==NONE: return
		towers.append(point)
		title="Torre de vigía %d"%towers.size()
	else: return
	t.stock-=cost
	t._event(title)
	net.realms.record(t.family.clock,net.realms.place_name(t.number)+" · "+title)

func valid(t,net,used:Dictionary) -> bool:
	if draws<0 or irrigated<0 or drills<0 or volleys<0: return false
	if (not wells.is_empty() and t.depot<0) or (yard!=NONE and t.lodge<0): return false
	if yard==NONE and (not towers.is_empty() or drills>0): return false
	for c in wells+towers:
		if not t.nav.area.has_point(c) or not t.nav.obstacles.has(c) or used.has(c): return false
		if t.eco.trees.has(c) or t.eco.stones.has(c): return false
		if t.nav.altered.is_empty() and _neighbour(t,c,0)==NONE: return false
		used[c]=true
	if yard!=NONE:
		for j in range(-1,2):
			for i in range(-2,3):
				var v:=yard+Vector2i(i,j)
				if not t.nav.historic(v) or not t.nav.clearings.has(v) or used.has(v): return false
				if t.nav.altered.is_empty() and not _reachable(t,v): return false
				used[v]=true
	var slots:={}
	for p in t.living:
		if p.task!=t.TRAIN: continue
		if p.age<18 or p.id in net.party or p.id in net.campaign.defenders or yard==NONE: return false
		if p.objective not in [post(0),post(1),post(2)] or slots.has(p.objective) or p.remaining<1 or p.remaining>100: return false
		slots[p.objective]=true
	return true
