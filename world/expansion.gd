extends RefCounted
# Survey a bounded number of footprints per town tick. The best candidate and
# scan cursor are saved, because occupants may move during a survey.
const Eco=preload("res://simulation/ecosystem.gd")
const Site=preload("res://world/settlement_site.gd")
const NONE:=Site.NONE
const FIELD:=4
const SIZES:=[Vector2i(2,2),Vector2i(3,3),Vector2i(3,2),Vector2i(4,3),Vector2i(4,3),Vector2i(3,3)]
var project:=-1
var cursor:=0
var best:=NONE
var score:=-INF
var radius:=13
var retry:=0
var reviewed:=0

static func door(anchor:Vector2i,kind:int) -> Vector2i:
	var size:Vector2i=SIZES[kind]
	return anchor+Vector2i((size.x-1)/2,size.y)

func _rating(town,origin:Vector2i) -> float:
	var eco:Eco=town.eco
	var nav:=eco.trails
	var size:Vector2i=SIZES[project]
	var gate:=door(origin,project)
	var store:Vector2i=town.site.store
	if not nav.walkable(gate) or nav.regions[nav.index(gate)]!=nav.regions[nav.index(store)]: return -INF
	var rect:=Rect2i(origin,size)
	# Leave a full lane around the entrances and between buildings.
	for h in town.huts:
		if rect.grow(1).intersects(Rect2i(h.origin,SIZES[h.kind])): return -INF
	for f in town.fields:
		if rect.grow(1).intersects(Rect2i(f.origin,SIZES[FIELD])): return -INF
	var lo:=INF
	var hi:=-INF
	var soil:=0.
	var distance:=0.
	var tolerance:=.12 if project==FIELD else .24
	for dy in size.y:
		for dx in size.x:
			var c:=origin+Vector2i(dx,dy)
			if nav.streets.has(c): return -INF
			if town.living.size()>=24:
				if not nav.walkable(c) or nav.occupied[nav.index(c)]!=0: return -INF
			elif not nav.site(c): return -INF
			var index:=nav.index(c)
			var j:=eco.map.index(c.x,c.y)
			if eco.map.margin[j]<2.9 or nav.grade_at[index]>.34: return -INF
			lo=minf(lo,nav.heights[index])
			hi=maxf(hi,nav.heights[index])
			if hi-lo>tolerance: return -INF
			soil+=eco.map.fertility[j]
			distance+=eco.map.margin[j]
	soil/=rect.get_area()
	distance/=rect.get_area()
	var distance_to_center:=gate.distance_to(store)
	var quality:=-distance_to_center-34.*(hi-lo)
	if town.living.size()>=24:
		# Prefer new neighbourhoods on the outskirts, without excluding small lots.
		var belt:=minf(42.,sqrt(float(town.living.size()))*2.65)
		quality-=maxf(0.,belt-distance_to_center)*2.8
	if project==FIELD:
		if soil<.37*minf(1.,eco.map.settings.fertility*.01): return -INF
		var water:=gate.distance_to(town.site.water)
		for well in town.wards.wells: water=minf(water,gate.distance_to(well))
		quality+=soil*34.-water*.48-distance*.18
	else:
		quality-=soil*3.
	return quality

func _reserve(town,origin:Vector2i) -> bool:
	var eco:Eco=town.eco
	var nav:=eco.trails
	var store:Vector2i=town.site.store
	var size:Vector2i=SIZES[project]
	var gate:=door(origin,project)
	var original:=nav.sizes[nav.regions[nav.index(store)]]
	for y in size.y:
		for x in size.x: nav.block(origin+Vector2i(x,y),true)
	var route:=nav.expedition(store,gate)
	# Reject a cut that strands even one previously reachable cell.
	if route.is_empty() or route.size()>radius*2+10 or nav.sizes[nav.regions[nav.index(store)]]!=original-size.x*size.y:
		for y in size.y:
			for x in size.x: nav.block(origin+Vector2i(x,y),false)
		return false
	for y in size.y:
		for x in size.x: nav.clearings.erase(origin+Vector2i(x,y))
	var last:=store
	for p in route:
		var next:=Vector2i(p)
		nav.clearings[next]=true
		nav.clearings[Vector2i(next.x,last.y)]=true
		nav.clearings[Vector2i(last.x,next.y)]=true
		last=next
	return true

func advance(town,kind:int) -> Vector2i:
	if town.tick<retry or kind<0: return NONE
	if kind!=project:
		project=kind
		radius=13 if town.living.size()<24 else mini(48,ceili(sqrt(float(town.living.size()))*2.8)+4)
		cursor=0
		best=NONE
		score=-INF
	var side:=radius*2+1
	# The most attractive site can seal a small pocket, including its own
	# door. During a housing shortage, retry from the centre outwards and
	# advance past rejected sites instead of selecting that same site forever.
	var urgent:bool=radius>(13 if town.living.size()<24 else mini(48,ceili(sqrt(float(town.living.size()))*2.8)+4)) and town.living.size()>town.family.beds(town)
	for n in 38:
		var offset:=Vector2i(cursor%side,cursor/side)
		if urgent:
			offset=Vector2i(_distance(offset.x),_distance(offset.y))
		else: offset-=Vector2i.ONE*radius
		var anchor:Vector2i=town.site.store+offset
		var rating:=_rating(town,anchor)
		cursor+=1
		if urgent and rating>-INF:
			if _reserve(town,anchor):
				project=-1
				return anchor
			# Bound the number of topology checks per tick.
			if cursor<side*side: return NONE
		elif rating>score:
			best=anchor
			score=rating
		if cursor<side*side: continue
		reviewed+=1
		if best!=NONE and _rating(town,best)>-INF and _reserve(town,best):
			var origin:=best
			project=-1
			return origin
		# Keep surveying new land beyond the original village as it grows.
		radius=mini(town.nav.area.size.x,radius+8)
		cursor=0
		score=-INF
		best=NONE
		retry=town.tick+12
		break
	return NONE

static func _distance(index:int) -> int:
	return (index+1)/2 if index%2 else -index/2
