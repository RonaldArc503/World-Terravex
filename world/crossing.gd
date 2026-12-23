extends RefCounted

# The span includes two dry abutments. The intervening river cells acquire
# a raised surface, so every pathfinder sees the same bridge as the renderer.
const Trails=preload("res://world/trails.gd")
const Seaway=preload("res://world/seaway.gd")
const FIELDS:=[&"span",&"row"]
var span:=Vector2i.ZERO
var row:=0
var seaway:Seaway
const BURN_TICKS:=180
var gaps:Dictionary[int,int]={}
var revision:=0

func cell(i:int) -> Vector2i:
	return seaway.line[i] if seaway else Vector2i(span.x+i,row)

func deck_point(t,i:int) -> Vector3:
	if seaway: return seaway.point(t,i)
	var n:Trails=t.nav
	var left:=n.heights[n.index(cell(0))]
	var right:=n.heights[n.index(cell(length()))]
	var high:=maxf(maxf(left,right)+.35,t.eco.map.water_at(span.x,row)+.86)
	var f:=float(i)/maxi(1,length())
	return Vector3(span.x+i,lerpf(left,right,f)+sin(f*PI)*(high-(left+right)*.5),row)

func solid(i:int) -> bool:
	if i<0 or i>length() or gaps.has(i): return false
	return not seaway or (not seaway.broken and seaway._open(i))

func at(c:Vector2i) -> int:
	if seaway: return seaway.line.find(c)
	if span==Vector2i.ZERO or c.y!=row or c.x<span.x or c.x>span.y: return -1
	return c.x-span.x

func burning() -> bool:
	for i in gaps:
		if gaps[i]>0: return true
	return false

func cool(c:Vector2i,radius:int) -> int:
	var count:=0
	for i in gaps:
		if gaps[i]>0 and cell(i).distance_squared_to(c)<=radius*radius:
			gaps[i]=0
			count+=1
	if count: revision+=1
	return count

func forget_gaps(t):
	if gaps.is_empty(): return
	for i in gaps: t.nav.deck_gaps.erase(cell(i))
	gaps.clear()
	revision+=1

# A lightning strike opens only the local deck. Keep the approaches, the
# bridge's original materials and the other side's construction progress.
func ignite(t,sim,c:Vector2i,bolt:bool) -> bool:
	var q:=at(c)
	if q<0 or length()<2 or t.damage.leveled(t.Damage.BRIDGE): return false
	if not solid(q) and not gaps.has(q): return false
	var i:=clampi(q,1,length()-1)
	if not solid(i) and not gaps.has(i): return false
	var hits:=[i]
	if bolt and length()>=12:
		var next:=i+(1 if i*2<=length() else -1)
		if solid(next): hits.append(next)
	var patch:={}
	for hit:int in hits:
		var v:=cell(hit)
		if not gaps.has(hit):
			if not t.nav.walkable(v): continue
			t.nav.cut_board(v)
			patch[v]=true
		gaps[hit]=BURN_TICKS
	if not gaps.has(i): return false
	revision+=1
	t.damage.revision+=1
	if seaway: seaway._dismiss(t)
	if not patch.is_empty():
		sim.routes.resurvey(false)
		var response=load("res://simulation/terrain_response.gd")
		var refuge:Dictionary[Vector2i,Vector2i]={}
		var box:=Rect2i(cell(i),Vector2i.ONE).grow(3)
		response._animals(sim,patch,refuge,box)
		response._people(sim,patch,refuge,box)
		t._event("El puente se incendia")
	return true

func mend(t,net):
	if gaps.is_empty(): return
	if t.damage.leveled(t.Damage.BRIDGE) or (seaway and seaway.broken):
		forget_gaps(t)
		return
	if burning():
		for i in gaps:
			if gaps[i]<=0: continue
			gaps[i]-=1
			if not gaps[i]: revision+=1
		return
	if t.tick%90!=0 or not t.damage.available(t.Damage.BRIDGE): return
	if seaway and seaway.peer>=0 and not seaway._cooperate(net,t.number,seaway.peer): return
	# Work from an intact end. The available side pays for one replacement
	# at a time, even after multiple independent strikes on the same span.
	for i in gaps:
		for side:int in [-1,1]:
			if not solid(i+side): continue
			var crew=t
			if side==1 and seaway and seaway.peer>=0: crew=net.towns[seaway.peer]
			if crew.trades._free(crew).x<1 or not net.strategy.siege(crew.number).is_empty(): continue
			var n:Trails=t.nav
			var region:=n.regions[n.index(cell(i+side))]
			if region==0 or not crew.living.any(func(p): return p.age>=18 and not p.booked and not p.service.unit and not p.service.alert and n.regions[n.index(p.cell)]==region): continue
			crew.stock.x-=1
			crew.damage.spent.x+=1
			crew.damage.repaired+=1
			n.deck_gaps.erase(cell(i))
			gaps.erase(i)
			revision+=1
			t.damage.revision+=1
			if seaway: seaway.deck(t)
			else: _deck(t,false)
			t.eco.sounds.emit(t.eco.sounds.WOOD,cell(i))
			net.resurvey(true)
			if gaps.is_empty(): t._event("Puente reparado")
			return

func exists() -> bool:
	return span!=Vector2i.ZERO or seaway!=null

func landmark(t,net):
	if not exists():
		for other in net.towns:
			var project=other.crossing.seaway
			if project and project.peer==t.number: return other
	return t

func length() -> int:
	return seaway.line.size()-1 if seaway else span.y-span.x

func on_route(path:PackedVector2Array) -> bool:
	if not gaps.is_empty(): return false
	if not seaway: return span!=Vector2i.ZERO and path.has(Vector2(span.x,row))
	if not seaway.complete(): return false
	return path.has(Vector2(seaway.line[seaway.line.size()/2]))

func capture_seaway():
	return seaway.capture() if seaway else null

func restore_seaway(t,net,data) -> bool:
	if data==null: return true
	if span!=Vector2i.ZERO: return false
	seaway=Seaway.new()
	return seaway.restore(t,net,data)

func build_seaway(t,net):
	if not gaps.is_empty():
		mend(t,net)
		return
	if not seaway:
		if span!=Vector2i.ZERO or (not t.eco.map.edits.ocean and t.eco.map.edits.cells.is_empty()): return
		if not t.settled() or t.tick%200!=t.number*17%200 or t.living.size()<6 or t.completed<2: return
		var project:=Seaway.new()
		if not project.survey(t,net): return
		seaway=project
	seaway.advance(t,net)

func materials() -> Vector2i:
	if seaway: return seaway.materials()
	return Vector2i.ZERO if span==Vector2i.ZERO else Vector2i(5+(span.y-span.x)/2,2)

func center(t) -> Vector3:
	if seaway: return seaway.center(t)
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
	for x in range(span.x,span.y+1):
		var c:=Vector2i(x,row)
		n.clearings[c]=true
		if x==span.x or x==span.y: continue
		var i:=n.index(c)
		if gaps.has(x-span.x): continue
		n.heights[i]=deck_point(t,x-span.x).y
		n.costs[i]=1.
		n.forget(c)
		n.grade_at[i]=.12
		if not restoring and n.regions[i]==0: n._join(c)
		if n.whole: n.whole.set_point_solid(c,false)
		for grid in n.windows.values():
			if grid.region.has_point(c): grid.set_point_solid(c,false)

func restore(t) -> bool:
	if span==Vector2i.ZERO: return row==0
	if t.eco.map.channels.is_empty(): return false
	var n:Trails=t.nav
	if t.lodge<0 or absi(row-t.site.water.y)>30 or span!=_banks(t,row): return false
	if not n.area.has_point(Vector2i(span.x,row)) or not n.area.has_point(Vector2i(span.y,row)): return false
	var label:=n.regions[n.index(Vector2i(span.x,row))]
	var intact:=true
	var edited:=false
	for x in range(span.x,span.y+1):
		var c:=Vector2i(x,row)
		if not n.clearings.has(c): return false
		if n.altered.has(c): edited=true
		if label<=0 or n.regions[n.index(c)]!=label: intact=false
	if cut_deck(t): return true
	if (not intact and gaps.is_empty()) or not _suitable(t,row,span): return edited
	_deck(t,true)
	return true

# A bridge is restored before craters on legacy saves, and afterwards on
# edited ones. Both orders must remove the same deck over open water.
func cut_deck(t) -> bool:
	if span==Vector2i.ZERO: return false
	var m:Trails.Basin=t.eco.map
	var hit:=false
	for x in range(span.x,span.y+1):
		if m.craters.depth.has(Vector2i(x,row)):
			hit=true
			break
	if not hit: return false
	var n:Trails=t.nav
	for x in range(span.x+1,span.y):
		var c:=Vector2i(x,row)
		var i:=n.index(c)
		if n.bank[i]!=0 or n.wading.has(c): continue
		n.costs[i]=0.
		n.heights[i]=m.height(c.x,c.y)
		n.grade_at[i]=INF
	return true

# A deck is a single structure. Re-evaluate both abutments and all spans
# if a brush reaches any support, including a change in the adjacent slope.
func touched(changed:Dictionary) -> bool:
	if span==Vector2i.ZERO: return false
	for x in range(span.x,span.y+1):
		var c:=Vector2i(x,row)
		if changed.has(c): return true
		for d:Vector2i in Trails.DIRS:
			if changed.has(c+d): return true
	return false

func advance(t,net):
	if exists() or t.lodge<0 or t.living.size()<9 or t.inland(): return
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
