extends RefCounted

# Sea routes are charted separately from the land graph. A completed bridge
# carries walkers above water and does not magically fill the strait.
const NONE:=Vector2i(999,999)
const DIRECTIONS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const DRAFT:=.35
const JETTY:=3
var grid:AStarGrid2D
var revision:=-1
var cuts:=-1

static func is_sea(map) -> bool:
	return map.version>1 and map.channels.is_empty() and (map.edits.ocean or not map.edits.cells.is_empty())

static func afloat(map,c:Vector2i) -> bool:
	var limit:int=map.extent-8
	return c.x>=-limit and c.y>=-limit and c.x<limit and c.y<limit and map.edits.depth_at(map,c)>DRAFT

# Choose a straight approach with enough water for the hull. Shallow beach
# cells can carry the jetty, but a boat cannot arrive on a ford or dry land.
static func mooring(map,c:Vector2i) -> Vector2i:
	if c==NONE or map.edits.depth_at(map,c)>0.: return NONE
	for d:Vector2i in DIRECTIONS:
		if not afloat(map,c+d*JETTY): continue
		if map.edits.depth_at(map,c+d)<=0. or map.edits.depth_at(map,c+d*2)<=0.: continue
		if absf(map.height(c.x,c.y)-map.water_at(c.x+d.x*JETTY,c.y+d.y*JETTY))>1.8: continue
		return c+d*JETTY
	return NONE

static func shore(t,net) -> Vector2i:
	var nav=t.nav
	var m=t.eco.map
	var plaza:Vector2i=t.site.store
	var region:int=nav.regions[nav.index(plaza)]
	if region<=0: return NONE
	var best:=NONE
	var score:=INF
	# Search the reachable shore, even when the original drinking spring was
	# far inland. Keep access to that spring intact for farming and fires.
	var limit:int=mini(m.extent-9,88)
	for radius in range(1,limit+1):
		if radius>score: break
		for offset in range(-radius,radius):
			for d:Vector2i in DIRECTIONS:
				var c:=plaza+d*radius+Vector2i(-d.y,d.x)*offset
				if not nav.area.has_point(c) or nav.boardwalk.has(c): continue
				var i:int=nav.index(c)
				if nav.bank[i]==0 or nav.regions[i]!=region or not nav.walkable(c): continue
				if m.margin[m.index(c.x,c.y)]>1.5: continue
				if not nav.layout.fits(c,Vector2i.ONE,nav.layout.SHORE): continue
				var anchorage:=mooring(m,c)
				if anchorage==NONE: continue
				var blocked:=false
				for other in net.towns:
					if other.culture.dock!=NONE and other.culture.dock.distance_squared_to(c)<64:
						blocked=true
						break
				if blocked: continue
				var delta:Vector2i=(anchorage-c)/JETTY
				for step in range(1,JETTY+1):
					if nav.boardwalk.has(c+delta*step): blocked=true
				if blocked: continue
				var end:=anchorage+delta
				var value:=plaza.distance_to(c)+float(nav.grade_at[i])*6.
				if not afloat(m,end): value+=10.
				for side in [Vector2i(delta.y,-delta.x),Vector2i(-delta.y,delta.x)]:
					if not afloat(m,anchorage+side): value+=4.
				if value>=score: continue
				best=c
				score=value
	if best!=NONE and nav.expedition(plaza,best).is_empty(): return NONE
	return best

func _chart(t):
	var m=t.eco.map
	if grid and revision==m.edits.revision and cuts==m.craters.centers.size(): return
	revision=m.edits.revision
	cuts=m.craters.centers.size()
	if not grid:
		grid=AStarGrid2D.new()
		grid.region=t.nav.area
		grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
		grid.update()
	# Ocean is the default, so unpainted cells require no individual work.
	grid.fill_solid_region(grid.region,not m.edits.ocean)
	grid.fill_weight_scale_region(grid.region,1.)
	if not m.edits.ocean and not m.ponds.is_empty():
		for y in range(grid.region.position.y,grid.region.end.y):
			for x in range(grid.region.position.x,grid.region.end.x):
				if m.margin[m.index(x,y)]>=0.: continue
				var v:=Vector2i(x,y)
				if afloat(m,v): grid.set_point_solid(v,false)
	for c:Vector2i in m.edits.cells:
		if not afloat(m,c): grid.set_point_solid(c,true)
		else:
			grid.set_point_solid(c,false)
			grid.set_point_weight_scale(c,1.6 if m.edits.depth_at(m,c)<.70 else 1.)
	for c:Vector2i in m.craters.flood:
		if grid.region.has_point(c): grid.set_point_solid(c,not afloat(m,c))
	# Keep the bow and oars clear of headlands, including diagonal corners.
	# Use weights so a narrow strait can still be crossed if necessary.
	for c:Vector2i in m.edits.cells:
		if absf(m.margin[m.index(c.x,c.y)])>1.5: continue
		if grid.is_point_solid(c): _avoid_bank(c)
		elif not m.edits.ocean:
			for d:Vector2i in DIRECTIONS:
				var v:=c+d
				if grid.region.has_point(v) and grid.is_point_solid(v): _avoid_bank(v)

func _avoid_bank(c:Vector2i):
	for y in range(-2,3):
		for x in range(-2,3):
			var v:=c+Vector2i(x,y)
			if not grid.region.has_point(v) or grid.is_point_solid(v): continue
			var cost:=6. if x*x+y*y<=2 else 2.4
			if grid.get_point_weight_scale(v)<cost: grid.set_point_weight_scale(v,cost)

func route(t,start:Vector2i,goal:Vector2i) -> PackedVector2Array:
	var m=t.eco.map
	if start==NONE or goal==NONE or start==goal: return PackedVector2Array()
	if not afloat(m,start) or not afloat(m,goal): return PackedVector2Array()
	_chart(t)
	return grid.get_point_path(start,goal)
