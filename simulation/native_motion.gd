extends RefCounted
const Terrain=preload("res://world/basin.gd")
const Nav=preload("res://world/trails.gd")

# A batch owns its output until the last walker leaves that edge. Instances
# hold no references to people or towns. Snapshots and saves never need them.
const MIN_RESIDENTS:=384
const HEADER:=14
const SAMPLE:=7
const HORIZON:=10
const STRIDE:=HEADER+(1+HORIZON)*SAMPLE
const CLASS:=&"AmberMotion"
static var available:=ClassDB.class_exists(CLASS)

static var has_population:=available and ClassDB.class_has_method(CLASS,&"orders") and ClassDB.class_has_method(CLASS,&"census") and ClassDB.class_has_method(CLASS,&"supplies")
# Older libraries support adult walks only and have no interior prefix.
static var has_stride:=available and ClassDB.class_has_method(CLASS,&"crowd")

var needs:=0
var duties:=0
var children:=0
var records:=PackedFloat64Array()
var revision:int
var impacts:int
var count:=0
var workers:=0
var departures:=0
var _orders:=PackedInt32Array()

func _init(terrain:Terrain,estimate:int):
	revision=terrain.edits.revision
	impacts=terrain.craters.centers.size()
	records.resize(STRIDE*maxi(8,estimate))

# A confirmed arrival needs only a slot, the new target, and the offset
# of its record. Slots with incompatible jobs still use push() below.
func enqueue(slot:int,dest:Vector2i) -> int:
	var base:=count*STRIDE
	if base==records.size(): records.resize(base*2)
	var k:=departures*4
	if k==_orders.size(): _orders.resize(records.size()/STRIDE*4)
	_orders[k]=slot
	_orders[k+1]=base
	_orders[k+2]=dest.x
	_orders[k+3]=dest.y
	departures+=1
	count+=1
	return base

func publish_arrivals(page,nav:Nav,terrain:Terrain):
	records.resize(count*STRIDE)
	var area:=nav.area
	var spec:=PackedInt32Array([area.position.x,area.position.y,area.size.x,area.size.y,departures,page.tick])
	var patches:Dictionary[Vector2i,PackedFloat64Array]={}
	if revision==terrain._walking_revision and impacts==terrain._walking_impacts:
		patches=terrain._walking_patches
	var args:=[spec,page.facts,page.live,nav.bank,nav.heights,nav.paved,nav.slowdown,patches,records,_orders]
	var finished:int=ClassDB.class_call_static(CLASS,&"arrivals",args)
	# No result is consumed on rejection. Without workers, upkeep falls
	# back to the canonical next step, including the original reservation.
	if finished==departures:
		records=args[8]
		workers=int(records[HEADER+1])

func push(origin:Vector2i,dest:Vector2i,pace:float,senior:bool,rate:float,travel:float,food:float,water:float,energy:float,nav:Nav,terrain:Terrain,task:=0,child:=false) -> int:
	var base:=count*STRIDE
	if base==records.size(): records.resize(base*2)
	count+=1
	records[base]=origin.x
	records[base+1]=origin.y
	records[base+2]=dest.x
	records[base+3]=dest.y
	records[base+4]=pace
	records[base+5]=float(nav.paved.has(dest))
	records[base+6]=nav.slowdown.get(dest,1.)
	records[base+7]=2. if child else float(senior)
	records[base+8]=rate
	var from:=nav.index(origin)
	var to:int=nav.index(dest)
	if nav.bank[from]==0 or nav.bank[to]==0:
		records[base+9]=2.
		records[base+10]=nav.heights[from]
		records[base+11]=nav.heights[to]
	elif terrain.version>1 and not terrain.edits.cells.is_empty():
		var corner:=origin.min(dest)
		var h:=terrain.walking_patch(corner)
		if not h.is_empty():
			records[base+9]=1.
			records[base+10]=h[0]
			records[base+11]=h[1]
			records[base+12]=h[2]
			records[base+13]=h[3]
	records[base+HEADER]=travel
	records[base+HEADER+3]=task
	records[base+HEADER+4]=food
	records[base+HEADER+5]=water
	records[base+HEADER+6]=energy
	return base

func publish():
	if not count: return
	records.resize(count*STRIDE)
	var result=ClassDB.class_call_static(CLASS,&"forecast",records)
	if result is PackedFloat64Array and result.size()==records.size() and result[HEADER+1]>0:
		records=result
		workers=int(records[HEADER+1])
	else:
		# Every reader will fall back to the canonical step.
		available=false
		push_error("No se ha podido generar el lote de movimiento nativo")
