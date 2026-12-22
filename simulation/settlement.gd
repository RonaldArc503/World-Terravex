extends RefCounted

const Evac=preload("res://simulation/evacuation.gd")
const Army=preload("res://simulation/garrison.gd")
const Damage=preload("res://simulation/damage.gd")
var damage:=Damage.new()
var guard:=Army.new()
const Trades=preload("res://simulation/trades.gd")
var trades:=Trades.new()
const Technology=preload("res://simulation/technology.gd")
var tech:=Technology.new()
const Culture=preload("res://simulation/culture.gd")
const Crossing=preload("res://world/crossing.gd")
var culture:=Culture.new()
const Harbor=preload("res://simulation/harbor.gd")
var port:=Harbor.new()
var works:=preload("res://simulation/fortifications.gd").new()
var mill:=preload("res://simulation/milling.gd").new()
var wards:=preload("res://simulation/districts.gd").new()
var crossing:=Crossing.new()
const Family=preload("res://simulation/families.gd")
const Plan=preload("res://world/expansion.gd")
const Field=preload("res://simulation/cropland.gd")
const Eco=preload("res://simulation/ecosystem.gd")
const Site=preload("res://world/settlement_site.gd")
const Trails=preload("res://world/trails.gd")
const NAMES:=["Alba","Nilo","Mara","Ivo","Lina","Elio"]
const ACTIONS:=["Observando","Recolectando","Talando","Extrayendo","Entregando","Construyendo","Comiendo","Bebiendo","Descansando","Explorando","Arando","Carga semillas","Sembrando","Llena el cubo","Regando","Cosechando","Come cereal","Retira madera","Retira piedra","Enseñando","Aprendiendo","Hace su útil","En la plaza","De mudanza","En el mercado","Entrega trueque","En campaña","Vuelve del frente","Navegando","Construye barco","Entrenamiento","Construye","Muele grano","Hornea pan","En obra pública","Llena cubeta","Arroja agua"]
const TRAVEL:=["","Busca fruta","Busca madera","Busca piedra","Transporta","Va a la obra","Va a comer","Va al río","Busca descanso","Explorando","Va a arar","Busca semillas","Va a sembrar","Busca agua","Va a regar","Va a segar","Va al granero","Busca madera","Busca piedra","Va a enseñar","Va a aprender","Va al taller","Va a la plaza","De mudanza","Comerciando","De regreso","Marcha al frente","Retirada","Embarcando","Va al muelle","Va al patio","Va a la obra","Va al molino","Va al horno","Va a la obra","Busca cubeta","Lleva agua"]
const GOODS:=["","fruta","madera","piedra","grano","semilla","agua"]
enum {SHELTER,GRANARY,DEPOT,LODGE,FIELD,HOUSE}
const BUILDINGS:=["Refugio","Granero","Almacén","Casa comunal","Campo","Vivienda"]
const GRANARY_LIMIT:=42
const DEPOT_LIMIT:=Vector2i(32,18)
const SEED_BAGS:=3
const STAGES:=["Parcela","Cimientos","Armazón","Paredes","Terminado"]
const COSTS:=[Vector2i(0,3),Vector2i(5,0),Vector2i(4,0),Vector2i(5,0)]
const LABOR:=[32,40,46,52]
const TOTAL:=Vector2i(14,3)
const PANTRY_TARGET:=10
enum {IDLE, PICK, CHOP, MINE, DELIVER, BUILD, EAT, DRINK, REST, ROAM,
	PLOW,GET_SEED,SOW,FILL,WATER,REAP,EAT_GRAIN,TAKE_WOOD,TAKE_STONE,TEACH,STUDY,CRAFT,MEET,MIGRATE,EXPORT,RETURNING,MARCH,WITHDRAW,SAIL,SHIPWRIGHT,TRAIN,RAISE,GRIND,BAKE,ENGINEER,FETCH,DOUSE}
var buckets:Dictionary[int,Vector2i]={}
enum {EMPTY, FRUIT, WOOD, STONE, GRAIN, SEED, PAIL}
const BILLS:=[COSTS,
	[Vector2i(0,4),Vector2i(5,0),Vector2i(5,0),Vector2i(6,0)],
	[Vector2i(0,4),Vector2i(5,0),Vector2i(3,0),Vector2i(4,0)],
	[Vector2i(0,6),Vector2i(7,0),Vector2i(7,0),Vector2i(8,0)],[],
	[Vector2i(0,2),Vector2i(4,0),Vector2i(4,0),Vector2i(4,0)]]

class Hut:
	var owner:=-1
	var kind:=SHELTER
	var origin:Vector2i
	var door:Vector2i
	var base:Vector3
	var delivered:=Vector2i.ZERO
	var used:=Vector2i.ZERO
	var stage:=0
	var labor:=0
	var builder:=-1
	var finished_at:=-1
	var deliveries:=0
	func bill() -> Vector2i:
		return BILLS[kind][stage] if stage<4 else Vector2i.ZERO
	func total() -> Vector2i:
		var result:=Vector2i.ZERO
		for cost:Vector2i in BILLS[kind]: result+=cost
		return result
	func beds() -> int:
		if stage!=4: return 0
		if kind==SHELTER or kind==LODGE: return 3
		return 5 if kind==HOUSE else 0
	func title(id:int) -> String:
		if kind==HOUSE: return "Vivienda %d"%(id-4)
		return "Refugio %d"%(id+1) if kind==SHELTER else BUILDINGS[kind]
	func ready() -> bool:
		if stage>=4: return false
		var stock:=delivered-used
		var due:=bill()
		return stock.x>=due.x and stock.y>=due.y
	func progress() -> float:
		if stage==4: return 1.
		return (stage+float(labor)/LABOR[stage])*.25

class Person:
	var village:=0
	var booked:=false
	var gear:=0
	var service:=Army.Service.new()
	var moved_at:=-10000
	var skill:=PackedInt32Array([0,0,0,0,0,0])
	var trade:=-1
	var teacher:=-1
	var peer:=-1
	var lessons:=0
	var next_lesson:=0
	var received:=0
	var bequest:=""
	var id:int
	var first_name:String
	var age:int
	var alive:=true
	var female:=false
	var generation:=1
	var born:=0
	var birthday:=-1
	var lifespan:=0
	var partner:=-1
	var mother:=-1
	var father:=-1
	var children:Array[int]=[]
	var home:=-1
	var due:=0
	var ready_at:=0
	var style:=0
	var died:=-1
	var cell:Vector2i
	var current:Vector3
	var previous:Vector3
	var direction:=Vector2.RIGHT
	var path:=PackedVector2Array()
	var waypoint:=1
	var travel:=0.
	var pace:float
	var appetite:float
	var thirst:float
	var energy:float
	var rate:float
	var task:=IDLE
	var remaining:=0
	var objective:=Site.NONE
	var plant:Eco.Plant
	var reserved:=0
	var hut:=-1
	var plot:=-1
	var source:=-1
	var cargo:=EMPTY
	var load_count:=0
	var meals:=0
	var drinks:=0
	var rests:=0
	var trips:=0
	var work:=0
	var sheltered:=false
	func deployed_step() -> bool:
		previous=current
		appetite=minf(1.,appetite+rate*.00118*(.65 if age<13 else 1.))
		if not service.unit or service.joined<0 or (task!=MARCH and task!=MEET) or waypoint<path.size(): return false
		thirst=minf(1.,thirst+rate*.00148)
		energy=maxf(0.,energy-rate*(.00119 if cargo!=EMPTY else .00084))
		return true
	func walking() -> bool: return waypoint<path.size()
	func activity() -> String:
		var duty:=service.caption(task==ROAM)
		if not duty.is_empty(): return duty
		if age<3: return "En la cuna"
		if age<Family.ADULT and task==ROAM: return "Jugando" if age<13 else "Explorando"
		if sheltered: return "Duerme en casa"
		if walking(): return TRAVEL[task]
		return ACTIONS[task]

const Policy=preload("res://simulation/lineages.gd")
var priority:=Policy.GOVERN
var _new_seekers:=0
var promised:=-1
var number:=0
var founded:=0
var pioneer:=false

func settled() -> bool:
	return number==0 or founded>0 or pioneer

func inland() -> bool:
	if not pioneer: return false
	var c:=site.water
	return eco.map.distance_to_bank(c.x,c.y)>=3.1 or absf(nav.heights[nav.index(c)]-eco.map.water_at(c.x,c.y))>=1.28

var immigrants:=0
var emigrants:=0
var arrivals_due:=0
var imports:=PackedInt32Array([0,0,0,0,0])
var specialty:=EMPTY
var eco:Eco
var nav:Trails
var site:Site
var people:Array[Person]=[]
var living:Array[Person]=[]
var family:=Family.new()
var huts:Array[Hut]=[]
var rng:=RandomNumberGenerator.new()
var tick:=0
var pantry:=0
var held_meals:=0
var meals:=0
var delivered_food:=0
var quarries:Dictionary[Vector2i,Vector2i]={}
var claims:Dictionary[Vector2i,int]={}
var steps:Dictionary[Vector2i,int]={}
var dirty_steps:Dictionary[Vector2i,bool]={}
var last_event:=""
var event_tick:=-100
var cancellations:=0
var completed:=0
var plan:=Plan.new()
var fields:Array[Field]=[]
var seeds:=SEED_BAGS
var grain:=0
var held_grain:=0
var grain_meals:=0
var harvested:=0
var extra_seed:=0
var sown:=0
var watered:=0
var stock:=Vector2i.ZERO
var withdrawn:=Vector2i.ZERO
var granary:=-1
var depot:=-1
var lodge:=-1
var revision:=0

func _init(world:Eco,location:Site=null):
	eco=world
	nav=eco.trails
	rng.seed=eco.map.world_seed+1729
	site=location if location else Site.new(eco)
	for anchor in site.plots:
		var hut:=Hut.new()
		hut.origin=anchor
		hut.door=anchor+Site.DOOR
		var level:=-INF
		for off:Vector2i in Site.FOOTPRINT:
			level=maxf(level,nav.heights[nav.index(anchor+off)])
		hut.base=Vector3(anchor.x+.5,level+.08,anchor.y+.5)
		huts.append(hut)
	if location:
		seeds=0
		return
	for i in site.starts.size():
		var p:=Person.new()
		p.id=i
		p.first_name=NAMES[i]
		p.age=rng.randi_range(19,38)
		p.cell=site.starts[i]
		p.current=point(p.cell)
		p.previous=p.current
		p.pace=rng.randf_range(1.5,1.91)
		p.appetite=rng.randf_range(.12,.49)
		p.thirst=rng.randf_range(.08,.43)
		p.energy=rng.randf_range(.62,.97)
		p.rate=rng.randf_range(.86,1.14)
		p.remaining=i*2
		nav.occupied[nav.index(p.cell)]+=1
		people.append(p)
	living.assign(people)
	family.start(self)

func new_resident(home:int) -> Person:
	var p:=Person.new()
	p.id=people.size()
	p.village=number
	p.home=home
	p.cell=huts[home].door
	p.current=point(p.cell)
	p.previous=p.current
	p.energy=1.
	nav.occupied[nav.index(p.cell)]+=1
	people.append(p)
	living.append(p)
	guard.changed(number)
	return p

func retire(p:Person):
	if not p.alive: return
	if p.service.unit: tech.release(self,p.id)
	trades.settle(self,p)
	if p.partner>=0:
		people[p.partner].partner=-1
		p.partner=-1
	_release(p)
	nav.occupied[nav.index(p.cell)]-=1
	p.alive=false
	if family.names_used.erase(p.first_name):
		family.names_used.erase(-2)
		family.names_used.erase(-3)
	p.died=family.clock
	living.erase(p)
	guard.changed(number)

func point(c:Vector2i) -> Vector3:
	return Vector3(c.x,nav.heights[nav.index(c)],c.y)

func center() -> Vector3:
	if huts.is_empty(): return Vector3.ZERO
	return (huts[0].base+huts[1].base)*.5

func _event(message:String):
	last_event=message
	event_tick=tick

# A retreat can reuse paths only within the same order and destination.
func _plan(p:Person,job:int,dest:Vector2i,duration:int,paths=null) -> bool:
	var route:PackedVector2Array
	if paths!=null and paths.has(p.cell): route=paths[p.cell]
	else:
		route=nav.expedition(p.cell,dest)
		if paths!=null: paths[p.cell]=route
	if route.is_empty(): return false
	p.task=job
	p.path=route
	p.waypoint=1
	p.remaining=duration
	p.objective=dest
	wards.reserve(dest)
	return true

func _release(p:Person):
	if p.peer>=0:
		var other:=people[p.peer]
		p.peer=-1
		other.peer=-1
		if other.travel>0.:
			nav.reserve(other.cell,Vector2i(other.path[other.waypoint]),-1)
			other.travel=0.
			other.current=point(other.cell)
		_release(other)
	if p.task in [FETCH,DOUSE]:
		p.booked=false
		buckets.erase(p.id)
	if p.task==ENGINEER:
		p.booked=false
		works.worker=-1
	if p.task in [RAISE,GRIND,BAKE]:
		p.booked=false
		mill.worker=-1
	if p.task==TRAIN:
		p.booked=false
	if p.task==CRAFT:
		trades.crafter=-1
		tech.order=-1
	if p.task==PICK and p.plant: eco.reserve(p.plant,-p.reserved)
	if p.task==EAT:
		if p.reserved==1: port.held-=1
		elif p.reserved==2: mill.held-=1
		else: held_meals-=1
	if p.task==EAT_GRAIN: held_grain-=1
	if p.plot>=0 and p.cargo not in [SEED,PAIL]:
		fields[p.plot].worker=-1
		p.plot=-1
	p.source=-1
	if p.task==BUILD: huts[p.hut].builder=-1
	if claims.get(p.objective,-1)==p.id: claims.erase(p.objective)
	p.reserved=0
	p.plant=null
	p.objective=Site.NONE
	p.sheltered=false
	p.path.clear()
	p.waypoint=1
	p.task=IDLE
	p.remaining=0
	if p.cargo==EMPTY: p.hut=-1

# A claim, fruit or a change of maturity can make the original search succeed.
# Always recheck candidates and rerun the exact scoring pass when one is available.
func _previously_empty(key:Vector4i,good:int) -> bool:
	var data=nav.failed_lookups.get(key)
	if not data: return false
	for c:Vector2i in data[1]:
		if claims.has(c): continue
		if good==STONE:
			if eco.stones.has(c): return false
		else:
			var tree:Eco.Plant=eco.trees.get(c)
			if not tree: continue
			if good==FRUIT and tree.fruit>tree.reserved: return false
			if good==WOOD and tree.stage>=2 and Eco.FRUIT[tree.kind].is_empty(): return false
	return true

func _resource(p:Person,good:int,site_id:int,from_plaza:=false) -> bool:
	# Consider accessible work positions on the four sides of each source.
	var dest:=site.store if good==FRUIT else huts[site_id].door
	var start:=site.store if from_plaza else dest
	var pending:Array[Vector2i]=[start]
	var seen:Dictionary[Vector2i,bool]={}
	seen[start]=true
	var chosen:=Site.NONE
	var stand:=Site.NONE
	var score:=INF
	var i:=0
	var budget:=420 if eco.map.version>1 else 220
	if pioneer and good!=FRUIT and depot<0: budget=1800
	if from_plaza or (granary>=0 and good!=FRUIT): budget=1000
	# Before looking across the whole region, favour timber within a short
	# walk. Trees across a river may be close as the crow flies but require
	# a detour of hundreds of steps, longer than the lifetime of the tree.
	var timber_for_settlers:=good==WOOD and specialty==EMPTY and completed>=9 and stock.x<11 and living.size()>=16
	if good==WOOD and depot>=0 and (timber_for_settlers or living.size()>family.beds(self)): budget=4000
	var key:=Vector4i(start.x,start.y,budget,good)
	var cached:=_previously_empty(key,good)
	var box:=Rect2i(start,Vector2i.ONE)
	var edge:={}
	while not cached and i<pending.size() and i<budget:
		var pos:=pending[i]
		box=box.expand(pos)
		if chosen!=Site.NONE and i>45: break
		i+=1
		for dir:Vector2i in Eco.NEAR:
			var c:=pos+dir
			if seen.has(c) or not nav.area.has_point(c): continue
			if nav.walkable(c):
				pending.append(c)
				seen[c]=true
				continue
			if absf(nav.heights[nav.index(c)]-nav.heights[nav.index(pos)])>1.1: continue
			if (eco.stones.has(c) if good==STONE else eco.trees.has(c)): edge[c]=true
			if claims.has(c): continue
			var yield_amount:=0
			if good==STONE:
				if not eco.stones.has(c): continue
				yield_amount=eco.stone_yield(c)
			else:
				var tree:Eco.Plant=eco.trees.get(c)
				if not tree: continue
				if good==WOOD:
					if tree.stage<2 or not Eco.FRUIT[tree.kind].is_empty(): continue
					yield_amount=tree.timber()
				else:
					yield_amount=mini(3,tree.fruit-tree.reserved)
					if yield_amount<=0: continue
			var cost:=p.cell.distance_to(pos)+pos.distance_to(dest)*.9-yield_amount*.66
			if cost<score:
				score=cost
				chosen=c
				stand=pos
	if not cached and chosen==Site.NONE:
		if nav.failed_lookups.size()>=128: nav.failed_lookups.clear()
		nav.failed_lookups[key]=[box.grow(2),edge.keys()]
	# A village can exhaust nearby quarries before it can send pioneers or
	# house new residents. Distant sources still require a worker and a trip.
	if chosen==Site.NONE and good!=FRUIT and depot>=0:
		var civic_supply:=lodge>=0 and ((good==STONE and stock.y+incoming(STONE,depot)<9) or (good==WOOD and stock.x+incoming(WOOD,depot)<16))
		var founding:=good==STONE and specialty==EMPTY and lodge>=0 and completed>=7 and living.size()>=16 \
			and stock.x>=11 and stock.y+incoming(STONE,depot)<6
		if not civic_supply and not founding and not timber_for_settlers and living.size()<=family.beds(self): return false
		var region:=nav.regions[nav.index(dest)]
		var sources:Dictionary=eco.stones if good==STONE else eco.trees
		for c:Vector2i in sources:
			if c.distance_squared_to(dest)>score or claims.has(c): continue
			if good==WOOD:
				var tree:Eco.Plant=eco.trees[c]
				if tree.stage<2 or not Eco.FRUIT[tree.kind].is_empty(): continue
			for dir:Vector2i in Eco.NEAR:
				var pos:=c+dir
				if not nav.walkable(pos) or nav.regions[nav.index(pos)]!=region: continue
				if absf(nav.heights[nav.index(c)]-nav.heights[nav.index(pos)])>1.1: continue
				score=c.distance_squared_to(dest)
				chosen=c
				stand=pos
				break
	if chosen==Site.NONE:
		# A worksite at the edge of a meadow can be far from the timber
		# and stone surveyed at the plaza.
		if not from_plaza and number>0 and good!=FRUIT and depot<0 and tick-founded>=8*Family.YEAR:
			return _resource(p,good,site_id,true)
		return false
	var job:int=[IDLE,PICK,CHOP,MINE][good]
	if not _plan(p,job,stand,[0,16,33,29][good]): return false
	p.hut=site_id
	p.objective=chosen
	claims[chosen]=p.id
	if good==STONE: p.reserved=eco.stone_yield(chosen)
	else:
		p.plant=eco.trees[chosen]
		if good==FRUIT:
			p.reserved=mini(3,p.plant.fruit-p.plant.reserved)
			eco.reserve(p.plant,p.reserved)
		else: p.reserved=p.plant.timber()
	return true

func incoming(good:int,site_id:int) -> int:
	var result:=0
	for other in living:
		if other.hut!=site_id or other.task>=MEET: continue
		if other.cargo==good: result+=other.load_count
		elif other.task==[IDLE,PICK,CHOP,MINE][good]: result+=other.reserved
		elif (good==WOOD and other.task==TAKE_WOOD) or (good==STONE and other.task==TAKE_STONE):
			result+=other.reserved
	return result

func _build(p:Person) -> bool:
	for i in huts.size():
		var h:=huts[i]
		if h.builder!=-1 or not h.ready(): continue
		if _plan(p,BUILD,h.door,LABOR[h.stage]-h.labor):
			h.builder=p.id
			p.hut=i
			return true
	return false

func _supply(p:Person,only:=EMPTY) -> bool:
	for good in [STONE,WOOD]:
		if only!=EMPTY and good!=only: continue
		for j in huts.size():
			var h:=huts[j]
			if h.stage==4: continue
			var required:=h.total()-h.delivered
			var deficit:=required.y if good==STONE else required.x
			var missing:=deficit-incoming(good,j)
			if depot<0 and j==huts.size()-1: missing-=imports[good]
			if missing<=0: continue
			if depot>=0:
				if _transfer(p,depot,j,good,missing): return true
			elif _resource(p,good,j): return true
	return false

func _choose(p:Person):
	if p.cargo!=EMPTY:
		if p.cargo in [SEED,PAIL]:
			var job:=SOW if p.cargo==SEED else WATER
			if not _plan(p,job,fields[p.plot].gate,26): p.remaining=8
			return
		var dest:=site.store if p.cargo==FRUIT else huts[p.hut].door
		if not _plan(p,DELIVER,dest,6): p.remaining=8
		return
	if p.booked:
		_plan(p,MEET,site.water if p.id in port.crew else wards.muster(self,p.id),0)
		return
	if p.thirst>.59 and _plan(p,DRINK,wards.water(self,p),16): return
	# Once markets open, alternate some meals so fresh produce is consumed
	# even with a full granary.
	if p.appetite>.53 and port.fish>port.held and _plan(p,EAT,wards.meal(self,p,site.store),14):
		port.held+=1
		p.reserved=1
		return
	if p.appetite>.53 and mill.bread>mill.held and _plan(p,EAT,wards.meal(self,p,mill.door(1)),14):
		mill.held+=1
		p.reserved=2
		return
	var fruit_day:=specialty!=EMPTY and p.meals%3==0 and pantry>held_meals
	if p.appetite>.53 and not fruit_day and grain>held_grain and _plan(p,EAT_GRAIN,wards.meal(self,p,huts[granary].door if granary>=0 else site.store),16):
		held_grain+=1
		return
	if p.appetite>.53 and pantry>held_meals and _plan(p,EAT,wards.meal(self,p,site.store),14):
		held_meals+=1
		return
	if p.service.unit:
		guard.assign(self,p)
		return
	if p.energy<.23:
		var home_id:=p.home if eco.map.version>1 else p.id%2
		if home_id>=0 and damage.available(Damage.HOUSE,home_id) and huts[home_id].stage==4 and _plan(p,REST,huts[home_id].door,48):
			p.hut=home_id
			return
		_plan(p,REST,p.cell,76)
		return
	if p.age<Family.ADULT:
		if living.size()>=16 and wards.stroll(self,p): return
		var near:=huts[p.home].door
		var offset:=Vector2i(rng.randi_range(-3,3),rng.randi_range(-3,3))
		var goal:=near+offset if p.cell.distance_squared_to(near)<25 else near
		if not nav.walkable(goal) or not _plan(p,ROAM,goal,rng.randi_range(9,30)): p.remaining=12
		return
	# After a large arrival, let newcomers spread out while the first
	# workers claim resources. Meals, cargo and military orders come first.
	if p.home<0 and p.trips==0 and living.size()>=24:
		_new_seekers+=1
		# A crowd arriving at the same cell can fan out immediately.
		# Rotate long resource surveys across towns until the plaza clears.
		var crowded:=nav.occupied[nav.index(p.cell)]>12
		var surveys:=int((tick+number)%3==0) if crowded else 4
		if _new_seekers>surveys and wards.stroll(self,p): return
	var supply:=incoming(FRUIT,-1)
	if pantry-held_meals+supply+grain-held_grain<4 and supply<4 and _resource(p,FRUIT,-1): return
	if specialty==FRUIT and pantry+supply<12 and supply<4 and (p.trade==Trades.FRUIT or pantry<8) and _resource(p,FRUIT,-1): return
	# Keep farming and the housing queue supplied before optional civic works.
	if living.size()>=24 and living.size()>family.beds(self):
		if p.id%3==0 and _farm(p): return
		if _build(p) or _supply(p): return
		if p.id%3==1 and _store_material(p): return
	if works.assign(self,p): return
	if mill.assign(self,p): return
	if p.trade>=0:
		if trades.try_lesson(self,p): return
		match p.trade:
			Trades.BUILD:
				if _build(p): return
			Trades.WOOD,Trades.STONE:
				var good:=WOOD if p.trade==Trades.WOOD else STONE
				if _supply(p,good) or _store_material(p,good): return
			Trades.HAUL:
				if depot>=0 and _supply(p): return
			Trades.FRUIT:
				if pantry+grain+supply<PANTRY_TARGET and supply<5 and _resource(p,FRUIT,-1): return
		if tech.try_order(self,p) or trades.try_craft(self,p): return
	if _farm(p) or _build(p) or _supply(p) or _store_material(p): return
	if pantry+grain+supply<PANTRY_TARGET and supply<5 and _resource(p,FRUIT,-1): return
	if living.size()>=12 and wards.stroll(self,p): return
	for n in 5:
		var dest:=site.store+Vector2i(rng.randi_range(-5,5),rng.randi_range(-4,5))
		if nav.walkable(dest) and _plan(p,ROAM,dest,rng.randi_range(10,27)): return
	p.remaining=12

func _invalid(p:Person) -> bool:
	match p.task:
		PICK,CHOP: return not p.plant or not p.plant.alive
		MINE: return not eco.stones.has(p.objective)
	return false

func _move(p:Person):
	if p.task==MARCH and p.remaining>0:
		p.remaining-=1
		return
	var dest:=Vector2i(p.path[p.waypoint])
	if p.travel==0.:
		# Civilians wait outside the shutter without losing reservations.
		# Defenders must finish pending deliveries before taking their posts.
		if not p.booked and nav.barred.has(dest) and not nav.barred.has(p.cell): return
		if not nav.edge_clear(p.cell,dest):
			_release(p)
			cancellations+=1
			return
		nav.reserve(p.cell,dest,1)
		p.direction=Vector2(dest-p.cell).normalized()
	var speed:=p.pace*(.72 if p.cargo!=EMPTY else 1.)
	if p.service.alert in [Army.FLEE,Army.EXILE]: speed*=1.6
	elif p.task in [FETCH,DOUSE]: speed*=1.45
	if p.task>=MIGRATE: speed*=1.+.025*steps.get(dest,0)
	if nav.paved.has(dest): speed*=1.25
	if p.age<13 or p.age>=Family.SENIOR: speed*=.78
	if p.cargo!=EMPTY and p.trade==Trades.HAUL: speed*=1.+trades.bonus(p,Trades.HAUL)*.005
	p.travel+=speed*.1/p.cell.distance_to(dest)
	if p.travel<1.:
		var at:=Vector2(p.cell).lerp(Vector2(dest),p.travel)
		if nav.bank[nav.index(p.cell)]==0 or nav.bank[nav.index(dest)]==0:
			p.current=point(p.cell).lerp(point(dest),p.travel)
		else: p.current=Vector3(at.x,eco.map.height(at.x,at.y),at.y)
		return
	nav.clearings[p.cell]=true
	if dest.x!=p.cell.x and dest.y!=p.cell.y:
		nav.clearings[Vector2i(p.cell.x,dest.y)]=true
		nav.clearings[Vector2i(dest.x,p.cell.y)]=true
	nav.reserve(p.cell,dest,-1)
	nav.occupied[nav.index(p.cell)]-=1
	nav.occupied[nav.index(dest)]+=1
	p.cell=dest
	p.travel=0.
	p.current=point(dest)
	p.waypoint+=1
	if steps.get(dest,0)<12:
		steps[dest]=steps.get(dest,0)+1
		dirty_steps[dest]=true
	# Keep the return corridor, including diagonals, open to loaded carriers.
	nav.clearings[dest]=true

func _deliver(p:Person):
	if p.cargo==FRUIT:
		pantry+=p.load_count
		delivered_food+=p.load_count
	elif p.cargo==GRAIN:
		# One bag from each actual delivery is kept back as seed.
		var extra:=mini(p.load_count-2,maxi(0,fields.size()-(1 if pioneer else SEED_BAGS)-extra_seed))
		extra_seed+=extra
		grain+=p.load_count-1-extra
		seeds+=1+extra
	elif p.hut==depot and depot>=0:
		if p.cargo==WOOD: stock.x+=p.load_count
		else: stock.y+=p.load_count
	else:
		var h:=huts[p.hut]
		h.deliveries+=1
		if p.cargo==WOOD: h.delivered.x+=p.load_count
		else: h.delivered.y+=p.load_count
	_event("%s entregó %d de %s"%[p.first_name,p.load_count,GOODS[p.cargo]])
	p.cargo=EMPTY
	p.load_count=0
	p.trips+=1

func _work_sound(p:Person,units:int):
	var hit:=(p.remaining-1)%9<units
	if not hit and p.remaining>units: return
	var kind:=-1
	match p.task:
		CHOP: kind=Eco.SoundEvents.AXE
		PLOW: kind=Eco.SoundEvents.HOE
		MINE: kind=Eco.SoundEvents.PICK
		BUILD:
			if huts[p.hut].bill().y>0: kind=Eco.SoundEvents.PICK
			elif p.remaining<=units: kind=Eco.SoundEvents.FINISH
			else: kind=Eco.SoundEvents.SAW if p.remaining/9%4==2 else Eco.SoundEvents.WOOD
		ENGINEER:
			kind=Eco.SoundEvents.WOOD if works.job==works.TIMBER else Eco.SoundEvents.PICK
		RAISE: kind=Eco.SoundEvents.WOOD
		CRAFT: kind=Eco.SoundEvents.METAL if tech.order in [1,3] else Eco.SoundEvents.WOOD
	if kind>=0: eco.sounds.emit(kind,p.cell,p.id)

func _work(p:Person):
	if p.plot>=0 and not damage.available(Damage.CROP,p.plot): return
	if p.task in [TEACH,STUDY]:
		trades.conduct(self,p)
		return
	var units:=trades.work_units(self,p) if eco.map.version>1 else 1
	if eco.sounds.radius_sq>0. and p.task in [CHOP,MINE,BUILD,ENGINEER,RAISE,CRAFT,PLOW]:
		_work_sound(p,units)
	if p.task in [CHOP,MINE,PICK]:
		p.direction=Vector2(p.objective-p.cell)
	if p.task in [PLOW,SOW,WATER,REAP]: p.direction=Vector2.UP
	if p.task==BUILD:
		var h:=huts[p.hut]
		p.direction=Vector2(0,-1)
		h.labor+=units
		p.work+=units
	if p.task==REST:
		p.sheltered=p.hut>=0
		p.energy=minf(1.,p.energy+(.024 if lodge>=0 and p.hut==lodge else (.019 if p.sheltered else .011)))
	p.remaining-=units
	if p.remaining>0: return
	match p.task:
		CRAFT:
			if tech.order>=0: tech.finish(self,p)
			else: trades.craft(self,p)
		PICK:
			if eco.gather(p.plant,p.reserved):
				p.cargo=FRUIT
				p.load_count=p.reserved
				p.reserved=0
		CHOP:
			# A tree may mature while the woodcutter walks to it. Leave it standing
			# if the larger yield would displace an inbound or reserved delivery.
			var fits:=true
			if depot>=0 and p.hut==depot and p.plant and p.plant.timber()>p.reserved:
				var promised:=stock.x+imports[WOOD]+incoming(WOOD,depot)-p.reserved
				fits=promised+p.plant.timber()<=DEPOT_LIMIT.x
			p.load_count=eco.fell(p.plant,true,p.id) if fits else 0
			if p.load_count: p.cargo=WOOD
		MINE:
			p.load_count=eco.mine(p.objective,true)
			if p.load_count:
				p.cargo=STONE
				var site_key:=p.objective
				for c:Vector2i in quarries:
					if c.distance_squared_to(p.objective)<=64 and tick-quarries[c].y<=6*Family.YEAR:
						site_key=c
						break
				var prior:Vector2i=quarries.get(site_key,Vector2i.ZERO)
				quarries[site_key]=Vector2i(mini(3,prior.x+1),tick)
		DELIVER: _deliver(p)
		BUILD:
			var h:=huts[p.hut]
			h.used+=h.bill()
			h.labor=0
			h.stage+=1
			_event("%s · %s"%[h.title(p.hut),STAGES[h.stage]])
			if h.stage==4:
				h.finished_at=tick
				completed+=1
				if h.kind==GRANARY: granary=p.hut
				if h.kind==DEPOT: depot=p.hut
				if h.kind==LODGE: lodge=p.hut
				if h.beds()>0 and eco.map.version>1:
					trades.grant(self,p.hut)
					if completed>=2: family.house(self)
		DRINK:
			p.thirst=0.
			p.drinks+=1
			if p.cell!=site.water: wards.draws+=1
		ENGINEER: works.done=true
		TRAIN: wards.drills+=1
		RAISE,GRIND,BAKE: mill.finish(self,p)
		PLOW,GET_SEED,SOW,FILL,WATER,REAP: _field_work(p)
		TAKE_WOOD,TAKE_STONE:
			var amount:=Vector2i(p.reserved,0) if p.task==TAKE_WOOD else Vector2i(0,p.reserved)
			if p.source==depot:
				stock-=amount
				withdrawn+=amount
			else: huts[p.source].delivered-=amount
			p.cargo=WOOD if p.task==TAKE_WOOD else STONE
			p.load_count=p.reserved
		EAT,EAT_GRAIN:
			if p.task==EAT and p.reserved==1:
				port.fish-=1
				port.eaten+=1
			elif p.task==EAT and p.reserved==2:
				mill.bread-=1
				mill.eaten+=1
				grain_meals+=1
				p.energy=minf(1.,p.energy+.09)
			elif p.task==EAT: pantry-=1
			else:
				grain-=1
				grain_meals+=1
			meals+=1
			p.meals+=1
			p.appetite=maxf(0.,p.appetite-.74)
		REST: p.rests+=1
	if p.service.unit: guard.complete(self,p)
	elif eco.map.version>1: trades.finish(self,p)
	_release(p)

func advance():
	tick+=1
	_new_seekers=0
	if eco.map.version>1 and not living.is_empty():
		family.advance(self)
		if completed>=2:
			for i in fields.size():
				if damage.available(Damage.CROP,i): fields[i].advance()
			_expand()
	var hauling:=.00091 if mill.active(self,mill.STABLE) else .00119
	for p in living:
		if p.deployed_step(): continue
		if not p.service.unit and p.service.alert!=Army.CALM:
			Evac.advance(self,p)
			continue
		if p.age<3:
			# The household feeds infants only from unclaimed supplies.
			if p.appetite>.53 and (grain>held_grain or pantry>held_meals):
				if grain>held_grain:
					grain-=1
					grain_meals+=1
				else: pantry-=1
				meals+=1
				p.meals+=1
				p.appetite=0.
			continue
		p.thirst=minf(1.,p.thirst+p.rate*.00148)
		if p.task!=REST:
			p.energy=maxf(0.,p.energy-p.rate*(hauling if p.cargo!=EMPTY else (.00119 if p.task==BUILD else .00084)))
		if p.travel==0. and _invalid(p):
			_release(p)
			cancellations+=1
		if p.task==IDLE:
			if p.remaining>0: p.remaining-=1
			else: _choose(p)
		elif p.walking(): _move(p)
		elif p.task in [FETCH,DOUSE]: p.remaining=maxi(0,p.remaining-1)
		elif p.task<MEET or p.task>=TRAIN: _work(p)

func grain_capacity() -> int:
	# Completed homes beyond the original four have six storage spaces each.
	return GRANARY_LIMIT+maxi(0,completed-9)*6

func _project() -> int:
	if depot<0 and imports[WOOD]+imports[STONE]>0: return -1
	if fields.is_empty(): return Plan.FIELD
	if completed>=5 and living.size()>=24 and fields.size()<ceili(living.size()*.22) and (plan.project==Plan.FIELD or (grain-held_grain<12 and huts.size()-completed>=2 and plan.project<0)):
		return Plan.FIELD
	if completed<huts.size():
		if completed<5 or huts.size()-completed>=4: return -1
		var missing:=family.expected(self)-family.beds(self)
		var projects:=4 if missing>20 else 2
		if completed<5 or huts.size()-completed>=projects or missing<=5: return -1
	if granary<0: return GRANARY
	# Growth depends on food actually brought home, not the age of the camp.
	if grain+grain_meals<1: return -1
	if depot<0: return DEPOT
	if fields.size()==1: return Plan.FIELD
	if living.size()>=24 and fields.size()<4 and (grain-held_grain<10 or plan.project==Plan.FIELD): return Plan.FIELD
	if lodge<0:
		if stock.x>=12 and stock.y>=6 and grain+grain_meals>=10: return LODGE
		return -1
	if fields.size()==2 and grain<GRANARY_LIMIT/2 and grain_meals>=9: return Plan.FIELD
	var residents:=family.expected(self)
	var beds:=family.beds(self)
	if lodge>=0 and completed==huts.size():
		if priority==Policy.FOOD and fields.size()<ceili(residents/4.) and grain<grain_capacity()/2: return Plan.FIELD
		if priority==Policy.HOUSING and residents+2>=beds: return HOUSE
	# Alternate homes with food production. A large wave of arrivals must
	# not postpone the first house until a field exists for every newcomer.
	if residents>beds and fields.size()>=ceili(beds/5.): return HOUSE
	if residents>=beds-1 and residents<=beds and residents>=24: return HOUSE
	if residents>=8 and fields.size()<1+ceili(residents/(2.3 if residents>=48 else 3.)):
		return Plan.FIELD
	if residents>=beds-1:
		return HOUSE
	return -1

func _expand():
	var kind:=_project()
	if kind<0: return
	var anchor:=plan.advance(self,kind)
	if anchor==Site.NONE: return
	revision+=1
	if kind==Plan.FIELD:
		var f:=Field.new()
		f.establish(eco,anchor,fields.size())
		fields.append(f)
		nav.streets[f.gate]=true
		_event("Nuevo cultivo · %s · suelo fértil al %d %%"%[f.title(),roundi(f.fertility*100.)])
		return
	var building:=Hut.new()
	building.kind=kind
	building.origin=anchor
	building.door=Plan.door(anchor,kind)
	var size:Vector2i=Plan.SIZES[kind]
	var level:=-INF
	for y in size.y:
		for x in size.x:
			level=maxf(level,nav.heights[nav.index(anchor+Vector2i(x,y))])
	building.base=Vector3(anchor.x+(size.x-1)*.5,level+.08,anchor.y+(size.y-1)*.5)
	huts.append(building)
	nav.streets[building.door]=true
	_event("Nueva obra · "+BUILDINGS[kind])

func _farm(p:Person) -> bool:
	if fields.is_empty(): return false
	var bags:=seeds
	var expected:=grain+imports[GRAIN]
	for other in living:
		if other.task>=MEET: continue
		if other.task==GET_SEED: bags-=1
		if other.task==REAP: expected+=fields[other.plot].output-1
		elif other.cargo==GRAIN: expected+=other.load_count-1
	var offset:=p.id%fields.size() if living.size()>=24 else 0
	for step in fields.size():
		var i:=(offset+step)%fields.size()
		var f:=fields[i]
		if f.worker>=0 or not damage.available(Damage.CROP,i): continue
		var job:=IDLE
		var destination:=f.gate
		var duration:=28
		match f.stage:
			Field.RAW:
				if expected+f.output>(grain_capacity()-18 if specialty==FRUIT else grain_capacity()): continue
				job=PLOW
			Field.TILLED:
				if bags<=0: continue
				job=GET_SEED
				destination=huts[granary].door if granary>=0 else site.store
				duration=8
			Field.SOWN:
				job=FILL
				destination=wards.water(self,p,f.gate)
				duration=13
			Field.RIPE:
				# On a crowded riverbank the first field can mature long
				# before a granary fits. Carry one small reserve home.
				if granary<0 and (number==0 or completed<2 or tick-founded<8*Family.YEAR): continue
				if expected+f.output-1>(12 if granary<0 else grain_capacity()): continue
				job=REAP
				duration=38
			_: continue
		if _plan(p,job,destination,duration):
			f.worker=p.id
			p.plot=i
			return true
	return false

func _field_work(p:Person):
	var f:=fields[p.plot]
	match p.task:
		PLOW:
			f.stage=Field.TILLED
			# Founders without a convoy gather the first seed on the first
			# tilling. Later sowings come only from delivered grain.
			if pioneer and p.plot==0 and harvested==0 and sown==0 and seeds==0:
				harvested+=1
				seeds+=1
				_event("Primera semilla de cereal silvestre")
		GET_SEED:
			seeds-=1
			p.cargo=SEED
			p.load_count=1
		SOW:
			sown+=1
			f.stage=Field.SOWN
			p.cargo=EMPTY
			p.load_count=0
		FILL:
			if p.cell!=site.water: wards.irrigated+=1
			p.cargo=PAIL
			p.load_count=1
		WATER:
			watered+=1
			f.stage=Field.GROWING
			f.elapsed=0
			p.cargo=EMPTY
			p.load_count=0
		REAP:
			f.harvests+=1
			f.stage=Field.FALLOW
			f.elapsed=0
			p.cargo=GRAIN
			p.load_count=f.output
			p.hut=granary if granary>=0 else 0
			harvested+=f.output
			if eco.sounds.radius_sq>0. and f.crop%2==0:
				eco.sounds.emit(Eco.SoundEvents.REAP,p.cell,p.id)
			_event("%s cosechó %d de %s"%[p.first_name,f.output,f.title().to_lower()])

# Reserve the stack until the carrier has arrived. Removing a path cancels
# the reservation without changing stock or the construction ledger.
func _transfer(p:Person,source:int,dest:int,good:int,wanted:int) -> bool:
	var supply:=stock if source==depot else huts[source].delivered-huts[source].used
	var available:=supply.x if good==WOOD else supply.y
	if available<=0: return false
	var task:=TAKE_WOOD if good==WOOD else TAKE_STONE
	for other in living:
		if other.source==source and other.task==task: available-=other.reserved
	if available<=0 or not _plan(p,task,huts[source].door,7): return false
	p.source=source
	p.hut=dest
	p.reserved=mini(6,mini(wanted,available))
	return true

func _store_material(p:Person,only:=EMPTY) -> bool:
	if depot<0: return false
	for good in [WOOD,STONE]:
		if only!=EMPTY and good!=only: continue
		var current:=stock.x if good==WOOD else stock.y
		var amount:=current+incoming(good,depot)+imports[good]
		var space:=(DEPOT_LIMIT.x if good==WOOD else DEPOT_LIMIT.y)-amount
		if space<=0: continue
		for i in huts.size():
			if i!=depot and huts[i].stage==4 and _transfer(p,i,depot,good,space): return true
		var target:=20 if good==WOOD else 10
		if living.size()>=24 and living.size()>family.beds(self): target=28 if good==WOOD else 14
		if specialty==good: target+=6 if good==WOOD else 4
		if amount>=target: continue
		# Harvest only full loads that can fit, including other workers' claims.
		if _resource(p,good,depot):
			if p.reserved<=space: return true
			_release(p)
	return false
