extends RefCounted

# A link runs from the outer wing to another wing, including both anchors.
# The anchors belong to the original walls. Only a short crossing may be open below.
const Layout=preload("res://world/layout.gd")
const MAX_LENGTH:=40
const MAX_PASS:=4
var plots:=Layout.new()
var roads:={}
var town

func _init(t,net):
	town=t
	var first:Vector2i=t.works.gates[0].cell
	plots.survey=Rect2i(first,Vector2i.ONE)
	for part in t.works.gates:
		for tip in tips(part): plots.survey=plots.survey.expand(tip)
	plots.survey=plots.survey.grow(3)
	plots.rebuild(net.towns,t.number)
	for path in net.roads:
		var prev:=Vector2i(path[0])
		for v in path:
			var c:=Vector2i(v)
			roads[c]=true
			roads[Vector2i(prev.x,c.y)]=true
			roads[Vector2i(c.x,prev.y)]=true
			prev=c

static func tips(g:Dictionary,inset:=0) -> Array[Vector2i]:
	var axis:=Vector2i(g.face.y,-g.face.x)
	var ends:Array[Vector2i]=[]
	if g.left>=2+inset: ends.append(g.cell-axis*(g.left-inset))
	if g.right>=2+inset: ends.append(g.cell+axis*(g.right-inset))
	return ends

static func anchor(g:Dictionary,c:Vector2i) -> bool:
	for k in 3:
		if c in tips(g,k): return true
	return false

func _grid(a:Vector2i,b:Vector2i,exclude:Dictionary) -> AStarGrid2D:
	var n=town.nav
	var zone:int=n.regions[n.index(town.site.store)]
	var grid:=AStarGrid2D.new()
	grid.region=Rect2i(a,Vector2i.ONE).expand(b).grow(6).intersection(n.area)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_MANHATTAN
	grid.update()
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			var c:=Vector2i(x,y)
			var i:int=n.index(c)
			var layout:Layout=plots if plots.survey.has_point(c) else n.layout
			if exclude.has(c) or n.regions[i]!=zone or n.bank[i]==0 or n.grade_at[i]>=.48 or not layout.fits(c,Vector2i.ONE,Layout.SHORE):
				grid.set_point_solid(c)
			elif roads.has(c):
				grid.set_point_weight_scale(c,3.)
			elif n.streets.has(c) or n.occupied[i]>0:
				grid.set_point_solid(c)
			elif c.distance_squared_to(town.site.store)<81:
				grid.set_point_weight_scale(c,2.)
	return grid

func plan(g:Dictionary,other:Dictionary,legacy:=false) -> bool:
	var pairs:=[]
	var exclude:={}
	for part in town.works.gates+[g]:
		for k in range(-part.left,part.right+1):
			exclude[part.cell+town.works.side(part)*k]=true
		for c in part.get("link",[]): exclude[c]=true
	for a in tips(g):
		for b in tips(other):
			var d:Vector2i=(a-b).abs()
			if d.x+d.y<=MAX_LENGTH+1: pairs.append([d.x+d.y,a,b])
	pairs.sort_custom(func(a,b): return a[0]<b[0])
	for pair in pairs:
		var a:Vector2i=pair[1]
		var b:Vector2i=pair[2]
		var grid:=_grid(a,b,exclude)
		# Old wings sometimes overshoot the corner by one or two cells.
		for inset in (3 if legacy else 1):
			for k in range(inset+1):
				var start:Vector2i=a+(g.cell-a).sign()*k
				var end:Vector2i=b+(other.cell-b).sign()*(inset-k)
				if not anchor(g,start) or not anchor(other,end): continue
				grid.set_point_solid(start,false)
				grid.set_point_solid(end,false)
				var path:=grid.get_id_path(start,end)
				grid.set_point_solid(start)
				grid.set_point_solid(end)
				if path.size()<2 or path.size()>MAX_LENGTH+2: continue
				var over:Array[Vector2i]=[]
				for j in range(1,path.size()-1):
					if roads.has(path[j]): over.append(path[j])
				if over.size()>MAX_PASS: continue
				if over.size()>1 and path.find(over[-1])-path.find(over[0])+1!=over.size(): continue
				g.link=path
				g.over=over
				return true
	return false

static func valid(t,g:Dictionary,other:Dictionary,used:Dictionary) -> bool:
	if not g.link is Array or not g.get("over") is Array: return false
	if g.link.size()<2 or g.link.size()>MAX_LENGTH+2 or g.over.size()>MAX_PASS: return false
	for c in g.link:
		if not c is Vector2i or not t.nav.area.has_point(c): return false
	if not anchor(g,g.link[0]) or not anchor(other,g.link[-1]): return false
	var spans:=0
	for j in range(1,g.link.size()):
		var c:Vector2i=g.link[j]
		if c.distance_squared_to(g.link[j-1])!=1: return false
		if j==g.link.size()-1: break
		if used.has(c) or (t.nav.bank[t.nav.index(c)]==0 and not t.nav.altered.has(c)): return false
		if c in g.over:
			if not t.nav.historic(c) or not t.nav.clearings.has(c): return false
			spans+=1
		elif not t.nav.obstacles.has(c) or t.eco.trees.has(c) or t.eco.stones.has(c): return false
		used[c]=true
	return spans==g.over.size()
