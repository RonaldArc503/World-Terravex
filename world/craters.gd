extends RefCounted

const Trails=preload("res://world/trails.gd")

# A cut is a displacement of the original terrain. Keep the seed's river
# profiles intact so moorings, old bridges and the generator remain stable.
const RADIUS:=22
const STEPS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var centers:Dictionary[Vector2i,float]={}
var depth:Dictionary[Vector2i,float]={}
# Only newly flooded land is listed here. Each value is the arrival time
# of water travelling from an existing bank, on the powers' real-time clock.
var flood:Dictionary[Vector2i,float]={}
var clock:=0.

func sample(x:float,z:float) -> float:
	if depth.is_empty(): return 0.
	var c:=Vector2i(floori(x),floori(z))
	var a:float=depth.get(c,0.)
	var dx:=x-c.x
	var dz:=z-c.y
	if dx==0. and dz==0.: return a
	return lerpf(lerpf(a,depth.get(c+Vector2i.RIGHT,0.),dx),
		lerpf(depth.get(c+Vector2i.DOWN,0.),depth.get(c+Vector2i.ONE,0.),dx),dz)

func carve(sim,center:Vector2i,when:float):
	if centers.has(center): return
	centers[center]=when
	var map:Trails.Basin=sim.map
	var nav:Trails=sim.nav
	var pending:Array[Vector2i]=[]
	var changed:Array[Vector2i]=[]
	for z in range(-RADIUS,RADIUS+1):
		for x in range(-RADIUS,RADIUS+1):
			var c:=center+Vector2i(x,z)
			if not nav.area.has_point(c): continue
			var radius:=Vector2(x,z).length()
			if radius>RADIUS: continue
			var j:int=map.index(c.x,c.y)
			var n:float=map.noise.get_noise_2d(c.x*.16,c.y*.16)
			var r:=radius/RADIUS*(1.+.126*n)
			# A bowl with a broken, raised lip. Leave an opening where the lip
			# cuts the original shore, including the edge of an inland lake.
			var rim:=smoothstep(.70,.84,r)*(1.-smoothstep(.84,1.,r))
			var bowl:=1.-smoothstep(.11,.83,r)
			# Replaying the saved impact must produce the same displacement
			# even if a bank was moved after detonation.
			var margin:=map.original_bank(c.x,c.y) if map.edits.cells.has(c) else map.margin[j]
			var drop:=bowl*(6.4+.48*n)-rim*(1.16+.67*n)*smoothstep(.5,4.,margin)
			drop*=1.-smoothstep(RADIUS-1.,RADIUS,radius)
			if absf(drop)<.001: continue
			if depth.has(c) and drop<=depth[c]: continue
			depth[c]=drop
			changed.append(c)
			if map.margin[j]<0. or flood.has(c): pending.append(c)
	# Connectivity, not distance alone, controls filling. A low, isolated
	# crater cannot draw water from a lake behind a ridge.
	var steps:Dictionary[Vector2i,int]={}
	var heights:Dictionary[Vector2i,float]={}
	var cursor:=0
	while cursor<pending.size():
		var c:=pending[cursor]
		cursor+=1
		for dir:Vector2i in STEPS:
			var v:=c+dir
			if not depth.has(v) or flood.has(v) or depth[v]<=0.: continue
			var j:int=map.index(v.x,v.y)
			if map.margin[j]<0.: continue
			var level:float=map.water_at(v.x,v.y)
			var bed:=map.edits.bed_at(map,v) if map.edits.cells.has(v) else map.base_land(v.x,v.y,map.margin[j],0.)-depth[v]
			if bed>=level-.035: continue
			steps[v]=steps.get(c,0)+1
			flood[v]=when+.85+4.95*(1.-exp(-.077*steps[v]))
			pending.append(v)
			sim.wild.ground.erase(v)
			if sim.wild.fires.erase(v): sim.wild.revision+=1
			var i:=nav.index(v)
			heights[v]=level
			nav.heights[i]=level
			nav.costs[i]=0.
			nav.grade_at[i]=INF
	# Adjacent cuts share their four slope samples. Keep full precision
	# here, since nav.heights rounds to float32 before measuring the grade.
	for c in changed:
		if not heights.has(c): heights[c]=map.height(c.x,c.y)
	for c in changed:
		var i:int=nav.index(c)
		nav.heights[i]=heights[c]
		if not flood.has(c):
			var height:=nav.heights[i]
			var grade:=0.
			for dir:Vector2i in STEPS:
				var v:=c+dir
				if not heights.has(v): heights[v]=map.height(v.x,v.y)
				grade=maxf(grade,absf(heights[v]-height))
			nav.grade_at[i]=maxf(nav.grade_at[i],grade)
			if nav.costs[i]>0.: nav.costs[i]=1.+grade*grade*3.8
	# Existing region labels are a coarse prefilter for saved roads. A*
	# rebuilds the exact passable cells with the new water excluded.
	nav.windows.clear()
	nav.whole=null
	nav.failed_lookups.clear()
	if not map.edits.cells.is_empty(): map.edits.impact(sim,changed)
	for t in sim.routes.towns: t.crossing.cut_deck(t)

func restore(sim,data) -> bool:
	if not data is Dictionary or not data.get("centers") is Dictionary: return false
	if not data.get("clock") is float or not is_finite(data.clock) or data.clock<0.: return false
	clock=data.clock
	for c in data.centers:
		var t=data.centers[c]
		if not c is Vector2i or not sim.nav.area.has_point(c): return false
		if not t is float or not is_finite(t) or t<0. or t>clock: return false
		carve(sim,c,t)
	return true
