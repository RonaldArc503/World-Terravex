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
	var shared_beds:=0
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
	var _billed_kind:=-1
	var _total:=Vector2i.ZERO
	func total() -> Vector2i:
		if _billed_kind!=kind:
			_billed_kind=kind
			_total=Vector2i.ZERO
			for cost:Vector2i in BILLS[kind]: _total+=cost
		return _total
	func beds() -> int:
		if stage!=4: return 0
		if kind==SHELTER or kind==LODGE: return 3+shared_beds
		return 5+shared_beds if kind==HOUSE else 0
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

const Decisions=preload("res://simulation/decisions.gd")
var native_orders:=0
var native_supplies:=0
var native_needs:=0
var native_duties:=0
var native_children:=0
var native_interiors:=0
const Motion=preload("res://simulation/native_motion.gd")
var pending_motion:Motion
var native_batches:=0
var native_edges:=0
var native_parallel:=0
var native_workers:=0
var native_estimate:=64

const Page=preload("res://simulation/resident_page.gd")
var state:Page
var state_dirty:=false
var native_state_ticks:=0
var native_waits:=0
var native_state_workers:=0
var native_arrivals:=0
var native_departures:=0

class Person:
	var state_page:Page
	var state_slot:=-1
	var village:=0
	var bridge_work:=false:
		set(value):
			bridge_work=value
			if state_page: state_page.change(state_slot,Page.BRIDGE_WORK,float(value))
	var booked:=false:
		set(value):
			booked=value
			if state_page: state_page.change(state_slot,Page.BOOKED,float(value))
	var gear:=0:
		set(value):
			gear=value
			if state_page: state_page.change(state_slot,Page.GEAR,value)
	var service:=Army.Service.new()
	var moved_at:=-10000
	var skill:=PackedInt32Array([0,0,0,0,0,0])
	var trade:=-1:
		set(value):
			trade=value
			if state_page: state_page.change(state_slot,Page.TRADE,value)
	var teacher:=-1
	var peer:=-1:
		set(value):
			peer=value
			if state_page: state_page.change(state_slot,Page.PEER,value)
	var lessons:=0
	var next_lesson:=0
	var received:=0
	var bequest:=""
	var id:int
	var first_name:String
	var age:int:
		set(value):
			age=value
			if state_page: state_page.change(state_slot,Page.AGE,value)
	var alive:=true
	var female:=false
	var generation:=1
	var born:=0
	var birthday:=-1:
		set(value):
			birthday=value
			if state_page: state_page.change(state_slot,Page.BIRTHDAY,value)
	var lifespan:=0:
		set(value):
			lifespan=value
			if state_page: state_page.change(state_slot,Page.LIFESPAN,value)
	var partner:=-1
	var mother:=-1
	var father:=-1
	var children:Array[int]=[]
	var home:=-1
	var due:=0:
		set(value):
			due=value
			if state_page: state_page.change(state_slot,Page.DUE,value)
	var ready_at:=0
	var style:=0:
		set(value):
			style=value
			if state_page: state_page.change(state_slot,Page.STYLE,value)
	var died:=-1
	var cell:Vector2i:
		set(value):
			cell=value
			if state_page: state_page.locate(state_slot,value)
	var current:Vector3:
		get: return state_page.current[state_slot] if state_page else current
		set(value):
			if state_page: state_page.set_current(state_slot,value)
			else: current=value
	var previous:Vector3:
		get: return state_page.previous[state_slot] if state_page else previous
		set(value):
			if state_page: state_page.set_previous(state_slot,value)
			else: previous=value
	var direction:=Vector2.RIGHT:
		set(value):
			direction=value
			if state_page: state_page.face(state_slot,value)
	var path:=PackedVector2Array():
		set(value):
			path=value
			if state_page: state_page.route(state_slot,waypoint<path.size())
	var waypoint:=1:
		set(value):
			waypoint=value
			if state_page: state_page.route(state_slot,waypoint<path.size())
	var travel:float:
		get: return state_page.live[state_slot+state_page.capacity*Page.TRAVEL] if state_page else travel
		set(value):
			if state_page: state_page.set_value(state_slot,Page.TRAVEL,value)
			else: travel=value
	var pace:float:
		set(value):
			pace=value
			if state_page: state_page.change(state_slot,Page.PACE,value)
	var appetite:float:
		get: return state_page.live[state_slot+state_page.capacity*Page.APPETITE] if state_page else appetite
		set(value):
			if state_page: state_page.set_value(state_slot,Page.APPETITE,value)
			else: appetite=value
	var thirst:float:
		get: return state_page.live[state_slot+state_page.capacity*Page.THIRST] if state_page else thirst
		set(value):
			if state_page: state_page.set_value(state_slot,Page.THIRST,value)
			else: thirst=value
	var energy:float:
		get: return state_page.live[state_slot+state_page.capacity*Page.ENERGY] if state_page else energy
		set(value):
			if state_page: state_page.set_value(state_slot,Page.ENERGY,value)
			else: energy=value
	var rate:float:
		set(value):
			rate=value
			if state_page: state_page.change(state_slot,Page.RATE,value)
	var task:=IDLE:
		set(value):
			task=value
			if state_page: state_page.change(state_slot,Page.TASK,value)
	var remaining:int:
		get: return int(state_page.live[state_slot+state_page.capacity*Page.REMAINING]) if state_page else remaining
		set(value):
			if state_page: state_page.set_value(state_slot,Page.REMAINING,value)
			else: remaining=value
	var objective:=Site.NONE:
		set(value):
			objective=value
			if state_page: state_page.target(state_slot,value)
	var plant:Eco.Plant
	var reserved:=0
	var hut:=-1
	var plot:=-1:
		set(value):
			plot=value
			if state_page: state_page.change(state_slot,Page.PLOT,value)
	var source:=-1
	var cargo:=EMPTY:
		set(value):
			cargo=value
			if state_page: state_page.change(state_slot,Page.CARGO,value)
	var load_count:=0
	var meals:=0
	var drinks:=0
	var rests:=0
	var trips:=0
	var work:=0
	var sheltered:=false:
		set(value):
			sheltered=value
			if state_page: state_page.change(state_slot,Page.SHELTERED,float(value))
	# The current edge is a prediction only. Validate it at consumption,
	# including the first reservation, in the original resident order.
	var future:Motion:
		set(value):
			future=value
			if state_page: state_page.forget(state_slot)
	var record:=0
	var sample:int:
		get: return int(state_page.live[state_slot+state_page.capacity*Page.SAMPLE]) if state_page else sample
		set(value):
			if state_page: state_page.set_value(state_slot,Page.SAMPLE,value)
			else: sample=value
	var edge_task:=ROAM
	var edge_start:Vector2i
	var edge_end:Vector2i

	# Preserve the final values of a deceased or emigrating resident.
	# Rebinding copies the old slot before changing either reference.
	func attach_state(page:Page,slot:int):
		var old_current:=current
		var old_previous:=previous
		var progress:=travel
		var food:=appetite
		var water:=thirst
		var strength:=energy
		var duration:=remaining
		var cursor:=sample
		state_slot=slot
		state_page=page
		service.state_slot=slot
		service.state_page=page
		current=old_current
		previous=old_previous
		travel=progress
		appetite=food
		thirst=water
		energy=strength
		remaining=duration
		sample=cursor
		if not page: return
		page.change(slot,Page.ID,id)
		page.change(slot,Page.TASK,task)
		page.change(slot,Page.CARGO,cargo)
		page.change(slot,Page.AGE,age)
		page.change(slot,Page.DUE,due)
		page.change(slot,Page.BIRTHDAY,birthday)
		page.change(slot,Page.LIFESPAN,lifespan)
		page.change(slot,Page.RATE,rate)
		page.change(slot,Page.PACE,pace)
		page.change(slot,Page.BOOKED,float(booked))
		page.change(slot,Page.PEER,peer)
		page.change(slot,Page.UNIT,service.unit)
		page.change(slot,Page.ALERT,service.alert)
		page.change(slot,Page.PLOT,plot)
		page.route(slot,waypoint<path.size())
		page.target(slot,objective)
		page.locate(slot,cell)
		page.face(slot,direction)
		page.change(slot,Page.TRADE,trade)
		page.change(slot,Page.STYLE,style)
		page.change(slot,Page.SHELTERED,float(sheltered))
		page.change(slot,Page.HIT,service.hit)
		page.change(slot,Page.JOINED,service.joined)
		page.change(slot,Page.ARMY,service.army)
		page.change(slot,Page.GEAR,gear)
		page.change(slot,Page.BRIDGE_WORK,float(bridge_work))
		page.change(slot,Page.XP,service.xp)
		page.change(slot,Page.RANK,service.rank)

	# The guard uses ordinary paths and needs between assignments. The
	# final tick of each job still runs guard.complete in resident order.
	func ordinary_duty() -> bool:
		return state_page!=null and service.joined<0 and service.alert==Army.CALM and (task==ROAM or task==IDLE or task==REST or task==DRINK or task==EAT or task==EAT_GRAIN)

	func predict(batch:Motion,nav:Trails,terrain:Eco.Basin):
		if waypoint>=path.size() or cargo!=EMPTY or age<3 or service.alert!=Army.CALM: return
		if service.unit and not ordinary_duty(): return
		if age<13 and not Motion.has_stride: return
		if task==DRINK or task==EAT or task==EAT_GRAIN:
			batch.needs+=1
		elif task!=ROAM:
			if not Motion.has_stride or booked or peer>=0: return
			# Resource and building orders can be invalidated between edges.
			# Leave their first step (including _invalid) on the owner.
			if task==PICK or task==CHOP or task==MINE or task==BUILD:
				if travel==0.: return
			elif task not in [REST,PLOW,GET_SEED,FILL,REAP,TAKE_WOOD,TAKE_STONE,CRAFT]: return
			batch.duties+=1
		if age<13: batch.children+=1
		edge_task=task
		future=batch
		edge_start=cell
		edge_end=Vector2i(path[waypoint])
		record=batch.push(cell,edge_end,pace,age>=Family.SENIOR,rate,travel,appetite,thirst,energy,nav,terrain,task,age<13)
		if state_page: state_page.link(state_slot,record)
		else: sample=record+Motion.HEADER

	# Called only for a validated adult forecast. C++ has already set the
	# final height, previous position, needs and travel for this step.
	func arrive(batch:Motion,nav:Trails,terrain:Eco.Basin):
		var dest:=edge_end
		nav.complete_edge(cell,dest)
		cell=dest
		waypoint+=1
		if waypoint>=path.size():
			future=null
			return
		if task!=ROAM and task!=EAT and task!=EAT_GRAIN and task!=DRINK and task!=REST:
			future=null
			predict(batch,nav,terrain)
			return
		if task==REST: batch.duties+=1
		elif task!=ROAM: batch.needs+=1
		future=batch
		edge_start=dest
		edge_end=Vector2i(path[waypoint])
		if terrain.version>1 and not terrain.edits.cells.is_empty():
			var corner:=dest.min(edge_end)
			if terrain._walking_revision!=terrain.edits.revision or terrain._walking_impacts!=terrain.craters.centers.size() or not terrain._walking_patches.has(corner):
				terrain.walking_patch(corner)
		record=batch.enqueue(state_slot,edge_end)
		state_page.link(state_slot,record)

	func predicted_step(nav:Trails,terrain:Eco.Basin,interior_only:=false) -> int:
		if task!=edge_task or service.alert!=Army.CALM or cargo!=EMPTY or age<3 or not future.workers: return ACTIVE
		if service.unit and not ordinary_duty(): return ACTIVE
		var r:=future.records
		var k:=record
		if interior_only and (travel<=0. or sample+Motion.SAMPLE>k+Motion.HEADER+r[k+Motion.HEADER+2]): return ACTIVE
		if cell!=edge_start or waypoint>=path.size() or Vector2i(path[waypoint])!=edge_end: return ACTIVE
		if future.revision!=terrain.edits.revision or future.impacts!=terrain.craters.centers.size(): return ACTIVE
		if (2. if age<13 else float(age>=Family.SENIOR))!=r[k+7] or pace!=r[k+4] or rate!=r[k+8]: return ACTIVE
		if nav.paved.has(edge_end)!=(r[k+5]>0.): return ACTIVE
		if nav.slowdown.get(edge_end,1.)!=r[k+6]: return ACTIVE
		if travel!=r[sample] or appetite!=r[sample+4] or thirst!=r[sample+5] or energy!=r[sample+6]: return ACTIVE
		if travel==0.:
			if not booked and nav.barred.has(edge_end) and not nav.barred.has(cell): return ACTIVE
			if not nav.begin_edge(cell,edge_end): return ACTIVE
			direction=Vector2(edge_end-cell).normalized()
		sample+=Motion.SAMPLE
		previous=current
		travel=r[sample]
		appetite=r[sample+4]
		thirst=r[sample+5]
		energy=r[sample+6]
		if travel>=1.:
			future=null
			return ARRIVED
		var y:=r[sample+2]
		if is_inf(y): y=terrain.walking_height(r[sample+1],r[sample+3])
		current=Vector3(r[sample+1],y,r[sample+3])
		if sample+Motion.SAMPLE>=record+Motion.STRIDE: future=null
		return DONE


	# Keep the hot per-person arithmetic on the instance so the VM can
	# access its members directly. Orders that change town resources
	# still run in the original resident order, in Settlement.advance().
	enum { ACTIVE, DONE, FLEEING, INFANT, ARRIVED }
	func upkeep(hauling:float,network:Trails,ground:Eco.Basin,traffic:Dictionary[Vector2i,int],skills:Trades) -> int:
		if future:
			var predicted:=predicted_step(network,ground)
			if predicted!=ACTIVE: return predicted
			future=null
		previous=current
		appetite=minf(1.,appetite+rate*.00118*(.65 if age<13 else 1.))
		if service.unit:
			if service.joined>=0 and (task==MARCH or task==MEET) and waypoint>=path.size():
				thirst=minf(1.,thirst+rate*.00148)
				energy=maxf(0.,energy-rate*(.00119 if cargo!=EMPTY else .00084))
				return DONE
		elif service.alert!=Army.CALM: return FLEEING
		if age<3 and not booked: return INFANT
		thirst=minf(1.,thirst+rate*.00148)
		if task!=REST:
			energy=maxf(0.,energy-rate*(hauling if cargo!=EMPTY else (.00119 if task==BUILD else .00084)))
		# The current edge is already reserved. Only entering / leaving an
		# edge changes global occupancy; both orders still happen in town order.
		if travel>0. and task!=IDLE and task!=MARCH and waypoint<path.size():
			if cross_edge(Vector2i(path[waypoint]),network,ground,traffic,skills): return ARRIVED
			return DONE
		if task==IDLE and remaining>0:
			remaining-=1
			return DONE
		# These tasks have no trade bonuses. Keep the last tick in _work
		# for meal reservations, drinking and bridge construction.
		if remaining>1 and waypoint>=path.size() and plot<0 and (task==ROAM or task==DRINK or task==EAT or task==EAT_GRAIN):
			remaining-=1
			return DONE
		return ACTIVE

	func cross_edge(dest:Vector2i,nav:Trails,terrain:Eco.Basin,steps:Dictionary[Vector2i,int],trades:Trades,cadence:=1.) -> bool:
		var speed:=pace*cadence*(.72 if cargo!=EMPTY else 1.)
		if service.alert==Army.FLEE or service.alert==Army.EXILE: speed*=1.6
		elif task==FETCH or task==DOUSE: speed*=1.45
		if task>=MIGRATE: speed*=1.+.025*steps.get(dest,0)
		if nav.paved.has(dest): speed*=1.25
		if not nav.slowdown.is_empty(): speed*=nav.slowdown.get(dest,1.)
		if age<13 or age>=Family.SENIOR: speed*=.78
		if cargo!=EMPTY and trade==Trades.HAUL: speed*=1.+trades.bonus(self,Trades.HAUL)*.005
		travel+=speed*.1/cell.distance_to(dest)
		if travel<1.:
			var source_index:=nav.index(cell)
			var dest_index:=nav.index(dest)
			if nav.bank[source_index]==0 or nav.bank[dest_index]==0:
				current=Vector3(cell.x,nav.heights[source_index],cell.y).lerp(Vector3(dest.x,nav.heights[dest_index],dest.y),travel)
			else:
				var at:=Vector2(cell).lerp(Vector2(dest),travel)
				current=Vector3(at.x,terrain.walking_height(at.x,at.y),at.y)
			return false
		return true

	func walking() -> bool: return waypoint<path.size()
	func activity() -> String:
		if bridge_work and task==ROAM: return "Hacia el puente" if walking() else "Construye el puente"
		var duty:=service.caption(task==ROAM)
		if not duty.is_empty(): return duty
		if age<3: return "Con su familia" if booked else "En la cuna"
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
	if eco.map.version>1 and eco.map.channels.is_empty(): return true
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
var _voyage_grain:=0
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
	guard.checked.x=-1
	if p.id==guard.captain: guard.fallen(self,p)
	if p.state_page: p.attach_state(null,-1)
	state_dirty=true
	family.widows.erase(p.id)
	p.due=0
	if p.service.unit: tech.release(self,p.id)
	trades.settle(self,p)
	if p.partner>=0:
		if people[p.partner].due>0: family.widows[p.partner]=p.id
		people[p.partner].partner=-1
		p.partner=-1
	_release(p)
	nav.occupied[nav.index(p.cell)]-=1
	p.alive=false
	if family.names_used.erase(p.first_name):
		family.names_used.erase(-2)
		family.names_used.erase(-3)
	p.died=family.clock
	# Births append increasing IDs and migrants are sorted on arrival.
	# Keep that order without a linear search for every casualty in a wave.
	var index:=living.bsearch_custom(p,func(a:Person,b:Person): return a.id<b.id)
	if index<living.size() and living[index]==p: living.remove_at(index)
	else: living.erase(p)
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
	if _supply_base and (_uses_supply(job) or _uses_supply(p.task) or p.cargo!=EMPTY): _supply_base=0
	p.task=job
	p.path=route
	p.waypoint=1
	p.remaining=duration
	p.objective=dest
	wards.reserve(dest)
	if _indexed and job in [PICK,CHOP,MINE,TAKE_WOOD,TAKE_STONE,GET_SEED,REAP] and p not in _carriers:
		_carriers.append(p)
	return true

func _uses_supply(job:int) -> bool:
	return job==PICK or job==CHOP or job==MINE or job==DELIVER or job==TAKE_WOOD or job==TAKE_STONE

func _release(p:Person):
	if _supply_base and (_uses_supply(p.task) or p.cargo!=EMPTY): _supply_base=0
	p.future=null
	p.bridge_work=false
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
		_job_tick=-1
	p.source=-1
	if p.task==BUILD:
		huts[p.hut].builder=-1
		_job_tick=-1
	if claims.get(p.objective,-1)==p.id: claims.erase(p.objective)
	p.reserved=0
	p.plant=null
	p.objective=Site.NONE
	p.sheltered=false
	# Several walkers can share an immutable itinerary. Cancelling a
	# worker's order must not clear the next edge of an unrelated walker.
	p.path=PackedVector2Array()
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

func _available_yield(c:Vector2i,good:int) -> int:
	if claims.has(c): return -1
	if good==STONE: return eco.stone_yield(c) if eco.stones.has(c) else -1
	var tree:Eco.Plant=eco.trees.get(c)
	if not tree: return -1
	if good==WOOD:
		if tree.stage<2 or not Eco.FRUIT[tree.kind].is_empty(): return -1
		return tree.timber()
	return mini(3,tree.fruit-tree.reserved) if tree.fruit>tree.reserved else -1

func _resource(p:Person,good:int,site_id:int,from_plaza:=false) -> bool:
	# Consider accessible work positions on the four sides of each source.
	var dest:=site.store if good==FRUIT else huts[site_id].door
	var start:=site.store if from_plaza else dest
	# The local survey follows walkable neighbours. The distant search at
	# a depot also filters by its region. Skip both when every candidate
	# would fail the same expedition check, preserving pioneer fallbacks.
	if not nav.walkable(p.cell): return false
	if not nav.altered.is_empty():
		# A flooded depot cannot accept deliveries. Don't survey thousands
		# of trees from a disconnected destination for each idle worker.
		if not nav.walkable(dest) or nav.regions[nav.index(dest)]!=nav.regions[nav.index(p.cell)]: return false
		if _updating and _survey_left<=0: return false
	if (depot>=0 or good==FRUIT) and nav.walkable(start) and nav.regions[nav.index(p.cell)]!=nav.regions[nav.index(start)]:
		return false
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
	if good==WOOD and depot>=0 and (timber_for_settlers or living.size()>family.beds(self,false)): budget=4000
	var key:=Vector4i(start.x,start.y,budget,good)
	var cached:=_previously_empty(key,good)
	if not cached and _updating and not nav.altered.is_empty(): _survey_left-=1
	var box:=Rect2i(start,Vector2i.ONE)
	var edge:={}
	var perimeter:=PackedInt32Array()
	if not cached and _updating and budget>=1000 and Motion.available and living.size()>=Page.MIN_RESIDENTS:
		perimeter=nav.survey(key,eco.stones if good==STONE else eco.trees,tick)
	if not perimeter.is_empty():
		box=box.expand(Vector2i(perimeter[0],perimeter[1])).expand(Vector2i(perimeter[2],perimeter[3]))
		# Finish the same set of adjacent cells as the sequential search,
		# including all sides of the first successful position after 45.
		var stop:=budget
		for k in range(4,perimeter.size(),5):
			var visited:=perimeter[k+4]
			if visited>stop: break
			var c:=Vector2i(perimeter[k],perimeter[k+1])
			edge[c]=true
			var amount:=_available_yield(c,good)
			if amount<0: continue
			var pos:=Vector2i(perimeter[k+2],perimeter[k+3])
			var cost:=p.cell.distance_to(pos)+pos.distance_to(dest)*.9-amount*.66
			if cost<score:
				score=cost
				chosen=c
				stand=pos
				stop=maxi(46,visited)
	while not cached and perimeter.is_empty() and i<pending.size() and i<budget:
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
			if not (eco.stones.has(c) if good==STONE else eco.trees.has(c)): continue
			edge[c]=true
			var yield_amount:=_available_yield(c,good)
			if yield_amount<0: continue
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
		if not civic_supply and not founding and not timber_for_settlers and living.size()<=family.beds(self,false): return false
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

# During a town update only a small subset can have deliveries or farm
# reservations. Keep live references so a cancellation, pickup or delivery
# is immediately visible to the next worker. Outside the update use the
# full list, since convoys and migrations also change cargo and membership.
var _updating:=false
var _indexed:=false
var _prepared_tick:=-1
var _pending_births:=-1
var _supplies:=PackedFloat64Array()
var _supply_base:=0
var _carriers:Array[Person]=[]

func _logistics() -> Array[Person]:
	if not _updating: return living
	if not _indexed:
		for p in living:
			if p.cargo!=EMPTY or p.task in [PICK,CHOP,MINE,TAKE_WOOD,TAKE_STONE,GET_SEED,REAP]:
				_carriers.append(p)
		_indexed=true
	return _carriers

# Build a single snapshot on demand. A new reservation or a completed
# delivery invalidates it before the next resident can consult it.
func _count_supplies():
	var carriers:=_logistics()
	var data:=PackedFloat64Array()
	data.resize(2+5*carriers.size())
	data[0]=huts.size()
	var j:=2
	for p in carriers:
		data[j]=p.task
		data[j+1]=p.cargo
		data[j+2]=p.hut
		data[j+3]=p.load_count
		data[j+4]=p.reserved
		j+=5
	var result:PackedFloat64Array=ClassDB.class_call_static(Motion.CLASS,&"supplies",data)
	if result.size()!=j+(huts.size()+1)*3 or result[1]!=-1.: return
	_supply_base=j
	_supplies=result
	native_supplies+=1

func incoming(good:int,site_id:int) -> int:
	if _updating and Motion.available and Motion.has_population and good>=FRUIT and good<=STONE and site_id>=-1 and site_id<huts.size():
		if not _supply_base: _count_supplies()
		if _supply_base: return int(_supplies[_supply_base+3*(site_id+1)+good-1])
	var result:=0
	for other in _logistics():
		if other.hut!=site_id or other.task>=MEET: continue
		if other.cargo==good: result+=other.load_count
		elif other.task==[IDLE,PICK,CHOP,MINE][good]: result+=other.reserved
		elif (good==WOOD and other.task==TAKE_WOOD) or (good==STONE and other.task==TAKE_STONE):
			result+=other.reserved
	return result

# One ordered set of alternatives per shared state, not per resident.
# Changes to material reservations invalidate _supply_base in _plan and
# _release. Builders and fields have their own exclusive claims.
enum { JOB_BUILD, JOB_STONE, JOB_WOOD, JOB_STORE_WOOD, JOB_STORE_STONE, JOB_FARM, JOB_END }
static var has_jobs:=Motion.has_population and ClassDB.class_has_method(Motion.CLASS,&"jobs")
var native_jobs:=0
var _jobs:=PackedInt32Array()
var _job_tick:=-1
var _job_supplies:=-1
var _job_damage:=-1
var _job_stock:=Vector2i.ZERO
var _job_grain:=0

func _shared_jobs() -> bool:
	if not _updating or not has_jobs or not Motion.available or living.size()<Motion.MIN_RESIDENTS: return false
	if _job_tick==tick and _supply_base and _job_supplies==native_supplies and _job_damage==damage.revision and _job_stock==stock and _job_grain==grain:
		return true
	if not _supply_base: _count_supplies()
	if not _supply_base: return false
	# Layout shared with native/jobs.hpp. The incoming totals already
	# include claims made by workers earlier in this same turn.
	var harvest:=granary>=0 or (number!=0 and completed>=2 and tick-founded>=8*Family.YEAR)
	var data:=PackedInt32Array([huts.size(),fields.size(),depot,living.size(),specialty,
		grain+imports[GRAIN],seeds,grain_capacity(),granary,int(harvest),_supply_base,
		imports[WOOD],imports[STONE],DEPOT_LIMIT.x,DEPOT_LIMIT.y])
	var j:=data.size()
	data.resize(j+9*huts.size()+2*fields.size()+4*_carriers.size())
	for i in huts.size():
		var h:=huts[i]
		var stack:=stock if i==depot else h.delivered-h.used
		# Finished huts can still supply a depot. Destruction only
		# excludes incomplete sites from construction and deliveries.
		data[j]=-1 if h.stage<4 and damage.leveled(Damage.HOUSE,i) else h.stage
		data[j+1]=h.builder
		data[j+2]=stack.x
		data[j+3]=stack.y
		if h.stage<4:
			var bill:=h.bill()
			var need:=h.total()-h.delivered
			data[j+4]=bill.x
			data[j+5]=bill.y
			data[j+6]=need.x
			data[j+7]=need.y
		data[j+8]=h.beds()-h.shared_beds
		j+=9
	for i in fields.size():
		var f:=fields[i]
		data[j]=f.stage if f.worker<0 and damage.available(Damage.CROP,i) else -1
		data[j+1]=f.output
		j+=2
	for p in _carriers:
		data[j]=p.task
		data[j+1]=p.plot if p.task==REAP else p.source
		data[j+2]=p.reserved
		data[j+3]=p.load_count-1 if p.cargo==GRAIN else 0
		j+=4
	var result:=PackedInt32Array()
	result.resize(11+11*huts.size()+2*fields.size())
	var args:=[data,_supplies,result]
	var end:int=ClassDB.class_call_static(Motion.CLASS,&"jobs",args)
	if end<=JOB_END or end>result.size(): return false
	_jobs=args[2]
	_job_tick=tick
	_job_supplies=native_supplies
	_job_damage=damage.revision
	_job_stock=stock
	_job_grain=grain
	native_jobs+=1
	return true

func _build(p:Person) -> bool:
	var shared:=_shared_jobs()
	for slot in range(_jobs[JOB_BUILD] if shared else 0,_jobs[JOB_STONE] if shared else huts.size()):
		var i:=_jobs[slot] if shared else slot
		var h:=huts[i]
		if not shared and (h.builder!=-1 or not h.ready() or damage.leveled(Damage.HOUSE,i)): continue
		if _plan(p,BUILD,h.door,LABOR[h.stage]-h.labor):
			h.builder=p.id
			p.hut=i
			_job_tick=-1
			return true
	return false

func _material_jobs(p:Person,only:int,store:bool) -> bool:
	var first:=JOB_STORE_WOOD if store else JOB_STONE
	if _jobs[first]==_jobs[first+2]: return false
	for section in range(first,first+2):
		var good:=WOOD if section==JOB_WOOD or section==JOB_STORE_WOOD else STONE
		if only!=EMPTY and good!=only: continue
		for j in range(_jobs[section],_jobs[section+1],2):
			var site_id:=_jobs[j]
			var amount:=_jobs[j+1]
			if site_id<0:
				if _resource(p,good,depot):
					if p.reserved<=amount: return true
					_release(p)
			elif depot<0:
				if _resource(p,good,site_id): return true
			elif _reserve_stack(p,site_id if store else depot,depot if store else site_id,good,amount):
				return true
	return false

func _supply(p:Person,only:=EMPTY) -> bool:
	if _shared_jobs(): return _material_jobs(p,only,false)
	for good in [STONE,WOOD]:
		if only!=EMPTY and good!=only: continue
		for j in huts.size():
			var h:=huts[j]
			if h.stage==4 or damage.leveled(Damage.HOUSE,j): continue
			var required:=h.total()-h.delivered
			var deficit:=required.y if good==STONE else required.x
			if deficit<=0: continue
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
		_plan(p,MEET,port.pier(self) if p.id in port.crew else wards.muster(self,p.id),0)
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
	if p.appetite>.53 and not fruit_day and grain>held_grain+_voyage_grain and _plan(p,EAT_GRAIN,wards.meal(self,p,huts[granary].door if granary>=0 else site.store),16):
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
	# Claim urgent farm work before idle dispersal, even for newcomers.
	if living.size()>=30 and grain-held_grain<12 and p.id%3!=0 and _farm(p): return
	# After a large arrival, let newcomers spread out while the first
	# workers claim resources. Meals, cargo and military orders come first.
	if p.home<0 and p.trips==0 and living.size()>=24:
		_new_seekers+=1
		# A crowd arriving at the same cell can fan out immediately.
		# Rotate long resource surveys across towns until the plaza clears.
		var crowded:=nav.occupied[nav.index(p.cell)]>12
		var surveys:=int((tick+number)%3==0) if crowded else 4
		if _new_seekers>surveys and wards.stroll(self,p): return
	# A short food supply must not monopolize every builder and farmer.
	if living.size()>=24 and huts.size()>completed and p.id%2==0:
		if _build(p) or _supply(p): return
	if living.size()>=12 and p.id%3!=0:
		if p.id%3==1 and _farm(p): return
		if _build(p) or _supply(p): return
		if p.id%3==2 and _store_material(p): return
	var supply:=incoming(FRUIT,-1)
	if pantry-held_meals+supply+grain-held_grain<4 and supply<4 and _resource(p,FRUIT,-1): return
	if specialty==FRUIT and pantry+supply<12 and supply<4 and (p.trade==Trades.FRUIT or pantry<8) and _resource(p,FRUIT,-1): return
	# Keep farming and the housing queue supplied before optional civic works.
	if living.size()>=24 and living.size()>family.beds(self,false):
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
		BUILD: return damage.leveled(Damage.HOUSE,p.hut)
		RAISE: return damage.leveled(Damage.MILL,mill.completed)
		ENGINEER: return works.index>=0 and damage.leveled(Damage.GATE,works.index)
		PICK,CHOP: return not p.plant or not p.plant.alive
		MINE: return not eco.stones.has(p.objective)
	return false

func _move(p:Person):
	var dest:=Vector2i(p.path[p.waypoint])
	var cadence:=1.
	if p.task==MARCH:
		if p.remaining>0:
			p.remaining-=1
			return
		if p.id==guard.captain: cadence=Family.Rules.CAPTAIN_PACE
		elif p.travel==0. and guard.captain>=0:
			# Prefixes depend on each soldier's starting square. Once paths
			# merge, let the captain clear a tile before the next rank enters.
			# Waiting never reserves an edge or cancels one already in use.
			var head:=people[guard.captain]
			if head.task==MARCH and head.walking() and dest==Vector2i(head.path[head.waypoint]): return
	if p.travel==0.:
		# Civilians wait outside the shutter without losing reservations.
		# Defenders must finish pending deliveries before taking their posts.
		if not p.booked and nav.barred.has(dest) and not nav.barred.has(p.cell): return
		if not nav.begin_edge(p.cell,dest):
			_release(p)
			cancellations+=1
			return
		p.direction=Vector2(dest-p.cell).normalized()
	if p.cross_edge(dest,nav,eco.map,steps,trades,cadence): _arrive(p,dest)
	elif pending_motion: p.predict(pending_motion,nav,eco.map)

func _arrive(p:Person,dest:Vector2i):
	var height:=nav.complete_edge(p.cell,dest)
	p.cell=dest
	p.travel=0.
	p.current=Vector3(dest.x,height,dest.y)
	p.waypoint+=1
	if pending_motion: p.predict(pending_motion,nav,eco.map)
	if steps.get(dest,0)<12:
		steps[dest]=steps.get(dest,0)+1
		dirty_steps[dest]=true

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

# Only advance the interior of an edge already reserved by its owner.
# Each chunk writes its own residents and one private queue. No job can
# change routes, touch the terrain cache, assign work or mutate occupancy.
# Replay every boundary and interaction in the original living order.
class InteriorSteps:
	const BLOCK:=1000
	var source:Array[Person]
	var network:Trails
	var ground:Eco.Basin
	var pending:Array[Array]=[]

	func collect(residents:Array[Person],nav:Trails,terrain:Eco.Basin) -> Array[Person]:
		source=residents
		network=nav
		ground=terrain
		for start in range(0,source.size(),BLOCK): pending.append([])
		var group:=WorkerThreadPool.add_group_task(scan,pending.size(),mini(4,pending.size()),true,"Pasos de aldeanos")
		if group<0: return source
		WorkerThreadPool.wait_for_group_task_completion(group)
		var ordered:Array[Person]=[]
		for queue in pending: ordered.append_array(queue)
		return ordered

	func scan(index:int):
		var queue:=pending[index]
		var first:=index*BLOCK
		for i in range(first,mini(first+BLOCK,source.size())):
			var p:=source[i]
			if p.future and p.travel>0. and p.age>=Family.ADULT and not p.booked and p.peer<0:
				if p.predicted_step(network,ground,true)==Person.DONE: continue
			queue.append(p)

# A reshaped coast can invalidate every cached resource survey together.
# A fresh budget per simulation step keeps saves and replays deterministic.
var _survey_left:=0
# Slots are dense and follow living, even when a birth replaces a death
# in the same turn. Append without moving other slots until capacity grows.
func prepare_state():
	if not Motion.available or not Page.available or living.size()<Page.MIN_RESIDENTS:
		if state:
			for p in living:
				if p.state_page: p.attach_state(null,-1)
			state=null
		return
	if state_dirty and state and state.capacity>=living.size():
		# One pass for the whole wave. Keep the forecasts of surviving
		# residents and initialise only new or newly arrived people.
		var rows:=PackedInt32Array()
		rows.resize(living.size())
		for i in living.size():
			var p:=living[i]
			rows[i]=p.state_slot if p.state_page==state else -1
		if state.remap(rows):
			for i in living.size():
				if rows[i]==i: continue
				var p:=living[i]
				if rows[i]<0: p.attach_state(state,i)
				else:
					p.state_slot=i
					p.service.state_slot=i
			state_dirty=false
			return
	if state_dirty or not state or state.capacity<living.size() or state.count>living.size():
		state=Page.new(living.size())
		state_dirty=false
	for i in range(state.count,living.size()): living[i].attach_state(state,i)
	state.count=living.size()

func advance(calendar:Family.Calendar=null):
	tick+=1
	if _prepared_tick!=tick: _pending_births=-1
	# Reserve the next harvest only during an actual departure. Existing
	# meal reservations are honoured; a cancelled voyage frees the grain.
	_voyage_grain=0
	if eco.map.edits.ocean and port.job==port.COLONY and port.phase==port.WAIT:
		var net=guard.network.get_ref()
		if net and net.mode==net.FOUND: _voyage_grain=net.ISLAND_GRAIN
	_new_seekers=0
	_survey_left=2
	var stagger:=living.size()>=192 and not nav.altered.is_empty()
	var assignments:=maxi(12,living.size()/32)
	if eco.map.version>1 and not living.is_empty():
		family.advance(self,calendar)
		if completed>=2:
			for i in fields.size():
				if damage.available(Damage.CROP,i): fields[i].advance()
			_expand()
		_pending_births=-1
	var hauling:=.00091 if mill.active(self,mill.STABLE) else .00119
	_updating=living.size()>=64
	_indexed=_prepared_tick==tick
	if not _indexed: _carriers.clear()
	_supply_base=0
	var ground:=eco.map
	var ordered:=living
	var active:=-1
	if state and (state_dirty or state.count!=living.size() or not Motion.available): prepare_state()
	if Motion.available and living.size()>=Motion.MIN_RESIDENTS:
		pending_motion=Motion.new(ground,native_estimate)
		if state:
			active=state.advance(tick,nav,ground)
			if active>=0:
				native_state_ticks+=1
				native_interiors+=state.queue[state.capacity]
				native_waits+=state.queue[state.capacity+1]
				native_state_workers=maxi(native_state_workers,state.queue[state.capacity+2])
		elif Motion.has_stride and living.size()>=1600 and native_estimate>=96 and not ground.edits.cells.is_empty() and OS.get_processor_count()>=4:
			ordered=InteriorSteps.new().collect(living,nav,ground)
			native_interiors+=living.size()-ordered.size()
	for i in (active if active>=0 else ordered.size()):
		# Low bits identify the remaining operation on the main simulation
		# thread. Arrivals and starts must interleave with ordinary orders.
		var entry:=state.queue[i] if active>=0 else i<<2
		var p:=ordered[entry>>2]
		if entry&1:
			var dest:=p.edge_end
			p.arrive(pending_motion,nav,ground)
			var visits:int=steps.get(dest,0)
			if visits<12:
				steps[dest]=visits+1
				dirty_steps[dest]=true
			native_arrivals+=1
			continue
		if entry&2:
			var dest:=p.edge_end
			var barred:=nav.barred.has(dest) and not nav.barred.has(p.cell)
			if not barred and nav.begin_edge(p.cell,dest):
				p.direction=Vector2(dest-p.cell).normalized()
			else:
				# Keep this turn's needs even if a shutter or a newly
				# placed obstacle stops the first step of the forecast.
				p.current=p.previous
				p.travel=0.
				p.sample-=Motion.SAMPLE
				p.future=null
				if not barred:
					_release(p)
					cancellations+=1
			continue
		var activity:=p.upkeep(hauling,nav,ground,steps,trades)
		if activity==Person.DONE: continue
		if activity==Person.ARRIVED:
			_arrive(p,Vector2i(p.path[p.waypoint]))
			continue
		if activity==Person.FLEEING:
			Evac.advance(self,p)
			continue
		if activity==Person.INFANT:
			# The household feeds infants only from unclaimed supplies.
			if p.appetite>.53 and (grain>held_grain+_voyage_grain or pantry>held_meals):
				if grain>held_grain+_voyage_grain:
					grain-=1
					grain_meals+=1
				else: pantry-=1
				meals+=1
				p.meals+=1
				p.appetite=0.
			continue
		if p.task!=ROAM and p.travel==0. and _invalid(p):
			_release(p)
			cancellations+=1
		if p.task==IDLE:
			if stagger and assignments<=0 and not p.booked and not p.service.unit and p.cargo==EMPTY:
				p.remaining=1+(p.id+tick)%13
			else:
				if Motion.available and Motion.has_population:
					Decisions.choose(self,p)
					native_orders+=1
				else: _choose(p)
				if stagger:
					assignments-=1
					if p.task==IDLE and p.remaining==0: p.remaining=2+p.id%11
		elif p.waypoint<p.path.size(): _move(p)
		elif p.task in [FETCH,DOUSE]: p.remaining=maxi(0,p.remaining-1)
		elif p.task<MEET or p.task>=TRAIN: _work(p)
	if pending_motion:
		if pending_motion.departures:
			pending_motion.publish_arrivals(state,nav,ground)
			if pending_motion.workers: native_departures+=pending_motion.departures
		else:
			pending_motion.publish()
		if state: state.publish(pending_motion)
		if pending_motion.workers:
			native_batches+=1
			native_edges+=pending_motion.count
			native_needs+=pending_motion.needs
			native_duties+=pending_motion.duties
			native_children+=pending_motion.children
			native_workers=maxi(native_workers,pending_motion.workers)
			if pending_motion.workers>1: native_parallel+=1
		native_estimate=pending_motion.count+16
		pending_motion=null
	_updating=false
	_indexed=false
	_carriers.clear()

func grain_capacity() -> int:
	# Completed homes beyond the original four have six storage spaces each.
	return GRANARY_LIMIT+maxi(0,completed-9)*6

func _project() -> int:
	if depot<0 and imports[WOOD]+imports[STONE]>0: return -1
	if fields.is_empty(): return Plan.FIELD
	# Mass arrivals need crops while the builders are still raising the depot.
	if living.size()>=30 and fields.size()<mini(16,ceili(living.size()*.15)) and (plan.project==Plan.FIELD or (plan.project<0 and grain-held_grain<12)):
		return Plan.FIELD
	if completed>=5 and living.size()>=24 and fields.size()<ceili(living.size()*.22) and (plan.project==Plan.FIELD or (grain-held_grain<12 and huts.size()-completed>=2 and plan.project<0)):
		return Plan.FIELD
	var residents:=-1
	var beds:=-1
	if completed<huts.size():
		# Once the lodge has a reserved footprint (slot 4), families can
		# build the first houses while the civic crew finishes the lodge.
		if depot<0 or huts.size()<5: return -1
		residents=family.expected(self,_pending_births)
		beds=family.beds(self,false)
		var missing:=residents-beds
		var projects:=clampi(2+living.size()/50,4,12) if missing>20 else 2
		if huts.size()-completed>=projects or missing<=5*(huts.size()-completed): return -1
		if lodge<0: return HOUSE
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
	if residents<0:
		residents=family.expected(self,_pending_births)
		beds=family.beds(self,false)
	if residents>beds+5 and fields.size()>=3 and (residents>2*beds or fields.size()>=ceili(beds/5.)): return HOUSE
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
	var offset:=p.id%fields.size() if living.size()>=24 else 0
	if _shared_jobs():
		var first:=_jobs[JOB_FARM]
		var end:=_jobs[JOB_END]
		if first==end: return false
		var next:=first
		while next<end and _jobs[next]<offset: next+=2
		for step in range(first,end,2):
			if next==end: next=first
			if _claim_field(p,_jobs[next],_jobs[next+1]): return true
			next+=2
		return false
	var bags:=seeds
	var expected:=grain+imports[GRAIN]
	for other in _logistics():
		if other.task>=MEET: continue
		if other.task==GET_SEED: bags-=1
		if other.task==REAP: expected+=fields[other.plot].output-1
		elif other.cargo==GRAIN: expected+=other.load_count-1
	for step in fields.size():
		var i:=(offset+step)%fields.size()
		var f:=fields[i]
		if f.worker>=0 or not damage.available(Damage.CROP,i): continue
		var job:=IDLE
		match f.stage:
			Field.RAW:
				if expected+f.output>(grain_capacity()-18 if specialty==FRUIT else grain_capacity()): continue
				job=PLOW
			Field.TILLED:
				if bags<=0: continue
				job=GET_SEED
			Field.SOWN: job=FILL
			Field.RIPE:
				# On a crowded riverbank the first field can mature long
				# before a granary fits. Carry one small reserve home.
				if granary<0 and (number==0 or completed<2 or tick-founded<8*Family.YEAR): continue
				if expected+f.output-1>(12 if granary<0 else grain_capacity()): continue
				job=REAP
			_: continue
		if _claim_field(p,i,job): return true
	return false

func _claim_field(p:Person,i:int,job:int) -> bool:
	var f:=fields[i]
	var destination:=f.gate
	var duration:=28
	match job:
		GET_SEED:
			destination=huts[granary].door if granary>=0 else site.store
			duration=8
		FILL:
			destination=wards.water(self,p,f.gate)
			duration=13
		REAP: duration=38
	if not _plan(p,job,destination,duration): return false
	f.worker=p.id
	p.plot=i
	_job_tick=-1
	return true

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
			elif living.size()>=30 and f.harvests==0 and extra_seed<fields.size()-(1 if pioneer else SEED_BAGS):
				# Additional founders collect wild seed on the first tilling.
				extra_seed+=1
				harvested+=1
				seeds+=1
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
	for other in _logistics():
		if other.source==source and other.task==task: available-=other.reserved
	return _reserve_stack(p,source,dest,good,mini(wanted,available))

func _reserve_stack(p:Person,source:int,dest:int,good:int,amount:int) -> bool:
	if amount<=0 or not _plan(p,TAKE_WOOD if good==WOOD else TAKE_STONE,huts[source].door,7): return false
	p.source=source
	p.hut=dest
	p.reserved=mini(6,amount)
	return true

func _store_material(p:Person,only:=EMPTY) -> bool:
	if depot<0: return false
	if _shared_jobs(): return _material_jobs(p,only,true)
	for good in [WOOD,STONE]:
		if only!=EMPTY and good!=only: continue
		var current:=stock.x if good==WOOD else stock.y
		var amount:=current+incoming(good,depot)+imports[good]
		var space:=(DEPOT_LIMIT.x if good==WOOD else DEPOT_LIMIT.y)-amount
		if space<=0: continue
		for i in huts.size():
			if i!=depot and huts[i].stage==4 and _transfer(p,i,depot,good,space): return true
		var target:=20 if good==WOOD else 10
		if living.size()>=24 and living.size()>family.beds(self,false): target=28 if good==WOOD else 14
		if specialty==good: target+=6 if good==WOOD else 4
		if amount>=target: continue
		# Harvest only full loads that can fit, including other workers' claims.
		if _resource(p,good,depot):
			if p.reserved<=space: return true
			_release(p)
	return false
