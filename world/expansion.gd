extends RefCounted
# Survey a bounded number of footprints per town tick. The best candidate and
# scan cursor are saved, because occupants may move during a survey.
const Eco=preload("res://simulation/ecosystem.gd")
const Site=preload("res://world/settlement_site.gd")
const NONE:=Site.NONE
const FIELD:=4
const MILL:=6
const OVEN:=7
const SILO:=8
const STABLE:=9
const MANOR:=10
const SIZES:=[Vector2i(2,2),Vector2i(3,3),Vector2i(3,2),Vector2i(4,3),Vector2i(4,3),Vector2i(3,3),
	Vector2i(3,3),Vector2i(3,2),Vector2i(2,2),Vector2i(4,3),Vector2i(4,4)]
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

# A rejected cell rules out overlapping lots of this survey only. Obstacles
# and occupation can change before the next call to advance().
var _obstruction:=NONE

func _rating(town,origin:Vector2i,settled:=-1) -> float:
	var eco:Eco=town.eco
	var nav:=eco.trails
	var size:Vector2i=SIZES[project]
	var gate:=origin+Vector2i((size.x-1)/2,size.y)
	var store:Vector2i=town.site.store
	if not nav.walkable(gate) or nav.regions[nav.index(gate)]!=nav.regions[nav.index(store)]: return -INF
	var rect:=Rect2i(origin,size)
	if not nav.area.encloses(rect): return -INF
	var zone:=nav.layout.FIELD if project==FIELD else (nav.layout.MILL if project==MILL else nav.layout.HOUSE)
	var map:=eco.map
	var reserved:=nav.layout.reserved
	var first:=nav.index(origin)
	var margin_index:=map.index(origin.x,origin.y)
	var lo:=INF
	var hi:=-INF
	var soil:=0.
	var distance:=0.
	var tolerance:=.12 if project==FIELD else .24
	for dy in size.y:
		var row:=first+dy*nav.area.size.x
		var terrain:=margin_index+dy*map.stride
		for dx in size.x:
			var c:=origin+Vector2i(dx,dy)
			var index:=row+dx
			var j:=terrain+dx
			if (reserved.get(c,0)&zone or nav.streets.has(c) or nav.costs[index]<=0. or
					nav.occupied[index]!=0 or nav.obstacles.has(c) or map.margin[j]<2.9 or nav.grade_at[index]>.34):
				_obstruction=c
				return -INF
			lo=minf(lo,nav.heights[index])
			hi=maxf(hi,nav.heights[index])
			if hi-lo>tolerance: return -INF
			soil+=map.fertility[j]
			distance+=map.margin[j]
	soil/=rect.get_area()
	distance/=rect.get_area()
	var distance_to_center:=gate.distance_to(store)
	var quality:=-distance_to_center-34.*(hi-lo)
	# Favour short streets, parallel rows of crops and service near the grain.
	var alignment:=0.
	if project==FIELD or project==MILL:
		var nearest:=INF
		for f in town.fields:
			var delta:Vector2i=(origin-f.origin).abs()
			nearest=minf(nearest,gate.distance_to(f.gate))
			if mini(delta.x,delta.y)==0 and maxi(delta.x,delta.y)<=11: alignment=5.
		if not town.fields.is_empty(): quality-=nearest*.66
		if project==MILL: return quality+minf(16.,distance_to_center)*1.45+hi*1.6
		quality-=maxf(0.,10.-distance_to_center)*1.5
	elif project==STABLE:
		return quality-absf(distance_to_center-15.)-gate.distance_to(town.fields[0].gate)*.45
	elif project==MANOR:
		return quality+hi*.65-gate.distance_to(town.huts[town.lodge].door)
	elif project in [OVEN,SILO]:
		return quality*.5-gate.distance_to(town.mill.door(0))*.82-gate.distance_to(town.huts[town.granary].door)*.62
	else:
		for h in town.huts:
			var delta:Vector2i=(origin-h.origin).abs()
			if mini(delta.x,delta.y)==0 and maxi(delta.x,delta.y)<=12:
				alignment=5.
				break
	quality+=alignment
	if town.living.size()>=24:
		# Prefer new neighbourhoods on the outskirts, without excluding small lots.
		if settled<0: settled=mini(town.living.size(),town.family.beds(town)+8)
		var belt:=minf(42. if project==FIELD else 72.,sqrt(float(settled))*2.65)
		quality-=maxf(0.,belt-distance_to_center)*2.8
		if project!=FIELD and settled>=48:
			# Rotate across districts and penalize lots beside crowded blocks.
			var direction:=Vector2.from_angle(town.huts.size()*2.39996)
			quality+=direction.dot(Vector2(gate-store).normalized())*9.
			for h in town.huts:
				quality-=maxf(0.,9.-gate.distance_to(h.door))*2.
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
	nav.layout.add(origin,size,nav.layout.FIELD if project==FIELD else (nav.layout.MILL if project==MILL else nav.layout.HOUSE))
	var last:=store
	for p in route:
		var next:=Vector2i(p)
		nav.clearings[next]=true
		nav.clearings[Vector2i(next.x,last.y)]=true
		nav.clearings[Vector2i(last.x,next.y)]=true
		last=next
	return true

func _reach(settled:int) -> int:
	if project>=MILL: return 22
	return 15 if settled<0 else mini(52 if project==FIELD else 82,ceili(sqrt(float(settled))*3.5)+4)

func advance(town,kind:int) -> Vector2i:
	if town.tick<retry or kind<0: return NONE
	var settled:=mini(town.living.size(),town.family.beds(town)+8) if town.living.size()>=24 else -1
	if kind!=project:
		project=kind
		radius=_reach(settled)
		cursor=0
		best=NONE
		score=-INF
	var side:=radius*2+1
	# The most attractive site can seal a small pocket, including its own
	# door. During a housing shortage, retry from the centre outwards and
	# advance past rejected sites instead of selecting that same site forever.
	var urgent:bool=radius>_reach(settled) and (town.fields.is_empty() or town.living.size()>town.family.beds(town,false))
	var budget:=clampi(side*side/66,56,450) if project!=FIELD else (280 if town.living.size()>=30 and town.grain-town.held_grain<12 else 56)
	var size:Vector2i=SIZES[project]
	_obstruction=NONE
	for n in budget:
		var offset:=Vector2i(cursor%side,cursor/side)
		if urgent:
			offset=Vector2i(_distance(offset.x),_distance(offset.y))
		else: offset-=Vector2i.ONE*radius
		var anchor:Vector2i=town.site.store+offset
		var rating:=-INF if Rect2i(anchor,size).has_point(_obstruction) else _rating(town,anchor,settled)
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
