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
var wading:Dictionary[Vector2i,bool]={}
var boardwalk:Dictionary[Vector2i,bool]={}
var deck_gaps:Dictionary[Vector2i,bool]={}
var slowdown:Dictionary[Vector2i,float]={}
var altered:Dictionary[Vector2i,bool]={}
var profiling:=false
var search_us:=0
var routes:=0
var failures:=0
static var has_navigation:=ClassDB.class_exists(&"AmberMotion") and ClassDB.class_has_method(&"AmberMotion",&"navigation")
var native_builds:=0
var native_grids:=0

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
	if map.edits.ocean: return
	for z in range(area.position.y,area.end.y):
		var center:=map.center(z)
		for x in range(area.position.x,area.end.x):
			var i:=index(Vector2i(x,z))
			var d:=map.distance_to_bank(x,z)
			if d<1.64: continue
			heights[i]=map.land(x,z,d,signf(x-center))
			bank[i]=1 if x<center or (map.version>1 and map.channels.is_empty()) else 2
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

func has_deck(c:Vector2i) -> bool:
	return boardwalk.has(c) and bank[index(c)]==0 and not wading.has(c) and walkable(c)

# Foundations and saved roads outlive the terrain underneath.
func historic(c:Vector2i) -> bool:
	return walkable(c) or altered.has(c) or deck_gaps.has(c)

func cut_board(c:Vector2i):
	deck_gaps[c]=true
	costs[index(c)]=0.
	_split(c)
	forget(c,false)
	if whole: whole.set_point_solid(c,true)
	for grid in windows.values():
		if grid.region.has_point(c): grid.set_point_solid(c,true)

func site(c:Vector2i) -> bool:
	return walkable(c) and not wading.has(c) and occupied[index(c)]==0 and not clearings.has(c) and not streets.has(c)

# Refresh the sample points first. A slope belongs to both ends of an
# edge, so it is evaluated only after the complete brush stamp is present.
func reshape(map:Basin,changed:Dictionary,loading:bool) -> Dictionary:
	var patch:Dictionary[Vector2i,bool]={}
	var inner:=area.grow(-1)
	var bounds:=Rect2i()
	for c:Vector2i in changed:
		if not area.has_point(c): continue
		bounds=Rect2i(c,Vector2i.ONE) if patch.is_empty() else bounds.expand(c)
		patch[c]=true
		for dir:Vector2i in DIRS:
			if area.has_point(c+dir): patch[c+dir]=true
		var i:=index(c)
		var d:=map.distance_to_bank(c.x,c.y)
		var edited:=map.edits.cells.has(c)
		wading.erase(c)
		heights[i]=map.height(c.x,c.y)
		if d<(0. if edited else 1.64):
			bank[i]=0
			if edited and map.edits.depth_at(map,c)<=.35: wading[c]=true
		else:
			bank[i]=1 if map.channels.is_empty() or c.x<map.center(c.y) else 2
			var course:=map.lane(c.x)
			if course==1 and c.x>map.channels[course].section(c.y).x: bank[i]=3
			if course==2 and c.x<map.channels[course].section(c.y).x: bank[i]=4
	if patch.is_empty(): return patch
	_journeys.clear()
	failed_lookups.clear()
	_surveys.clear()
	for key in windows.keys():
		if windows[key].region.intersects(bounds.grow(2)): windows.erase(key)
	for c:Vector2i in patch:
		var i:=index(c)
		var edited:=map.edits.cells.has(c)
		var affected:=edited
		var grade:=0.
		var allowed:=inner.has_point(c) and (bank[i]!=0 or wading.has(c))
		if edited and map.edits.kind_at(map,c)==map.edits.MOUNTAIN: allowed=false
		for dir:Vector2i in DIRS:
			var v:=c+dir
			var adjacent:=map.edits.cells.has(v)
			affected=affected or adjacent
			if not allowed: continue
			var j:=index(v)
			if bank[j]==0 and not wading.has(v): continue
			if edited or adjacent or bank[i]==bank[j]:
				grade=maxf(grade,absf(heights[i]-heights[j]))
		var prior:=altered.has(c)
		if affected: altered[c]=true
		else: altered.erase(c)
		if not affected and not prior and not changed.has(c): continue
		grade_at[i]=grade if allowed else INF
		var open:=allowed and grade<=1.03
		costs[i]=(3.5 if wading.has(c) else 1.)+grade*grade*3.8 if open else 0.
		if affected and open: slowdown[c]=.51 if wading.has(c) else 1./(1.+grade*.8)
		else: slowdown.erase(c)
		var passable:=open and not obstacles.has(c)
		if not loading:
			# Mutate the graph one vertex at a time. The label algorithm
			# may only see neighbours whose transitions are complete.
			if passable and regions[i]==0: _join(c)
			elif not passable and regions[i]!=0: _split(c,true)
		if whole:
			if passable and not _islands.is_empty() and whole.is_point_solid(c): _open_island(c)
			whole.set_point_solid(c,not passable)
			whole.set_point_weight_scale(c,maxf(1.,costs[i]))
	return patch

# Only unsuccessful searches. A trunk, building or bridge can change BFS order.
var failed_lookups:Dictionary[Vector4i,Array]={}
static var has_survey:=ClassDB.class_exists(&"AmberMotion") and ClassDB.class_has_method(&"AmberMotion",&"survey")
var native_surveys:=0
var _survey_tick:=-1
var _surveys:Dictionary[Vector4i,PackedInt32Array]={}

# The same depot can receive dozens of requests in one simulation step.
# Share only its walkable perimeter. Claims and yields change between requests.
func survey(key:Vector4i,sources:Dictionary,tick:int) -> PackedInt32Array:
	if _survey_tick!=tick:
		_survey_tick=tick
		_surveys.clear()
	if not has_survey or key.z<1 or key.z>4000: return PackedInt32Array()
	if _surveys.has(key): return _surveys[key]
	var spec:=PackedInt32Array([area.position.x,area.position.y,area.size.x,area.size.y,key.x,key.y,key.z])
	var out:=PackedInt32Array()
	out.resize(4+20*key.z)
	var args:=[spec,costs,heights,obstacles,sources,out]
	var size:int=ClassDB.class_call_static(&"AmberMotion",&"survey",args)
	if size<4 or size>out.size() or (size-4)%5: return PackedInt32Array()
	out=args[5].slice(0,size)
	if _surveys.size()>=32: _surveys.clear()
	_surveys[key]=out
	native_surveys+=1
	return out
# Flooding can split historical regions used by roads and save files.
# Keep an independent connectivity filter only after A* disproves a link.
var _islands:=PackedInt32Array()
var _roots:=PackedInt32Array([0])
# Routes are directional. Keep the exact A* choice, including its tie breaks,
# only until the next topology or cost change. Callers own mutable paths.
const JOURNEY_LIMIT:=512
var _journeys:Dictionary[Vector4i,PackedVector2Array]={}

func invalidate_routes():
	_journeys.clear()
	_islands.clear()
	_roots.resize(1)
	_roots[0]=0

func _root(label:int) -> int:
	while _roots[label]!=label:
		_roots[label]=_roots[_roots[label]]
		label=_roots[label]
	return label

# Zero covers all unexamined components. Opening a tree onto a small,
# isolated pocket should attach just that pocket, not every unknown landmass.
# If the opening is substantial, merge conservatively and let A* decide.
func _attach_pocket(cell:Vector2i,label:int):
	var queue:Array[Vector2i]=[cell]
	_islands[index(cell)]=label
	var i:=0
	while i<queue.size():
		var here:=queue[i]
		i+=1
		for dir:Vector2i in DIRS:
			var v:=here+dir
			if not area.has_point(v) or whole.is_point_solid(v): continue
			var k:=index(v)
			if _root(_islands[k])!=0: continue
			if queue.size()>=64:
				_roots[label]=0
				return
			_islands[k]=label
			queue.append(v)

func _open_island(c:Vector2i):
	# Called immediately before the new cell opens in the global A* grid.
	# A closure needs no union. It can only break an existing path.
	var label:=0
	var unknown:Array[Vector2i]=[]
	for dir:Vector2i in DIRS:
		var v:=c+dir
		if not area.has_point(v) or whole.is_point_solid(v): continue
		var side:=_root(_islands[index(v)])
		if side==0: unknown.append(v)
		elif label==0: label=side
		elif side!=label:
			_roots[maxi(label,side)]=mini(label,side)
			label=mini(label,side)
	if label!=0:
		for v in unknown:
			if _roots[label]==0: break
			if _root(_islands[index(v)])==0: _attach_pocket(v,label)
	_islands[index(c)]=label

func forget(c:Vector2i,opening:=true):
	_surveys.clear()
	if not _journeys.is_empty(): _journeys.clear()
	if opening and whole and not _islands.is_empty() and area.has_point(c) and costs[index(c)]>0.:
		_open_island(c)
	if failed_lookups.is_empty(): return
	for k in failed_lookups.keys():
		if failed_lookups[k][0].has_point(c): failed_lookups.erase(k)

func block(c:Vector2i,solid:bool):
	forget(c,not solid)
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
func _split(c:Vector2i,local_only:=false):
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
	if (local_only or area.size.x>224) and waiting.size()>1:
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
	_surveys.clear()
	if has_navigation:
		var spec:=PackedInt32Array([area.position.x,area.position.y,area.size.x,area.size.y,sizes.size()])
		var scratch:=PackedInt32Array()
		scratch.resize(costs.size())
		var args:=[spec,costs,obstacles,regions,scratch]
		var found:int=ClassDB.class_call_static(&"AmberMotion",&"navigation",args)
		if found>=0:
			regions=args[3]
			if found: sizes.append_array(args[4].slice(0,found))
			native_builds+=1
			return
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
	if has_navigation:
		var spec:=PackedInt32Array([area.position.x,area.position.y,area.size.x,area.size.y])
		var written:int=ClassDB.class_call_static(&"AmberMotion",&"navigation",[spec,costs,obstacles,grid])
		if written==region.get_area():
			native_grids+=1
			return grid
	for z in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var c:=Vector2i(x,z)
			var weight:=costs[index(c)]
			if weight<=0. or obstacles.has(c):
				grid.set_point_solid(c)
			if weight>1.: grid.set_point_weight_scale(c,weight)
	return grid

# A cached journey can be shorter than the cost of passing a request to C++.
# Check both ends once, even on a hit, as terrain can change between queries.
func _connected(a:Vector2i,b:Vector2i) -> bool:
	if not area.has_point(a) or not area.has_point(b): return false
	var from:=(a.y-area.position.y)*area.size.x+a.x-area.position.x
	var to:=(b.y-area.position.y)*area.size.x+b.x-area.position.x
	return regions[from]==regions[to] and costs[from]>0. and costs[to]>0. and not obstacles.has(a) and not obstacles.has(b)

# The founding group sometimes travels farther than a single local window.
func expedition(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not profiling: return _expedition(a,b)
	var start:=Time.get_ticks_usec()
	var result:=_expedition(a,b)
	search_us+=Time.get_ticks_usec()-start
	return result

func _expedition(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not _connected(a,b):
		return PackedVector2Array()
	if not whole:
		invalidate_routes()
		whole=_grid(area)
	var key:=Vector4i(a.x,a.y,b.x,b.y)
	if _journeys.has(key): return _journeys[key].duplicate()
	if not _islands.is_empty() and _root(_islands[index(a)])!=_root(_islands[index(b)]): return PackedVector2Array()
	var route:=whole.get_point_path(a,b)
	if route.is_empty():
		_separate(a,b)
	else:
		if _journeys.size()>=JOURNEY_LIMIT: _journeys.clear()
		_journeys[key]=route.duplicate()
	return route

# The failed A* search proves the endpoints are disconnected. A diagonal
# requires both corners clear, so four neighbours suffice. Explore both
# halves in lockstep. Once the smaller side ends, give it a fresh label.
# The unfinished front aliases the previous label without a second walk.
func _separate(a:Vector2i,b:Vector2i):
	if _islands.is_empty(): _islands.resize(area.get_area())
	var parent:=_root(_islands[index(a)])
	var first:=_roots.size()
	_roots.append(parent)
	_roots.append(parent)
	_islands[index(a)]=first
	_islands[index(b)]=first+1
	var fronts:Array[Array]=[[a],[b]]
	var i:=0
	while true:
		for side in 2:
			var queue:=fronts[side]
			var c:Vector2i=queue[i]
			for dir:Vector2i in DIRS:
				var v:=c+dir
				if not area.has_point(v): continue
				var k:=index(v)
				if _islands[k]>=first or whole.is_point_solid(v): continue
				_islands[k]=first+side
				queue.append(v)
			if i+1==queue.size():
				_roots[first+side]=first+side
				return
		i+=1

func path(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not profiling: return _path(a,b)
	var start:=Time.get_ticks_usec()
	var result:=_path(a,b)
	search_us+=Time.get_ticks_usec()-start
	return result

func _path(a:Vector2i,b:Vector2i) -> PackedVector2Array:
	if not _connected(a,b):
		return PackedVector2Array()
	# Large regions contain hundreds of overlapping search windows. Build one
	# only when needed, from current terrain, bridges and obstacles.
	var key:=_key(a)
	var grid:AStarGrid2D=windows.get(key)
	if not grid:
		var region:=Rect2i(key*STRIDE,Vector2i.ONE*STRIDE).grow(BORDER).intersection(area)
		if not region.has_point(b): return PackedVector2Array()
		grid=_grid(region)
		windows[key]=grid
	elif not grid.region.has_point(b): return PackedVector2Array()
	routes+=1
	var result:=grid.get_point_path(a,b)
	if result.is_empty(): failures+=1
	return result

# Reserve a checked edge without computing the same grid offsets twice.
func begin_edge(a:Vector2i,b:Vector2i) -> bool:
	if not area.has_point(b): return false
	var width:=area.size.x
	var end:=(b.y-area.position.y)*width+b.x-area.position.x
	if costs[end]<=0. or obstacles.has(b): return false
	if a.x!=b.x and a.y!=b.y:
		if not area.has_point(a): return false
		var left:=end+a.x-b.x
		var right:=end+(a.y-b.y)*width
		if costs[left]<=0. or costs[right]<=0. or obstacles.has(Vector2i(a.x,b.y)) or obstacles.has(Vector2i(b.x,a.y)): return false
		occupied[left]+=1
		occupied[right]+=1
	occupied[end]+=1
	return true

# Convert the reserved destination to an occupied cell in place. Removing
# then immediately adding its count is redundant. Return the deck height.
func complete_edge(a:Vector2i,b:Vector2i) -> float:
	var width:=area.size.x
	var end:=(b.y-area.position.y)*width+b.x-area.position.x
	clearings[a]=true
	if a.x!=b.x and a.y!=b.y:
		clearings[Vector2i(a.x,b.y)]=true
		clearings[Vector2i(b.x,a.y)]=true
		occupied[end+a.x-b.x]-=1
		occupied[end+(a.y-b.y)*width]-=1
	occupied[(a.y-area.position.y)*width+a.x-area.position.x]-=1
	clearings[b]=true
	return heights[end]


func edge_clear(a:Vector2i,b:Vector2i) -> bool:
	return walkable(b) and (a.x==b.x or a.y==b.y or (walkable(Vector2i(a.x,b.y)) and walkable(Vector2i(b.x,a.y))))

# Reserve both ends and swept corners until the agent completes this edge.
func reserve(a:Vector2i,b:Vector2i,delta:int):
	occupied[index(b)]+=delta
	if a.x!=b.x and a.y!=b.y:
		occupied[index(Vector2i(a.x,b.y))]+=delta
		occupied[index(Vector2i(b.x,a.y))]+=delta
