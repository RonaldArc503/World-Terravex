extends RefCounted

# Sparse bed overrides. The first component is the elevation *before*
# subtracting crater depth. The second is a free surface or DRY, the third
# a material and the fourth marks water connected to a natural watercourse.
enum { WATER, DEEP, SHALLOW, LAND, HILL, MOUNTAIN, RAISE, LOWER, SMOOTH, RESTORE }
const DRY:=-1000.
const EMPTY:=Vector4(0.,DRY,-1.,0.)
const SIDES:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const HISTORY_CELLS:=98304
const HISTORY_STROKES:=36
const FLOW_LIMIT:=384
var ocean:=false
var cells:Dictionary[Vector2i,Vector4]={}
var dirty:Dictionary[Vector2i,bool]={}
var revision:=0
var undo_stack:Array[Dictionary]=[]
var redo_stack:Array[Dictionary]=[]
var _replay:={}
var _reverse:={}
var _keys:Array=[]
var _offset:=0
var _stroke:={}
var _original:Dictionary[Vector2i,PackedFloat32Array]={}
var _flow:Array[Vector2i]=[]
var _queued:Dictionary[Vector2i,bool]={}
var _cursor:=0
var _drawing:=false
var _head:=DRY
var _source:=0.
var _response

func bed_at(map,c:Vector2i) -> float:
	var cut:float=map.craters.depth.get(c,0.)
	if cells.has(c): return cells[c].x-cut
	if ocean: return map.LAKE_LEVEL-5.-cut
	var i:int=map.index(c.x,c.y)
	var d:float=map.margin[i]
	if d<0. and not map.channels.is_empty():
		return map.original_water(c.x,c.y)-.16-minf(3.8,-d*.47)-cut
	return map.base_land(c.x,c.y,d,0.)-cut

func level_at(map,c:Vector2i) -> float:
	if cells.has(c): return cells[c].y
	if ocean: return map.LAKE_LEVEL
	if map.margin[map.index(c.x,c.y)]<0. or map.craters.flood.has(c):
		return map.original_water(c.x,c.y)
	return DRY

func depth_at(map,c:Vector2i) -> float:
	var head:=level_at(map,c)
	return maxf(0.,head-bed_at(map,c)) if head>DRY else 0.

func kind_at(map,c:Vector2i) -> int:
	if cells.has(c): return int(cells[c].z)
	if ocean: return DEEP
	var d:=depth_at(map,c)
	if d>0.: return DEEP if d>3.6 else (SHALLOW if d<=.46 else WATER)
	var i:int=map.index(c.x,c.y)
	return MOUNTAIN if map.geography[i]==map.MOUNTAIN else (HILL if map.geography[i]==map.HILL else LAND)

func _top(map,c:Vector2i) -> float:
	var head:=level_at(map,c)
	return head if head>DRY else bed_at(map,c)

func surface(map,c:Vector2i,dx:float,dz:float) -> float:
	var a:=_top(map,c)
	if dx==0. and dz==0.: return a
	return lerpf(lerpf(a,_top(map,c+Vector2i.RIGHT),dx),
		lerpf(_top(map,c+Vector2i.DOWN),_top(map,c+Vector2i.ONE),dx),dz)

func begin():
	if _drawing: commit()
	_stroke={}
	_head=DRY
	_source=0.
	_drawing=true

func _record(sim,c:Vector2i) -> Array:
	return [cells.get(c,EMPTY),sim.eco.ash.get(c,Vector3i.ZERO),sim.map.craters.flood.get(c,-1.)]

func _remember(sim,c:Vector2i):
	if not _stroke.has(c): _stroke[c]=_record(sim,c)
	if not _original.has(c):
		var m=sim.map
		var j:int=m.index(c.x,c.y)
		_original[c]=PackedFloat32Array([m.margin[j],m.geography[j],m.forest[j],m.fertility[j],m.moisture_map[j],m.habitat[j],m.slope[j],m.plateau[j]])

func commit():
	_drawing=false
	if _stroke.is_empty(): return
	undo_stack.append(_stroke)
	redo_stack.clear()
	var cost:=0
	for item in undo_stack: cost+=item.size()
	while undo_stack.size()>HISTORY_STROKES or (cost>HISTORY_CELLS and undo_stack.size()>1):
		cost-=undo_stack.pop_front().size()
	_stroke={}

func _rewind(sim,source:Array,target:Array,budget:int) -> bool:
	if _drawing: commit()
	if not _keys.is_empty(): replay(sim)
	if source.is_empty(): return false
	_reset_flow()
	_replay=source.pop_back()
	_reverse={}
	_keys=_replay.keys()
	_offset=0
	target.append(_reverse)
	replay(sim,budget)
	return true

func remaining() -> int:
	return _keys.size()-_offset

func replay(sim,budget:=2147483647):
	if _keys.is_empty(): return
	var changed:Dictionary[Vector2i,bool]={}
	var end:=mini(_offset+budget,_keys.size())
	while _offset<end:
		var c:Vector2i=_keys[_offset]
		_offset+=1
		_reverse[c]=_record(sim,c)
		var prior:Array=_replay[c]
		if prior[0]==EMPTY: cells.erase(c)
		else: cells[c]=prior[0]
		if prior[2]<0.: sim.map.craters.flood.erase(c)
		else: sim.map.craters.flood[c]=prior[2]
		_ash(sim,c,prior[1])
		changed[c]=true
	if remaining()==0:
		_keys.clear()
		_replay={}
		_reverse={}
		_offset=0
	for c in changed:
		if not cells.has(c): _climate(sim.map,c)
	_publish(sim,changed)

func undo(sim,budget:=2147483647) -> bool:
	return _rewind(sim,undo_stack,redo_stack,budget)

func redo(sim,budget:=2147483647) -> bool:
	return _rewind(sim,redo_stack,undo_stack,budget)

func _ash(sim,c:Vector2i,mark:Vector3i):
	if mark==sim.eco.ash.get(c,Vector3i.ZERO): return
	if mark==Vector3i.ZERO or mark.y<=sim.tick: sim.eco.ash.erase(c)
	else:
		sim.eco.ash[c]=mark
		sim.powers._next_expiry=mini(sim.powers._next_expiry,mark.y)
	sim.powers.new_ash.append(c)
	sim.powers.revision+=1
	sim.powers.regrowth+=1

func _climate(m,c:Vector2i):
	var j:int=m.index(c.x,c.y)
	if not cells.has(c):
		if not _original.has(c): return
		var old:=_original[c]
		m.margin[j]=old[0]
		m.geography[j]=int(old[1])
		m.forest[j]=old[2]
		m.fertility[j]=old[3]
		m.moisture_map[j]=old[4]
		m.habitat[j]=int(old[5])
		m.slope[j]=old[6]
		m.plateau[j]=int(old[7])
		_original.erase(c)
		return
	var data:=cells[c]
	var kind:=int(data.z)
	var wet:=kind<=SHALLOW
	var grade:=0.
	var distance:=5.
	var h:=_top(m,c)
	for dir:Vector2i in SIDES:
		var v:=c+dir
		if (level_at(m,v)>DRY)!=wet: distance=1.
		grade=maxf(grade,absf(h-_top(m,v)))
	if not wet and distance>1.:
		for dir:Vector2i in SIDES:
			if level_at(m,c+dir*2)>DRY: distance=2.
	var n:float=m.noise.get_noise_2d(c.x*.073,c.y*.073)
	m.margin[j]=-distance if wet else distance
	m.geography[j]=m.MOUNTAIN if kind==MOUNTAIN else (m.HILL if kind==HILL else m.PLAIN)
	m.moisture_map[j]=1. if wet else clampf(.57+.18*n+.17/distance-.014*h,.18,.96)
	m.forest[j]=0. if wet or kind==MOUNTAIN else clampf(.2+n*.29-.09*grade,.025,.56)
	m.fertility[j]=0. if wet or kind==MOUNTAIN else clampf(.78+.19*n-.18*grade,.25,1.)
	m.habitat[j]=m.RIPARIAN if wet or distance<=2. else (m.HIGHLAND if kind==MOUNTAIN else m.PRAIRIE)
	m.slope[j]=grade
	m.plateau[j]=0

func _publish(sim,changed:Dictionary,loading:=false):
	if changed.is_empty(): return
	revision+=1
	var halo:Dictionary[Vector2i,bool]={}
	for c:Vector2i in changed:
		dirty[c]=true
		_climate(sim.map,c)
		for direction:Vector2i in SIDES:
			var v:=c+direction
			if cells.has(v) and not changed.has(v): halo[v]=true
	for c in halo:
		dirty[c]=true
		_climate(sim.map,c)
	if not _response: _response=load("res://simulation/terrain_response.gd")
	_response.apply(sim,changed,loading)

func plan_water(sim,weights:Dictionary):
	# Pick a single outlet before splitting a stamp into frame-sized chunks.
	# A high first sample on a ridge must not flood an entire low island.
	if _head>DRY: return
	var m=sim.map
	var basin:=INF
	var outlet:=INF
	for c:Vector2i in weights:
		if not sim.nav.area.has_point(c) or weights[c]<=0.: continue
		var sea:float=m.original_water(c.x,c.y)
		if level_at(m,c)==DRY:
			basin=minf(basin,clampf(bed_at(m,c)-.72,sea,sea+7.))
		for v:Vector2i in [c,c+Vector2i.UP,c+Vector2i.LEFT,c+Vector2i.RIGHT,c+Vector2i.DOWN]:
			if v!=c and weights.has(v): continue
			var level:=level_at(m,v)
			if level==DRY: continue
			var source:=cells[v].w if cells.has(v) else 1.
			if source<_source: continue
			if source>_source: outlet=INF
			_source=source
			outlet=minf(outlet,level)
			if ocean and source==1.:
				_head=m.LAKE_LEVEL
				return
	if outlet<INF: _head=outlet
	elif basin<INF: _head=basin

func _shape(m,c:Vector2i,tool:int,strength:float,brush:float) -> Vector4:
	var base:=bed_at(m,c)
	var head:=level_at(m,c)
	var sea:float=m.original_water(c.x,c.y)
	var kind:=kind_at(m,c)
	var cut:float=m.craters.depth.get(c,0.)
	var anchor:=cells[c].w if cells.has(c) else float(head>DRY)
	var n:float=m.noise.get_noise_2d(c.x*.093+6.,c.y*.087)
	var high:float=m.noise.get_noise_2d(c.x*.24,c.y*.26)
	var h:=base
	var force:=strength*brush
	if tool<=SHALLOW:
		head=_head
		anchor=_source
		var depth:=1.04+2.12*force if tool==WATER else (4.1+3.9*force if tool==DEEP else .09+.44*force)
		h=head-depth*(1.+n*.13)
		if kind==tool and _stroke.has(c): h=minf(base,h)
		kind=tool
	elif tool==LAND:
		h=maxf(sea+.51+.48*force+n*.17+.055*high,head+.38)
		head=DRY
		kind=LAND
		anchor=0.
	elif tool in [HILL,MOUNTAIN]:
		var rock:=tool==MOUNTAIN
		var height:float=(7.8+n*2.8+high*1.1 if rock else 2.18+n*.54)
		h=maxf(sea+.4,base)+height*force
		head=DRY
		kind=MOUNTAIN if rock or kind==MOUNTAIN else HILL
		anchor=0.
	elif tool in [RAISE,LOWER,SMOOTH]:
		if tool==SMOOTH:
			var sum:=0.
			for d:Vector2i in SIDES: sum+=bed_at(m,c+d)
			h=lerpf(base,sum*.25,force*.85)
		else: h+=(1. if tool==RAISE else -1.)*force*(1.62+.24*n)
		if head==DRY and h<sea-.04: head=sea
		if head>DRY and h>=head-.035:
			head=DRY
			anchor=0.
		if head>DRY:
			kind=DEEP if head-h>3.6 else (SHALLOW if head-h<=.54 else WATER)
		else: kind=MOUNTAIN if h>sea+5.8 else (HILL if h>sea+1.75 else LAND)
	else:
		# Nature heals a scar without draining a healthy lake.
		if cut!=0.:
			var restored:float=m.base_land(c.x,c.y,m.original_bank(c.x,c.y),0.)
			h=lerpf(base,maxf(restored,sea+.65),minf(1.,force*1.7))
			if h>head and h>sea:
				kind=LAND
				head=DRY
				anchor=0.
	h=clampf(h,-12.,26.)
	return Vector4(h+cut,head,kind,anchor)

func _reset_flow():
	_flow.clear()
	_queued.clear()
	_cursor=0

func _queue(c:Vector2i):
	if _queued.has(c): return
	_queued[c]=true
	_flow.append(c)

func _seed(m,c:Vector2i):
	if level_at(m,c)>DRY: _queue(c)
	else:
		for dir:Vector2i in SIDES:
			var n:=c+dir
			if level_at(m,n)>DRY: _queue(n)

func _flood(sim,c:Vector2i,level:float,anchor:float,changed:Dictionary):
	var m=sim.map
	var h:=bed_at(m,c)
	var cut:float=m.craters.depth.get(c,0.)
	var d:=level-h
	if d<=.035 and level_at(m,c)==DRY: return
	var kind:=DEEP if d>3.6 else (SHALLOW if d<=.54 else WATER)
	if d<=.035:
		# Exposure of a shoal when a higher lake drains into a lower basin.
		kind=LAND
		level=DRY
		anchor=0.
	_remember(sim,c)
	cells[c]=Vector4(h+cut,level,kind,anchor)
	m.craters.flood.erase(c)
	changed[c]=true
	if level>DRY: _queue(c)

func _spill(m,c:Vector2i,head:float) -> bool:
	var bed:=bed_at(m,c)
	if bed>=head-.035: return false
	# An exposed saddle with a free outlet cannot retain a parcel from the
	# upper lake. Otherwise the two shores would wet and dry it forever.
	for d:Vector2i in SIDES:
		var other:=level_at(m,c+d)
		if other>DRY and other<=bed+.035: return false
	return true

# Sources at the original shoreline have precedence. A connection between
# equal ranks drains toward the lower surface. Each queued cell only visits
# its four neighbours; a ridge above the water table stops propagation.
func _propagate(sim,changed:Dictionary,budget:int):
	var m=sim.map
	while _cursor<_flow.size() and budget>0:
		budget-=1
		var c:=_flow[_cursor]
		_cursor+=1
		_queued.erase(c)
		var head:=level_at(m,c)
		if head==DRY: continue
		var anchor:=cells[c].w if cells.has(c) else 1.
		for dir:Vector2i in SIDES:
			var v:=c+dir
			if not sim.nav.area.has_point(v): continue
			var other:=level_at(m,v)
			if other==DRY:
				# Only dug depressions and impact basins may receive a spill.
				# Natural dry slopes above a high river remain its banks.
				if not cells.has(v) and not m.craters.depth.has(v): continue
				if _spill(m,v,head): _flood(sim,v,head,anchor,changed)
				continue
			var b:=cells[v].w if cells.has(v) else 1.
			if absf(head-other)<.001 and anchor==b: continue
			if anchor>b or (anchor==b and head<other-.001):
				if cells.has(v): _flood(sim,v,head,anchor,changed)
			elif cells.has(c):
				_flood(sim,c,other,b,changed)
				break
	if _cursor==_flow.size(): _reset_flow()

func flowing() -> bool:
	return _cursor<_flow.size()

func impact(sim,patch:Array):
	# Craters remain seed-reproducible, while a previously painted shore
	# can change which part of the crater fills. Preserve that exact mask.
	var m=sim.map
	var changed:Dictionary[Vector2i,bool]={}
	for c:Vector2i in patch:
		dirty[c]=true
		if not cells.has(c): continue
		var v:=cells[c]
		if m.craters.flood.has(c): v.y=m.original_water(c.x,c.y)
		if v.y>DRY:
			var depth:float=v.y-v.x+m.craters.depth[c]
			if depth<=.035:
				v.y=DRY
				v.z=LAND
				v.w=0.
			else: v.z=DEEP if depth>3.6 else (SHALLOW if depth<=.54 else WATER)
		cells[c]=v
		changed[c]=true
		_climate(m,c)
		_seed(m,c)
	if not changed.is_empty():
		revision+=1
		var area:Dictionary=sim.nav.reshape(m,changed,false)
		if sim.town: sim.routes.territory.reshape(area)

func settle(sim,budget:=FLOW_LIMIT):
	if not flowing(): return
	var changed:Dictionary[Vector2i,bool]={}
	_propagate(sim,changed,budget)
	if not changed.is_empty():
		if not _drawing and not undo_stack.is_empty():
			undo_stack.back().merge(_stroke)
			_stroke={}
		_publish(sim,changed)

func paint(sim,tool:int,weights:Dictionary,intensity:float) -> bool:
	if sim.map.version<2 or tool<WATER or tool>RESTORE: return false
	if not _drawing: begin()
	var m=sim.map
	var updates:Dictionary[Vector2i,Vector4]={}
	var changed:Dictionary[Vector2i,bool]={}
	var strength:=clampf(intensity,.02,1.)
	if tool<=SHALLOW and _head==DRY: plan_water(sim,weights)
	# Jacobi smoothing reads a single snapshot, independent of scan direction.
	for c:Vector2i in weights:
		if not sim.nav.area.has_point(c): continue
		var amount:=clampf(weights[c],0.,1.)
		if amount==0.: continue
		var data:=_shape(m,c,tool,strength,amount)
		if cells.get(c,EMPTY)==data and tool!=RESTORE and not sim.eco.ash.has(c): continue
		_remember(sim,c)
		updates[c]=data
		changed[c]=true
	for c in updates:
		cells[c]=updates[c]
		m.craters.flood.erase(c)
		if tool in [LAND,RESTORE] or updates[c].y>DRY:
			if sim.wild.fires.erase(c): sim.wild.revision+=1
			sim.wild.ground.erase(c)
			var mark:Vector3i=sim.eco.ash.get(c,Vector3i.ZERO)
			if mark!=Vector3i.ZERO:
				if tool==RESTORE:
					mark.y-=ceili((mark.y-mark.x)*strength*weights[c]*1.5)
					if mark.y<=sim.tick+2: mark=Vector3i.ZERO
				else: mark=Vector3i.ZERO
				_ash(sim,c,mark)
	for c in updates: _seed(m,c)
	_propagate(sim,changed,FLOW_LIMIT)
	_publish(sim,changed)
	if tool==RESTORE:
		for c in updates:
			if posmod(hash(c),11)!=1 or not sim.nav.area.grow(-2).has_point(c): continue
			if not sim.eco.suitable_wild(c) or not sim.nav.site(c): continue
			sim.eco._add(c,sim.eco._grove(c,m.index(c.x,c.y),posmod(hash(c),101)/101.))
			sim.eco.born+=1
	return not changed.is_empty()

func capture(map=null) -> Dictionary:
	var result:={"ocean":ocean,"cells":cells.duplicate()}
	if map and not map.craters.centers.is_empty(): result.flood=map.craters.flood.duplicate()
	if flowing(): result.flow=_flow.slice(_cursor)
	return result

func restore(sim,data) -> bool:
	if not data is Dictionary or not data.get("ocean") is bool or not data.get("cells") is Dictionary: return false
	if data.ocean!=ocean or data.cells.size()>sim.nav.area.get_area(): return false
	var changed:Dictionary[Vector2i,bool]={}
	if data.has("flood"):
		var cuts=sim.map.craters
		if not data.flood is Dictionary or data.flood.size()>cuts.depth.size(): return false
		for c in cuts.flood:
			if not data.flood.has(c): changed[c]=true
		for c in data.flood:
			var time=data.flood[c]
			if not c is Vector2i or not cuts.depth.has(c) or not time is float or not is_finite(time) or time<0.: return false
			if not cuts.flood.has(c): changed[c]=true
		cuts.flood.assign(data.flood)
	for c in data.cells:
		if not c is Vector2i or not sim.nav.area.has_point(c): return false
		var v=data.cells[c]
		if not v is Vector4 or not v.is_finite() or absf(v.x)>50. or v.z<0 or v.z>MOUNTAIN or int(v.z)!=v.z: return false
		if v.w!=0. and v.w!=1.: return false
		if v.z<=SHALLOW:
			if absf(v.y)>35. or v.y<=v.x-sim.map.craters.depth.get(c,0.): return false
		elif v.y!=DRY: return false
		_remember(sim,c)
		cells[c]=v
		if not data.has("flood"): sim.map.craters.flood.erase(c)
		changed[c]=true
	var queue=data.get("flow",[])
	if not queue is Array or queue.size()>sim.nav.area.get_area()*2: return false
	for c in queue:
		if not c is Vector2i or not sim.nav.area.grow(1).has_point(c): return false
		_queue(c)
	_stroke.clear()
	_publish(sim,changed,true)
	return true
