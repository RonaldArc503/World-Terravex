extends RefCounted

# The span includes two dry abutments. The intervening river cells acquire
# a raised surface, so every pathfinder sees the same bridge as the renderer.
const Trails=preload("res://world/trails.gd")
const FIELDS:=[&"span",&"row"]
var span:=Vector2i.ZERO
var row:=0

func materials() -> Vector2i:
	return Vector2i.ZERO if span==Vector2i.ZERO else Vector2i(5+(span.y-span.x)/2,2)

func center(t) -> Vector3:
	var x:=roundi((span.x+span.y)*.5)
	return t.point(Vector2i(x,row))

func _banks(t,z:int) -> Vector2i:
	var map:Trails.Basin=t.eco.map
	var tap:Vector2i=t.site.water
	var profile:=map.channels[map.lane(tap.x)].section(z)
	return Vector2i(floori(profile.x-profile.y-1.64),ceili(profile.x+profile.z+1.64))

func _suitable(t,z:int,ends:Vector2i) -> bool:
	var n:Trails=t.nav
	var left:=Vector2i(ends.x,z)
	var right:=Vector2i(ends.y,z)
	if ends.y-ends.x>19 or not n.walkable(left) or not n.walkable(right): return false
	if not n.area.has_point(left+Vector2i.LEFT) or not n.area.has_point(right+Vector2i.RIGHT): return false
	var a:=n.index(left)
	var b:=n.index(right)
	if n.bank[a]==0 or n.bank[b]==0 or n.bank[a]==n.bank[b]: return false
	if absf(n.heights[a]-n.heights[b])>1.3: return false
	var water:float=t.eco.map.water_at(ends.x,z)
	if maxf(n.heights[a],n.heights[b])-water>1.75: return false
	if absf(t.eco.map.water_at(ends.x,z+1)-t.eco.map.water_at(ends.x,z-1))>.6: return false
	for x in range(ends.x+1,ends.y):
		var c:=Vector2i(x,z)
		if n.bank[n.index(c)]!=0 or n.costs[n.index(c)]>0. or n.obstacles.has(c): return false
	return true

func _deck(t,restoring:bool):
	var n:Trails=t.nav
	var left:=n.heights[n.index(Vector2i(span.x,row))]
	var right:=n.heights[n.index(Vector2i(span.y,row))]
	var high:=maxf(maxf(left,right)+.35,t.eco.map.water_at(span.x,row)+.86)
	for x in range(span.x,span.y+1):
		var c:=Vector2i(x,row)
		n.clearings[c]=true
		if x==span.x or x==span.y: continue
		var i:=n.index(c)
		var f:=float(x-span.x)/(span.y-span.x)
		n.heights[i]=lerpf(left,right,f)+sin(f*PI)*(high-(left+right)*.5)
		n.costs[i]=1.
		n.forget(c)
		n.grade_at[i]=.12
		if not restoring: n._join(c)
		if n.whole: n.whole.set_point_solid(c,false)
		for grid in n.windows.values():
			if grid.region.has_point(c): grid.set_point_solid(c,false)

func restore(t) -> bool:
	if span==Vector2i.ZERO: return row==0
	var n:Trails=t.nav
	if t.lodge<0 or absi(row-t.site.water.y)>30 or span!=_banks(t,row) or not _suitable(t,row,span): return false
	var label:=n.regions[n.index(Vector2i(span.x,row))]
	for x in range(span.x,span.y+1):
		var c:=Vector2i(x,row)
		if not n.clearings.has(c) or label<=0 or n.regions[n.index(c)]!=label: return false
	_deck(t,true)
	return true

func advance(t,net):
	if span!=Vector2i.ZERO or t.lodge<0 or t.living.size()<9 or t.inland(): return
	var free:Vector2i=t.trades._free(t)
	if free.x<12 or free.y<2: return
	var n:Trails=t.nav
	var start:=n.regions[n.index(t.site.store)]
	var score:=INF
	for d in range(3,31):
		for side in [-1,1]:
			var z:int=t.site.water.y+side*d
			if z<=n.area.position.y+1 or z>=n.area.end.y-1: continue
			var ends:=_banks(t,z)
			if not n.layout.bridge(ends,z) or not _suitable(t,z,ends) or free.x<7+(ends.y-ends.x)/2: continue
			var a:=n.regions[n.index(Vector2i(ends.x,z))]
			var b:=n.regions[n.index(Vector2i(ends.y,z))]
			if start not in [a,b] or mini(n.sizes[a],n.sizes[b])<48: continue
			var near:=false
			for other in net.towns:
				if other==t: continue
				if other.crossing.span!=Vector2i.ZERO and absi(z-other.crossing.row)<16 and absi(ends.x-other.crossing.span.x)<32: near=true
				if absi(z-other.site.water.y)<3 and absi(ends.x-other.site.water.x)<28: near=true
			if near: continue
			var value:=float(ends.y-ends.x)+d*.52
			if value>=score: continue
			score=value
			span=ends
			row=z
	if span==Vector2i.ZERO: return
	t.stock-=materials()
	_deck(t,false)
	t.eco.sounds.emit(t.eco.sounds.FINISH,Vector2i((span.x+span.y)/2,row))
	n.layout.bridge(span,row,true)
	var old:int=net.links.size()
	for i in net.towns.size():
		for j in i:
			if net.road(j,i)<0: net._connect(j,i)
	if old!=net.links.size(): net.protect_roads()
	net.realms.record(t.family.clock,net.realms.place_name(t.number)+" tendió un puente")
