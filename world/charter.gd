extends RefCounted

# Search the connected floodplain in small batches. A candidate is a pair of
# free shelter lots, never a second run of the initial world generator.
const Town=preload("res://simulation/settlement.gd")
const Coast=preload("res://simulation/coast.gd")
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
var _land:=PackedInt32Array()
var _terrain:=-1
var _craters:=-1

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
	if not nav.walkable(gate) or nav.wading.has(gate) or nav.boardwalk.has(gate) or not nav.layout.fits(c,Vector2i(2,2)): return false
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
	if margin<3.5 or (margin>14. and not map.channels.is_empty()) or not _lot(t,c): return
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
	var quality:=flat*.13+map.fertility[j]*10.+mini(trees,6)*.64+mini(rock,3)+mini(orchard,3)-distance*.088-minf(margin,14.)*.16
	if sailing: quality+=distance*.12
	var i:=scores.bsearch(-quality)
	scores.insert(i,-quality)
	shortlist.insert(i,c)

# A footbridge changes travel regions, but the far shore is still an island.
# Label dry ground lazily, independently of buildings, trees and bridge decks.
func _islet(t:Town,c:Vector2i) -> int:
	var n:=t.nav
	var m:=t.eco.map
	if _terrain!=m.edits.revision or _craters!=m.craters.centers.size():
		_terrain=m.edits.revision
		_craters=m.craters.centers.size()
		_land.resize(n.bank.size())
		_land.fill(0)
	var start:=n.index(c)
	if _land[start]!=0: return _land[start]
	if n.bank[start]==0: return 0
	var tag:=start+1
	var stack:Array[Vector2i]=[c]
	_land[start]=tag
	while not stack.is_empty():
		var here:Vector2i=stack.pop_back()
		for d:Vector2i in n.DIRS:
			var v:=here+d
			if not n.area.has_point(v): continue
			var i:=n.index(v)
			if n.bank[i]==0 or _land[i]!=0: continue
			_land[i]=tag
			stack.append(v)
	return tag

func _inhabited(t:Town,all:Array,c:Vector2i) -> bool:
	var n:=t.nav
	var label:=n.regions[n.index(c)]
	for other:Town in all:
		if n.regions[n.index(other.site.store)]!=label: continue
		if n.boardwalk.is_empty() or _islet(t,c)==_islet(t,other.site.store): return true
	return false

func vacant(net,lot:Vector2i) -> bool:
	# Keep both shelter plots, access and meeting point outside other claims.
	var home:Town=net.towns[source]
	var maritime:=home.port.job==home.port.COLONY and home.eco.map.channels.is_empty()
	if maritime:
		if _inhabited(home,net.towns,lot+Site.DOOR): return false
	else:
		for t in net.towns:
			if t.site.store.distance_squared_to(lot)<GAP*GAP: return false
	# A lone bridge may already carry this crown's influence onto the
	# island. Its own claims are compatible with founding a daughter town.
	var homeland:int=net.realms.crown_of(source) if maritime else -1
	for y in range(-6,8):
		for x in range(-6,8):
			var owner:int=net.territory.at(lot+Vector2i(x,y))
			if owner>=0 and owner!=homeland: return false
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
	var terrain:="ladera y costa" if ridge else "ribera"
	if t.eco.map.channels.is_empty(): terrain="ladera" if ridge else "llanura"
	return "%s · %s · %d árboles · %d rocas%s"%[at,terrain,forest,rocks," · frontera "+net.Realms.place_name(border) if border>=0 else ""]

func _claim(t:Town,a:Vector2i,shore:=Site.NONE) -> Site:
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
			var sources:=water
			if shore!=Site.NONE:
				sources=[shore]
			elif t.eco.map.channels.is_empty():
				sources=[]
				for z in range(-9,10,2):
					for x in range(-9,10,2):
						var tap:=a+Vector2i(x,z)
						if nav.walkable(tap): sources.append(tap)
			if site._survey(a+Site.DOOR,b+Site.DOOR,sources,true,shore!=Site.NONE):
				site.plots.assign([a,b])
				return site
		for anchor in [a,b]:
			for off in Site.FOOTPRINT: nav.block(anchor+off,false)
		# Nearby lots use the same local resources and water supply.
		if not link.is_empty(): break
	return null

# A harbour on an island has no river coordinate. Survey shores in all
# directions and pair each site with its landing, retaining the pairs in
# the same order in the saved shortlist. Check the actual sea route only
# for the best remaining candidate, not separately for every coastline cell.
func _beach(t:Town,all:Array,shore:Vector2i):
	var n:=t.nav
	var m:=t.eco.map
	var tile:=m.index(shore.x,shore.y)
	if m.margin[tile]<0. or m.margin[tile]>1.5 or not n.walkable(shore) or n.wading.has(shore) or n.boardwalk.has(shore): return
	var label:=n.regions[n.index(shore)]
	if label==0 or n.sizes[label]<80: return
	if _inhabited(t,all,shore): return
	if not n.layout.fits(shore,Vector2i.ONE,n.layout.SHORE): return
	for d:Vector2i in n.DIRS:
		var sea:=shore+d
		if not n.area.has_point(sea) or m.edits.depth_at(m,sea)<=.35: continue
		if absf(n.heights[n.index(shore)]-m.water_at(sea.x,sea.y))>1.45: continue
		for distance in [7,5,10,4]:
			var c:Vector2i=shore-d*distance-Site.DOOR
			if not n.area.grow(-2).has_point(c) or n.regions[n.index(c+Site.DOOR)]!=label or not _lot(t,c): continue
			var quality:=m.fertility[m.index(c.x,c.y)]*6.-shore.distance_to(t.site.store)*.052
			quality+=minf(3.,float(n.sizes[label])/240.)
			var i:=scores.bsearch(-quality)
			if i>=160: return
			scores.insert(i,-quality)
			shortlist.insert(i,c)
			water.insert(i,shore)
			if scores.size()>160:
				scores.resize(160)
				shortlist.resize(160)
				water.resize(160)
			return

func _island(t:Town,all:Array) -> Site:
	var n:=t.nav
	if cursor<SIDE*SIDE:
		# Use the same fractional cursor on every world size and after reload.
		var first:=cursor*n.area.get_area()/(SIDE*SIDE)
		cursor=mini(SIDE*SIDE,cursor+48)
		var end:=cursor*n.area.get_area()/(SIDE*SIDE)
		for i in range(first,end):
			_beach(t,all,n.area.position+Vector2i(i%n.area.size.x,i/n.area.size.x))
		return null
	if attempt>=shortlist.size() or water.size()!=shortlist.size():
		begin(-1)
		return null
	var shore:=water[attempt]
	var lot:=shortlist[attempt]
	attempt+=1
	if not n.walkable(shore) or n.wading.has(shore) or n.boardwalk.has(shore): return null
	var anchorage:=Coast.mooring(t.eco.map,shore)
	if anchorage==Site.NONE or not t.port.navigable(t,Vector2(anchorage)): return null
	return _claim(t,lot,shore)

func scan(all:Array) -> Site:
	var t:Town=all[source]
	if t.port.job==t.port.COLONY and t.eco.map.channels.is_empty(): return _island(t,all)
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
