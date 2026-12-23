extends RefCounted

const Motion=preload("res://simulation/native_motion.gd")
const Nav=preload("res://world/trails.gd")
const Terrain=preload("res://world/basin.gd")
const MIN_RESIDENTS:=768
const BANKS:=Motion.HORIZON+1
static var available:=Motion.has_stride and ClassDB.class_has_method(Motion.CLASS,&"residents") and ClassDB.class_has_method(Motion.CLASS,&"demography") and ClassDB.class_has_method(Motion.CLASS,&"visible_residents") and ClassDB.class_has_method(Motion.CLASS,&"arrivals")

# Shared layout with native/residents.hpp. A row is local to one living
# register. No page holds Person or Settlement references.
enum { ID,TASK,CARGO,AGE,DUE,BIRTHDAY,LIFESPAN,WALKING,GOAL_X,GOAL_Y,
	RATE,PACE,BOOKED,PEER,UNIT,ALERT,PLOT,EDGE_TICK,RECORD,
	CELL_X,CELL_Y,FACE_X,FACE_Y,TRADE,STYLE,SHELTERED,HIT,JOINED,ARMY,GEAR,
	BRIDGE_WORK,XP,RANK,FACTS }
enum { TRAVEL,APPETITE,THIRST,ENERGY,REMAINING,SAMPLE,HOT }
var capacity:int
var count:=0
# Cold inputs change only on orders, service changes and birthdays.
var facts:=PackedFloat64Array()
# These columns are the actual resident state, including between calls.
var live:=PackedFloat64Array()
var current:=PackedVector3Array()
var previous:=PackedVector3Array()
var queue:=PackedInt32Array()
var banks:Array[PackedFloat64Array]=[]
var _paved:Dictionary[Vector2i,bool]={}
var _slowdown:Dictionary[Vector2i,float]={}
var _revision:=-1
var _impacts:=-1
var tick:=0

func _init(n:int):
	capacity=nearest_po2(n)
	facts.resize(capacity*FACTS)
	live.resize(capacity*HOT)
	current.resize(capacity)
	previous.resize(capacity)
	queue.resize(capacity+3)
	for i in BANKS: banks.append(PackedFloat64Array())

func remap(rows:PackedInt32Array) -> bool:
	if not ClassDB.class_has_method(Motion.CLASS,&"remap_residents"): return false
	var args:=[rows,facts,live,current,previous]
	var moved:int=ClassDB.class_call_static(Motion.CLASS,&"remap_residents",args)
	if moved!=rows.size(): return false
	facts=args[1]
	live=args[2]
	current=args[3]
	previous=args[4]
	count=moved
	return true

func change(slot:int,column:int,value:float):
	facts[slot+capacity*column]=value

func set_value(slot:int,column:int,value:float):
	live[slot+capacity*column]=value

func set_current(slot:int,value:Vector3):
	current[slot]=value

func set_previous(slot:int,value:Vector3):
	previous[slot]=value

func forget(slot:int):
	facts[slot+capacity*EDGE_TICK]=-1.

func route(slot:int,walking:bool):
	facts[slot+capacity*WALKING]=float(walking)
	forget(slot)

func locate(slot:int,cell:Vector2i):
	facts[slot+capacity*CELL_X]=cell.x
	facts[slot+capacity*CELL_Y]=cell.y
	forget(slot)

func face(slot:int,direction:Vector2):
	facts[slot+capacity*FACE_X]=direction.x
	facts[slot+capacity*FACE_Y]=direction.y

func target(slot:int,goal:Vector2i):
	facts[slot+capacity*GOAL_X]=goal.x
	facts[slot+capacity*GOAL_Y]=goal.y

func link(slot:int,record:int):
	facts[slot+capacity*EDGE_TICK]=tick
	facts[slot+capacity*RECORD]=record
	live[slot+capacity*SAMPLE]=record+Motion.HEADER

func publish(batch:Motion):
	if batch.workers: banks[tick%BANKS]=batch.records

func census(day:int,slot:int,area:Rect2i) -> PackedFloat64Array:
	var cells:=area.get_area()
	if cells<=0 or cells>262144: return PackedFloat64Array()
	var args:=[PackedFloat64Array([count,slot,day,area.size.x,area.size.y,area.position.x,area.position.y]),facts,PackedFloat64Array()]
	var result:=PackedFloat64Array()
	result.resize(count+4+cells)
	args[2]=result
	var events:int=ClassDB.class_call_static(Motion.CLASS,&"demography",args)
	return args[2] if events>=0 else PackedFloat64Array()

func advance(now:int,nav:Nav,terrain:Terrain) -> int:
	# Keep an exact copy of the two sparse road maps. A change of speed
	# at an existing key must invalidate even if their sizes did not change.
	if tick+1!=now or _revision!=terrain.edits.revision or _impacts!=terrain.craters.centers.size() or _paved!=nav.paved or _slowdown!=nav.slowdown:
		_revision=terrain.edits.revision
		_impacts=terrain.craters.centers.size()
		_paved=nav.paved.duplicate()
		_slowdown=nav.slowdown.duplicate()
		for i in BANKS: banks[i]=PackedFloat64Array()
	tick=now
	banks[now%BANKS]=PackedFloat64Array()
	var area:=nav.area
	var args:=[PackedFloat64Array([count,now,area.position.x,area.position.y,area.size.x,area.size.y]),facts,live,current,previous,queue]
	args.append_array(banks)
	args.append(nav.heights)
	var ordered:int=ClassDB.class_call_static(Motion.CLASS,&"residents",args)
	if ordered<0: return -1
	live=args[2]
	current=args[3]
	previous=args[4]
	queue=args[5]
	return ordered
