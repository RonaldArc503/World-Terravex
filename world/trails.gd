extends RefCounted

# Metre cells are used for queries only. Overlapping search windows keep failed
# searches local even if a new trunk has just cut the last path to a destination.
const Basin = preload("res://world/basin.gd")
var area:Rect2i
const STRIDE := 16
const BORDER := 13
const DIRS := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
var heights:=PackedFloat32Array()
var costs:=PackedFloat32Array()
var grade_at:=PackedFloat32Array()
var bank:=PackedByteArray()
var occupied:=PackedInt32Array()
# Rebuilt from roads, bridge decks, civic spaces and entrances after load.
var layout:=preload("res://world/layout.gd").new()
var barred:Dictionary[Vector2i,bool]={}
var paved:Dictionary[Vector2i,bool]={}
var built:Dictionary[Vector2i,bool]={}
var streets:Dictionary[Vector2i,bool]={}
var regions:=PackedInt32Array()
var sizes:=PackedInt32Array([0])
var unused:Array[int]=[]
var windows:Dictionary[Vector2i,AStarGrid2D]={}
var clearings:Dictionary[Vector2i,bool]={}
var whole:AStarGrid2D
var obstacles:Dictionary[Vector2i,bool]={}
var profiling:=false
var search_us:=0
var routes:=0
var failures:=0

func index(c:Vector2i) -> int:
	return (c.y-area.position.y)*area.size.x+c.x-area.position.x

func _init(map:Basin):
	var limit:=map.extent-8
	area=Rect2i(-limit,-limit,limit*2,limit*2)
	var count:=area.get_area()
	heights.resize(count)
	costs.resize(count)
	grade_at.resize(count)
	grade_at.fill(INF)
	bank.resize(count)
	occupied.resize(count)
	regions.resize(count)
	for z in range(area.position.y,area.end.y):
		var center:=map.center(z)
		for x in range(area.position.x,area.end.x):
			var i:=index(Vector2i(x,z))
			var d:=map.distance_to_bank(x,z)
			if d<1.64: continue
			heights[i]=map.land(x,z,d,signf(x-center))
			bank[i]=1 if x<center else 2
			if map.version>1:
				var course:=map.lane(x)
				if course==1 and x>map.channels[course].section(z).x: bank[i]=3
				if course==2 and x<map.channels[course].section(z).x: bank[i]=4
	for z in range(area.position.y+1,area.end.y-1):
		for x in range(area.position.x+1,area.end.x-1):
			var c:=Vector2i(x,z)
			var i:=index(c)
			if bank[i]==0: continue
			var grade:=0.
			for dir:Vector2i in DIRS:
				var other:=index(c+dir)
				if bank[other]==bank[i]:
					grade=maxf(grade,absf(heights[i]-heights[other]))
			grade_at[i]=grade
			if grade<=1.03:
				costs[i]=1.+grade*grade*3.8

func walkable(c:Vector2i) -> bool:
	return area.has_point(c) and costs[index(c)]>0. and not obstacles.has(c)

func site(c:Vector2i) -> bool:
	return walkable(c) and occupied[index(c)]==0 and not clearings.has(c) and not streets.has(c)

# Only unsuccessful searches. A trunk, building or bridge can change BFS order.
var failed_lookups:Dictionary[Vector4i,Array]={}

func forget(c:Vector2i):
	if failed_lookups.is_empty(): return
	for k in failed_lookups.keys():
		if failed_lookups[k][0].has_point(c): failed_lookups.erase(k)

func block(c:Vector2i,solid:bool):
	forget(c)
	if solid:
		obstacles[c]=true
		if regions[index(c)]!=0: _split(c)
	else:
		obstacles.erase(c)
		if walkable(c): _join(c)
	var closed:=solid or costs[index(c)]==0.
	if whole: whole.set_point_solid(c,closed)
	if windows.is_empty(): return
	# Only windows that overlap this cell need to see the change.
	var lo:=_key(c-Vector2i.ONE*BORDER)
	var hi:=_key(c+Vector2i.ONE*BORDER)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var grid:AStarGrid2D=windows.get(Vector2i(x,z))
			if grid: grid.set_point_solid(c,closed)

func _key(c:Vector2i) -> Vector2i:
	return Vector2i(floori(float(c.x)/STRIDE),floori(float(c.y)/STRIDE))

func _label() -> int:
	if unused.is_empty():
		sizes.append(0)
		return sizes.size()-1
	return unused.pop_back()

# A new trunk only splits a region if its previous neighbours can no longer
# reach each other. Stop the flood as soon as all of them meet.
func _split(c:Vector2i):
	var label:=regions[index(c)]
	regions[index(c)]=0
	sizes[label]-=1
	if sizes[label]==0:
		unused.append(label)
		return
	var waiting:Array[Vector2i]=[]
	for dir:Vector2i in DIRS:
		if walkable(c+dir): waiting.append(c+dir)
	# Keep label ordering in the original worlds (up to 240 m).
	if area.size.x>224 and waiting.size()>1:
		_split_large(waiting,label)
		return
	while waiting.size()>1:
		var pending:Array[Vector2i]=[waiting.pop_back()]
		var seen:Dictionary[Vector2i,bool]={}
		seen[pending[0]]=true
		var i:=0
		while i<pending.size():
			var p:=pending[i]
			i+=1
			for dir:Vector2i in DIRS:
				var next:=p+dir
				if seen.has(next) or regions[index(next)]!=label: continue
				seen[next]=true
				waiting.erase(next)
				if waiting.is_empty(): return
				pending.append(next)
		var new_label:=_label()
		for p in pending: regions[index(p)]=new_label
		sizes[new_label]=pending.size()
		sizes[label]-=pending.size()

# A trunk can isolate a tiny pocket from tens of thousands of connected cells.
# Expand one cell per neighbour in lockstep. Fronts that meet share a group.
# Once just one group still has unexplored cells, leave that region in place:
# every other group is closed and can be relabelled from its visited cells.
func _split_large(starts:Array[Vector2i],label:int):
	var queues:Array[Array]=[]
	var owners:Dictionary[Vector2i,int]={}
	var group:=[0,1,2,3]
	var count:=starts.size()
	for j in starts.size():
		queues.append([starts[j]])
		owners[starts[j]]=j
	var cursor:=0
	var keep:=-1
	while true:
		for j in queues.size():
			if cursor>=queues[j].size(): continue
			var cell:Vector2i=queues[j][cursor]
			for step:Vector2i in DIRS:
				var next:=cell+step
				if regions[index(next)]!=label: continue
				if not owners.has(next):
					queues[j].append(next)
					owners[next]=j
					continue
				var other:int=group[owners[next]]
				if other==group[j]: continue
				count-=1
				if count==1: return
				for k in queues.size():
					if group[k]==other: group[k]=group[j]
		cursor+=1
		keep=-1
		for j in queues.size():
			if cursor>=queues[j].size(): continue
			if keep==-1: keep=group[j]
			elif keep!=group[j]:
				keep=-2
				break
		if keep!=-2: break
	if keep<0: keep=group[0]
	var labels:=[0,0,0,0]
	for j in queues.size():
		var id:int=group[j]
		if id==keep: continue
		if labels[id]==0: labels[id]=_label()
		var new_label:int=labels[id]
		for p:Vector2i in queues[j]: regions[index(p)]=new_label
		sizes[new_label]+=queues[j].size()
		sizes[label]-=queues[j].size()

# Removing an obstacle joins all adjacent regions to the largest one.
func _join(c:Vector2i):
	var label:=0
	for dir:Vector2i in DIRS:
		var other:=regions[index(c+dir)]
		if sizes[other]>sizes[label]: label=other
	if label==0: label=_label()
	regions[index(c)]=label
	sizes[label]+=1
	for dir:Vector2i in DIRS:
		var other:=regions[index(c+dir)]
		if other==0 or other==label: continue
		var pending:Array[Vector2i]=[c+dir]
		regions[index(c+dir)]=label
		while not pending.is_empty():
			var p:Vector2i=pending.pop_back()
			for step:Vector2i in DIRS:
				var next:=p+step
				if regions[index(next)]==other:
					regions[index(next)]=label
					pending.append(next)
		sizes[label]+=sizes[other]
		sizes[other]=0
		unused.append(other)

func build():
	for z in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var c:=Vector2i(x,z)
			if not walkable(c) or regions[index(c)]!=0: continue
			var label:=sizes.size()
			var pending:Array[Vector2i]=[c]
			regions[index(c)]=label
			var count:=0
			while not pending.is_empty():
				var current:Vector2i=pending.pop_back()
				count+=1
				for dir:Vector2i in DIRS:
					var next:=current+dir
					if not walkable(next) or regions[index(next)]!=0: continue
					regions[index(next)]=label
					pending.append(next)
			sizes.append(count)

func _grid(region:Rect2i) -> AStarGrid2D:
	var grid:=AStarGrid2D.new()
	grid.region=region
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for z in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var c:=Vector2i(x,z)
			var weight:=costs[index(c)]
			if weight<=0. or obstacles.has(c):
				grid.set_point_solid(c)
			if weight>1.: grid.set_point_weight_scale(c,weight)
	return grid

# The founding group sometimes travels farther than a single local window.
func expedition(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not profiling: return _expedition(a,b)
	var start:=Time.get_ticks_usec()
	var result:=_expedition(a,b)
	search_us+=Time.get_ticks_usec()-start
	return result

func _expedition(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not walkable(a) or not walkable(b) or regions[index(a)]!=regions[index(b)]:
		return PackedVector2Array()
	if not whole: whole=_grid(area)
	return whole.get_point_path(a,b)

func path(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not profiling: return _path(a,b)
	var start:=Time.get_ticks_usec()
	var result:=_path(a,b)
	search_us+=Time.get_ticks_usec()-start
	return result

func _path(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not walkable(a) or not walkable(b) or regions[index(a)]!=regions[index(b)]:
		return PackedVector2Array()
	# Large regions contain hundreds of overlapping search windows. Build one
	# only when needed, from current terrain, bridges and obstacles.
	var key:=_key(a)
	if not windows.has(key):
		var region:=Rect2i(key*STRIDE,Vector2i.ONE*STRIDE).grow(BORDER).intersection(area)
		if not region.has_point(b): return PackedVector2Array()
		windows[key]=_grid(region)
	var grid:=windows[key]
	if not grid.region.has_point(b): return PackedVector2Array()
	routes+=1
	var result:=grid.get_point_path(a,b)
	if result.is_empty(): failures+=1
	return result

func edge_clear(a:Vector2i,b:Vector2i) -> bool:
	return walkable(b) and (a.x==b.x or a.y==b.y or (walkable(Vector2i(a.x,b.y)) and walkable(Vector2i(b.x,a.y))))

# Reserve both ends and swept corners until the agent completes this edge.
func reserve(a:Vector2i,b:Vector2i,delta:int):
	occupied[index(b)]+=delta
	if a.x!=b.x and a.y!=b.y:
		occupied[index(Vector2i(a.x,b.y))]+=delta
		occupied[index(Vector2i(b.x,a.y))]+=delta
