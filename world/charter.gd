extends RefCounted

# Search the connected floodplain in small batches. A candidate is a pair of
# free shelter lots, never a second run of the initial world generator.
const Town=preload("res://simulation/settlement.gd")
const Site=Town.Site
const GAP:=32
const RADIUS:=64
const SIDE:=RADIUS+1
var source:=-1
var cursor:=0
var shortlist:Array[Vector2i]=[]
var scores:=PackedFloat32Array()
var water:Array[Vector2i]=[]
var attempt:=0

func begin(id:int):
	source=id
	cursor=0
	attempt=0
	shortlist.clear()
	scores.clear()
	water.clear()

func _lot(t:Town,c:Vector2i) -> bool:
	var nav:=t.nav
	var gate:=c+Site.DOOR
	if not nav.walkable(gate) or not nav.layout.fits(c,Vector2i(2,2)): return false
	if t.port.job!=t.port.COLONY and nav.regions[nav.index(gate)]!=nav.regions[nav.index(t.site.store)]: return false
	var lo:=INF
	var hi:=-INF
	for off:Vector2i in Site.FOOTPRINT:
		var v:=c+off
		if not nav.site(v): return false
		var height:=nav.heights[nav.index(v)]
		lo=minf(lo,height)
		hi=maxf(hi,height)
	return hi-lo<.19 and absf(hi-nav.heights[nav.index(gate)])<.6

func _sample(t:Town,all:Array,c:Vector2i):
	var nav:=t.nav
	if not nav.walkable(c) or nav.bank[nav.index(c)]==0: return
	var sailing:=t.port.job==t.port.COLONY
	if sailing:
		if not t.port.known(t,c): return
	elif nav.regions[nav.index(c)]!=nav.regions[nav.index(t.site.store)]: return
	var map:=t.eco.map
	var j:=map.index(c.x,c.y)
	var margin:=map.margin[j]
	if margin<3.1 and absf(nav.heights[nav.index(c)]-map.water_at(c.x,c.y))<1.28:
		water.append(c)
		return
	if margin<3.5 or margin>14. or not _lot(t,c): return
	for other:Town in all:
		if c.distance_squared_to(other.site.store)<GAP*GAP: return
	var distance:=c.distance_to(t.site.store)
	if not sailing and distance>RADIUS: return
	var flat:=0
	var trees:=0
	var rock:=0
	var orchard:=0
	for z in range(-8,9,2):
		for x in range(-8,9,2):
			var v:=c+Vector2i(x,z)
			if not nav.area.has_point(v): continue
			if t.eco.trees.has(v):
				if Town.Eco.FRUIT[t.eco.trees[v].kind].is_empty(): trees+=1
				else: orchard+=1
			elif t.eco.stones.has(v): rock+=1
			elif nav.site(v) and absf(nav.heights[nav.index(v)]-nav.heights[nav.index(c)])<.1: flat+=1
	if flat<16: return
	var quality:=flat*.13+map.fertility[j]*10.+mini(trees,6)*.64+mini(rock,3)+mini(orchard,3)-distance*.088-margin*.16
	if sailing: quality+=distance*.12
	var i:=scores.bsearch(-quality)
	scores.insert(i,-quality)
	shortlist.insert(i,c)

func vacant(net,lot:Vector2i) -> bool:
	# Keep both shelter plots, access and meeting point outside other claims.
	for t in net.towns:
		if t.site.store.distance_squared_to(lot)<GAP*GAP: return false
	for y in range(-6,8):
		for x in range(-6,8):
			if net.territory.at(lot+Vector2i(x,y))>=0: return false
	return true

func report(t:Town,net,at:Vector2i) -> String:
	var forest:=0
	var rocks:=0
	var ridge:=false
	var border:=-1
	for y in range(-10,11):
		for x in range(-10,11):
			var c:=at+Vector2i(x,y)
			if not t.nav.area.has_point(c): continue
			if t.eco.trees.has(c): forest+=1
			if t.eco.stones.has(c): rocks+=1
			if t.nav.grade_at[t.nav.index(c)]>.32: ridge=true
			var owner:int=net.territory.at(c)
			if owner>=0 and owner!=t.number: border=owner
	return "%s · %s · %d árboles · %d rocas%s"%[at,"ladera y costa" if ridge else "ribera",forest,rocks," · frontera "+net.Realms.place_name(border) if border>=0 else ""]

func _claim(t:Town,a:Vector2i) -> Site:
	if not _lot(t,a): return null
	var nav:=t.nav
	for offset in [Vector2i(5,0),Vector2i(-5,0),Vector2i(0,5),Vector2i(0,-5),Vector2i(5,3),Vector2i(-5,-3)]:
		var b:Vector2i=a+offset
		if not _lot(t,b): continue
		var sailing:=t.port.job==t.port.COLONY
		var start:=a+Site.DOOR if sailing else t.site.store
		var original:=nav.sizes[nav.regions[nav.index(start)]]
		for anchor in [a,b]:
			for off in Site.FOOTPRINT: nav.block(anchor+off,true)
		var link:=nav.expedition(start,a+Site.DOOR)
		if not link.is_empty() and link.size()<=81 and nav.sizes[nav.regions[nav.index(start)]]==original-8:
			var site:=Site.new(t.eco,true)
			if site._survey(a+Site.DOOR,b+Site.DOOR,water,true):
				site.plots.assign([a,b])
				return site
		for anchor in [a,b]:
			for off in Site.FOOTPRINT: nav.block(anchor+off,false)
		# Nearby lots use the same local resources and water supply.
		if not link.is_empty(): break
	return null

func scan(all:Array) -> Site:
	var t:Town=all[source]
	if cursor<SIDE*SIDE:
		for i in 48:
			var c:=t.site.store+Vector2i(cursor%SIDE,cursor/SIDE)*2-Vector2i.ONE*RADIUS
			if t.port.job==t.port.COLONY:
				# Scan a swath along the explored river, including disconnected banks.
				var span:=t.port.reach.y-t.port.reach.x
				var z:=t.port.reach.x+roundi(float(cursor/SIDE)*span/RADIUS)
				var section:Vector4=t.port.course(t).section(z)
				c=Vector2i(roundi(section.x)+cursor%SIDE-SIDE/2,z)
			_sample(t,all,c)
			cursor+=1
			if cursor>=SIDE*SIDE: break
		return null
	if attempt>=shortlist.size():
		begin(-1)
		return null
	var a:=shortlist[attempt]
	attempt+=1
	return _claim(t,a)
