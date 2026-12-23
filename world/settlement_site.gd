extends RefCounted

const Eco=preload("res://simulation/ecosystem.gd")
const Trails=preload("res://world/trails.gd")
const FOOTPRINT:=[Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]
const DOOR:=Vector2i(0,2)
const NONE:=Vector2i(999,999)
var eco:Eco
var nav:Trails
var plots:Array[Vector2i]=[]
var water:=NONE
var store:=NONE
var starts:Array[Vector2i]=[]
var springs:Dictionary[int,Array]={}

func _init(world:Eco,empty:=false):
	eco=world
	nav=eco.trails
	if empty: return
	if eco.map.version>1:
		if not _choose(nav.area.end.x-4,.16,.97):
			_choose(nav.area.end.x-4,.84,1.55)
		return
	if not _choose(36,.85,1.28):
		_choose(76,1.12,1.6)

func _choose(radius:int,level:float,reach:float) -> bool:
	springs.clear()
	var candidates:Dictionary[Vector2i,float]={}
	var regional:=eco.map.version>1
	var width:=radius if regional else 30
	for z in range(-radius,radius):
		for x in range(-width,width+1):
			var c:=Vector2i(x,z)
			if not nav.walkable(c): continue
			var i:=nav.index(c)
			var label:=nav.regions[i]
			if nav.sizes[label]<55: continue
			var margin:=eco.map.distance_to_bank(x,z)
			if regional and margin>16.: continue
			if margin<2.8 and absf(nav.heights[i]-eco.map.water_at(x,z))<reach:
				if not springs.has(label): springs[label]=[]
				springs[label].append(c)
			if regional and (margin<3.4 or posmod(x+z,3)!=0): continue
			if not nav.walkable(c+DOOR): continue
			var low:=nav.heights[i]
			var high:=low
			for off:Vector2i in FOOTPRINT:
				var p:=c+off
				if not nav.walkable(p):
					high=INF
					break
				var h:=nav.heights[nav.index(p)]
				low=minf(h,low)
				high=maxf(h,high)
			if high-low<=level and high-nav.heights[nav.index(c+DOOR)]<1.03:
				if regional: candidates[c]=_score(c)+(high-low)*4.
				else: candidates[c]=c.length()*.65+(high-low)*2.
	var choices:Array[Vector2i]=[]
	for c in candidates:
		var label:=nav.regions[nav.index(c)]
		if not springs.has(label): continue
		var nearest:=INF
		for w:Vector2i in springs[label]:
			nearest=minf(nearest,c.distance_to(w))
		if nearest>19: continue
		candidates[c]+=nearest*(.55 if regional else 1.)
		choices.append(c)
	choices.sort_custom(func(a,b):return candidates[a]<candidates[b])
	for a in choices:
		if regional and candidates[a]>=100.: break
		var attempts:=0
		for b in choices:
			if a.distance_squared_to(b)<16 or a.distance_squared_to(b)>88: continue
			if regional and maxi(absi(a.x-b.x),absi(a.y-b.y))<5: continue
			var label:=nav.regions[nav.index(a)]
			if label!=nav.regions[nav.index(b)]: continue
			if regional:
				if attempts>=3: break
				attempts+=1
			# Test the connected area after construction, including its doorways.
			for anchor in [a,b]:
				for off:Vector2i in FOOTPRINT: nav.block(anchor+off,true)
			if _survey(a+DOOR,b+DOOR,springs[label]):
				plots.assign([a,b])
				return true
			for anchor in [a,b]:
				for off:Vector2i in FOOTPRINT: nav.block(anchor+off,false)
			# A reverted split can have a different ID. Only the original
			# water coordinates matter on subsequent attempts.
			springs[nav.regions[nav.index(a)]]=springs[label]
	return false

# Score room for expansion independently of the material check. A nearby
# resource across the river or behind a cliff cannot satisfy the final survey.
func _score(c:Vector2i) -> float:
	var level:=nav.heights[nav.index(c)]
	var space:=0
	var timber:=0
	var food:=0
	var rock:=0
	for dz in range(-9,10):
		for dx in range(-9,10):
			var p:=c+Vector2i(dx,dz)
			if not nav.area.has_point(p) or nav.bank[nav.index(p)]!=nav.bank[nav.index(c)]: continue
			if eco.trees.has(p):
				var tree:=eco.trees[p]
				if Eco.FRUIT[tree.kind].is_empty(): timber+=tree.timber()
				else: food+=tree.fruit
			elif eco.stones.has(p): rock+=eco.stone_yield(p)
			elif nav.walkable(p) and absf(level-nav.heights[nav.index(p)])<.025: space+=1
	var quality:=eco.map.fertility[eco.map.index(c.x,c.y)]
	var supplies:=minf(timber/75.,1.)+minf(rock/20.,1.)+minf(food/16.,1.)
	return -.036*space-6.*quality-4.*supplies+.013*c.length()

func _survey(a:Vector2i,b:Vector2i,sources:Array,colony:=false,maritime:=false) -> bool:
	var label:=nav.regions[nav.index(a)]
	if label==0 or nav.regions[nav.index(b)]!=label or nav.sizes[label]<36: return false
	var link:=nav.expedition(a,b)
	if link.size()>19 or link.is_empty(): return false
	var river:=PackedVector2Array()
	for source:Vector2i in sources:
		if eco.map.version>1 and (a.distance_squared_to(source)>529 or (river.size()>0 and a.distance_to(source)>=river.size())): continue
		if nav.regions[nav.index(source)]!=label: continue
		if eco.map.version>1:
			if not nav.layout.fits(source,Vector2i.ONE,nav.layout.SHORE): continue
			if Rect2i(a-DOOR,Vector2i(2,2)).grow(2).has_point(source) or Rect2i(b-DOOR,Vector2i(2,2)).grow(2).has_point(source): continue
		var route:=nav.expedition(a,source)
		if route.is_empty() or route.size()>24: continue
		if river.is_empty() or route.size()<river.size(): river=route
	if river.is_empty(): return false
	var pending:Array[Vector2i]=[a]
	var visited:Dictionary[Vector2i,bool]={}
	var timber:=0
	var stone:=0
	var orchards:=0
	visited[a]=true
	var i:=0
	var budget:=350 if eco.map.version>1 else 160
	while i<pending.size() and i<budget:
		var pos:=pending[i]
		i+=1
		for dir:Vector2i in Eco.NEAR:
			var c:=pos+dir
			if visited.has(c) or not nav.area.has_point(c): continue
			if nav.walkable(c):
				pending.append(c)
			elif absf(nav.heights[nav.index(pos)]-nav.heights[nav.index(c)])>1.1:
				continue
			elif eco.stones.has(c): stone+=eco.stone_yield(c)
			elif eco.trees.has(c):
				var tree:=eco.trees[c]
				if Eco.FRUIT[tree.kind].is_empty(): timber+=tree.timber()
				elif tree.stage==3: orchards+=1
			visited[c]=true
	if maritime:
		# A landing party carries seed and the first shelter's materials.
		# Small islands still need accessible wood and stone to grow.
		if timber<18 or stone<5 or pending.size()<80: return false
	elif colony:
		if stone<13 or timber<49 or orchards<2: return false
	elif stone<9 or timber<38 or orchards<3: return false
	water=Vector2i(river[-1])
	store=Vector2i(link[link.size()/2])
	# Give the founders breathing room on arrival, on the same connected bank.
	starts.clear()
	for slot in 6:
		var best:=-INF
		var choice:=NONE
		for c in pending:
			if c==a or c==b or c==store or c==water or c in starts: continue
			var spacing:=3.5
			for other in starts: spacing=minf(spacing,c.distance_to(other))
			var score:=spacing-c.distance_to(store)*.29
			if score>best:
				best=score
				choice=c
		if choice==NONE: return false
		starts.append(choice)
	for p in link: nav.clearings[Vector2i(p)]=true
	for p in river: nav.clearings[Vector2i(p)]=true
	# Protect diagonal corners on the drinking route, too. Both adjacent
	# cardinal cells are required by the pathfinder.
	for destination in starts+[water,b,a]:
		var last:=store
		for step in nav.expedition(store,destination):
			var next:=Vector2i(step)
			nav.clearings[next]=true
			nav.clearings[Vector2i(last.x,next.y)]=true
			nav.clearings[Vector2i(next.x,last.y)]=true
			last=next
	return true
