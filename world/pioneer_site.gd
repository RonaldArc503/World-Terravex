extends RefCounted

const Site=preload("res://world/settlement_site.gd")
const Trails=Site.Trails
const MIN_AREA:=36

# The click remains the plaza. Every prospective door and the source of
# drinking water must be on the founder's own side of rivers and cliffs.
static func _lot(nav:Trails,anchor:Vector2i,plaza:Vector2i,region:int) -> bool:
	var gate:=anchor+Site.DOOR
	if not nav.walkable(gate) or nav.regions[nav.index(gate)]!=region: return false
	if not nav.layout.fits(anchor,Vector2i(2,2)): return false
	if Rect2i(anchor,Vector2i(2,2)).grow(2).has_point(plaza): return false
	var low:=INF
	var high:=-INF
	for off:Vector2i in Site.FOOTPRINT:
		var c:=anchor+off
		if not nav.site(c) or nav.regions[nav.index(c)]!=region: return false
		var y:=nav.heights[nav.index(c)]
		low=minf(low,y)
		high=maxf(high,y)
	return high-low<.55 and absf(high-nav.heights[nav.index(gate)])<.8

static func _reserve(nav:Trails,anchor:Vector2i,plaza:Vector2i) -> bool:
	var before:=nav.sizes[nav.regions[nav.index(plaza)]]
	for off:Vector2i in Site.FOOTPRINT: nav.block(anchor+off,true)
	var route:=nav.expedition(plaza,anchor+Site.DOOR)
	if nav.sizes[nav.regions[nav.index(plaza)]]==before-4 and not route.is_empty() and route.size()<=24: return true
	for off:Vector2i in Site.FOOTPRINT: nav.block(anchor+off,false)
	return false

static func survey(eco:Site.Eco,plaza:Vector2i) -> Site:
	var nav:=eco.trails
	var site:=Site.new(eco,true)
	site.store=plaza
	var candidates:Array[Vector2i]=[]
	var grades:Dictionary[Vector2i,float]={}
	for y in range(-14,15):
		for x in range(-14,15):
			var c:=plaza+Vector2i(x,y)
			if not _lot(nav,c,plaza,nav.regions[nav.index(plaza)]): continue
			candidates.append(c)
			grades[c]=c.distance_to(plaza)+nav.grade_at[nav.index(c)]*12.
	candidates.sort_custom(func(a,b): return grades[a]<grades[b])
	for a in candidates:
		if not _reserve(nav,a,plaza): continue
		for b in candidates:
			if Rect2i(a,Vector2i(2,2)).grow(3).intersects(Rect2i(b,Vector2i(2,2))): continue
			if not _reserve(nav,b,plaza): continue
			site.plots.assign([a,b])
			_supply(site)
			return site
		for off:Vector2i in Site.FOOTPRINT: nav.block(a+off,false)
	return null

static func _supply(site:Site):
	var nav:=site.nav
	var plaza:=site.store
	var region:=nav.regions[nav.index(plaza)]
	var best:=INF
	var path:=PackedVector2Array([Vector2(plaza)])
	# Prefer a nearby bank. Inland, settle at a low, damp spring instead.
	for y in range(-20,21):
		for x in range(-20,21):
			var c:=plaza+Vector2i(x,y)
			if not nav.walkable(c) or nav.regions[nav.index(c)]!=region: continue
			if not nav.layout.fits(c,Vector2i.ONE,nav.layout.SHORE): continue
			if Rect2i(site.plots[0],Vector2i(2,2)).grow(2).has_point(c) or Rect2i(site.plots[1],Vector2i(2,2)).grow(2).has_point(c): continue
			var map:=site.eco.map
			var distance:=plaza.distance_to(c)
			if distance<2.: continue
			var bank:=map.distance_to_bank(c.x,c.y)<3.1 and absf(nav.heights[nav.index(c)]-map.water_at(c.x,c.y))<1.28
			var score:=distance if bank else 40.+distance+nav.heights[nav.index(c)]*.75-map.fertility[map.index(c.x,c.y)]*8.
			if score>=best: continue
			var trail:=nav.expedition(plaza,c)
			if trail.is_empty() or trail.size()>26: continue
			best=score
			path=trail
	site.water=Vector2i(path[-1])
	for target:Vector2i in [site.water,site.plots[0]+Site.DOOR,site.plots[1]+Site.DOOR]:
		var last:=plaza
		for step in nav.expedition(plaza,target):
			var c:=Vector2i(step)
			nav.clearings[c]=true
			nav.clearings[Vector2i(last.x,c.y)]=true
			nav.clearings[Vector2i(c.x,last.y)]=true
			last=c
