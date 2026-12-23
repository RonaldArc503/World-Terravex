extends RefCounted

# Each town finances one public work at a time. Builders work on the
# actual road. A section is claimed from one end, including during a save.
const NONE:=Vector2i(999,999)
const SECTION:=10
const Curtain=preload("res://simulation/curtain.gd")
const PORTALS:=2
const LEGACY_LIMIT:=3
const REACH:=10
const FIELDS:=[&"sections",&"gates",&"job",&"section",&"index",&"site",&"worker",&"repairs",&"sieges",&"breaches",&"alarm",&"closed_at"]
enum {IDLE, ROAD, TIMBER, STONE, REPAIR}
const NAME:=["Sin obra","Camino de piedra","Empalizada","Muralla de piedra","Reparación"]
const COST:=[Vector2i.ZERO,Vector2i(1,1),Vector2i(9,2),Vector2i(3,7),Vector2i(3,2)]
const LABOR:=[0,48,130,156,74]
var sections:Array[Vector2i]=[]
var gates:Array[Dictionary]=[]
var job:=IDLE
var section:=NONE
var index:=-1
var site:=NONE
var worker:=-1
var repairs:=0
var sieges:=0
var breaches:=0
var alarm:=-1
var closed_at:=-1
var done:=false

func materials() -> Vector2i:
	var total:Vector2i=COST[ROAD]*sections.size()+COST[REPAIR]*repairs+COST[job]
	for g in gates:
		if g.level>0: total+=COST[TIMBER]
		if g.level==2: total+=COST[STONE]
	return total

static func blocks(path:PackedVector2Array) -> int:
	return ceili(float(path.size())/SECTION)

static func center(path:PackedVector2Array,k:int) -> Vector2i:
	return Vector2i(path[mini(k*SECTION+SECTION/2,path.size()-1)])

static func pave(nav,path:PackedVector2Array,key:Vector2i):
	for i in range(key.y*SECTION,mini(path.size(),(key.y+1)*SECTION)):
		var c:=Vector2i(path[i])
		if nav.bank[nav.index(c)]!=0: nav.paved[c]=true
	nav.built[key]=true

func assign(t,p) -> bool:
	if job==IDLE or worker>=0 or done or p.energy<.42 or p.appetite>.43 or p.thirst>.45: return false
	if index>=0 and t.damage.leveled(t.Damage.GATE,index): return false
	if not t._plan(p,t.ENGINEER,site,LABOR[job]): return false
	worker=p.id
	p.booked=true
	return true

func _order(t,kind:int,at:Vector2i,id:=-1):
	t.stock-=COST[kind]
	job=kind
	site=at
	index=id
	t._event("Obra · "+NAME[job])

func _finish(t,net):
	if job==ROAD:
		sections.append(section)
		pave(t.nav,net.roads[section.x],section)
		section=NONE
	else:
		if job==REPAIR:
			repairs+=1
			gates[index].damaged=false
		else: gates[index].level+=1
		net.realms.record(t.family.clock,net.realms.place_name(t.number)+" · "+NAME[job])
	t._event("Terminada · "+NAME[job])
	job=IDLE
	site=NONE
	index=-1
	done=false

static func side(g:Dictionary) -> Vector2i:
	return Vector2i(g.face.y,-g.face.x)

# In older villages the third approach is a simple covered passage.
# Keep all indices stable for alarms, workers, damage and saved camera targets.
func hub() -> int:
	if gates.size()<3: return 0
	var center:=0
	var longest:=-1
	for i in 3:
		var d:int=gates[(i+1)%3].cell.distance_squared_to(gates[(i+2)%3].cell)
		if d>longest:
			longest=d
			center=i
	return center

func portal(i:int) -> bool:
	# Adjacent lanes of the same entrance share one guardhouse.
	if gates.size()==2 and i==1 and gates[0].cell.distance_squared_to(gates[1].cell)<64: return false
	return gates.size()<=PORTALS or i!=hub()

static func length(g:Dictionary) -> int:
	return g.left+g.right+1+(g.link.size()-2 if g.has("link") else 0)

static func infill(g:Dictionary) -> Array[Vector2i]:
	var cells:Array[Vector2i]=[]
	if g.has("link"):
		for i in range(1,g.link.size()-1):
			if g.link[i] not in g.over: cells.append(g.link[i])
	return cells

static func wall(g:Dictionary) -> Array[Vector2i]:
	var cells:=infill(g)
	var axis:=side(g)
	for i in range(-g.left,g.right+1):
		if absi(i)>1: cells.append(g.cell+axis*i)
	return cells

static func protect(layout,g:Dictionary):
	var axis:=side(g)
	for i in range(-g.left,g.right+1):
		layout.add(g.cell+axis*i,Vector2i.ONE,layout.SHORE)
	if g.has("link"):
		for c in g.link: layout.add(c,Vector2i.ONE,layout.SHORE)

func _space(t,c:Vector2i) -> bool:
	var n=t.nav
	return n.walkable(c) and n.bank[n.index(c)]!=0 and n.grade_at[n.index(c)]<.48 and n.layout.fits(c,Vector2i.ONE,n.layout.SHORE)

func _wing(t,c:Vector2i,axis:Vector2i) -> int:
	for k in range(2,REACH+1):
		var q:=c+axis*k
		if not _space(t,q) or t.nav.streets.has(q) or t.nav.occupied[t.nav.index(q)]>0: return k-1
		if t.nav.regions[t.nav.index(q)]!=t.nav.regions[t.nav.index(c)]: return k-1
	return REACH

func _consider(t,c:Vector2i,face:Vector2i,score:float,choices:Array):
	if not _space(t,c): return
	var axis:=Vector2i(face.y,-face.x)
	for signum in [-1,1]:
		if not _space(t,c+axis*signum) or not t.nav.walkable(c+face*signum): return
		if absf(t.point(c+axis*signum).y-t.point(c).y)>.35: return
	var left:=_wing(t,c,-axis)
	var right:=_wing(t,c,axis)
	if mini(left,right)<2 or left+right<6: return
	var g:={"cell":c,"face":face,"left":left,"right":right,"level":0,"damaged":false}
	choices.append([score+left+right-absf(14.-c.distance_to(t.site.store))*.7,g])

func _secure(t,g:Dictionary,cells:Array[Vector2i]) -> bool:
	var n=t.nav
	var before:int=n.sizes[n.regions[n.index(g.cell)]]
	for c in cells: n.block(c,true)
	# A wall may redirect traffic, but must never cut the only way to a farm,
	# a water source, a home or the remainder of the world.
	if n.sizes[n.regions[n.index(g.cell)]]!=before-cells.size():
		for c in cells: n.block(c,false)
		return false
	for c in cells: n.clearings.erase(c)
	for i in range(-1,2): n.clearings[g.cell+side(g)*i]=true
	for c in g.get("over",[]): n.clearings[c]=true
	protect(n.layout,g)
	return true

func _claim(t,g:Dictionary) -> bool:
	if gates.size()>=PORTALS or (not gates.is_empty() and not g.has("link")): return false
	if not _secure(t,g,wall(g)): return false
	gates.append(g)
	_order(t,TIMBER,g.cell,gates.size()-1)
	return true

# Reuse the stock already spent on the old independent curtains. Never
# replace an active siege, a street or a building when stitching a save.
func _stitch(t,net):
	var middle:=hub()
	var planner
	for i in gates.size():
		if i==middle or gates[i].has("link"): continue
		if not planner: planner=Curtain.new(t,net)
		var proposal:=gates[i].duplicate()
		if planner.plan(proposal,gates[middle],true) and _secure(t,proposal,infill(proposal)):
			gates[i]=proposal

func _new_gate(t,net,edges:Array[int]) -> bool:
	var choices:=[]
	for e in edges:
		var path:PackedVector2Array=net.roads[e].duplicate()
		if net.links[e].y==t.number: path.reverse()
		if passage(path)>=0: continue
		var other:int=net.links[e].x+net.links[e].y-t.number
		var priority:=minf(12.,net.uses[e]*.4)
		if net.campaign.hostile(net.realms,t.number,other): priority+=24.
		for k in range(6,mini(path.size()/2+1,29)):
			var c:=Vector2i(path[k])
			if c.distance_squared_to(t.site.store)<49: continue
			var delta:=Vector2i(path[k+2]-path[k-2])
			for dir in [Vector2i(signi(delta.x),0),Vector2i(0,signi(delta.y))]:
				if dir==Vector2i.ZERO: continue
				if (path[k+1]-Vector2(c)).dot(Vector2(dir))<=0 or (Vector2(c)-path[k-1]).dot(Vector2(dir))<=0: continue
				_consider(t,c,dir,priority,choices)
	# The local approaches of an isolated settlement can also be defended.
	if choices.is_empty() and gates.is_empty() and t.living.size()>=16:
		for dir:Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var axis:=Vector2i(dir.y,-dir.x)
			for d in range(9,21,2):
				for j in range(-6,7,2):
					var c:Vector2i=t.site.store+dir*d+axis*j
					if t.steps.get(c,0)<3 or t.nav.streets.has(c): continue
					if t.nav.regions[t.nav.index(c)]==t.nav.regions[t.nav.index(t.site.store)]:
						_consider(t,c,dir,0.,choices)
	choices.sort_custom(func(a,b): return a[0]>b[0])
	var planner
	if not gates.is_empty() and not choices.is_empty(): planner=Curtain.new(t,net)
	for i in mini(choices.size(),5):
		var candidate:Dictionary=choices[i][1]
		if planner and not planner.plan(candidate,gates[0]): continue
		if _claim(t,candidate): return true
	return false

func _road(t,net,edges:Array[int]) -> bool:
	var best:=NONE
	var top:=-INF
	for e in edges:
		var road:PackedVector2Array=net.roads[e]
		var n:=blocks(road)
		for k in n:
			var key:=Vector2i(e,k if net.links[e].x==t.number else n-1-k)
			if t.nav.built.has(key): continue
			var score:=minf(net.uses[e],32.)-k*.5
			if score>top:
				top=score
				best=key
			break
	if best==NONE: return false
	section=best
	t.nav.built[best]=false
	_order(t,ROAD,center(net.roads[best.x],best.y))
	return true

func develop(t,net):
	if done: _finish(t,net)
	if gates.size()>1 and alarm<0 and (t.tick+t.number)%90==0 and not net.strategy.siege(t.number) and not (net.mode==net.WAR and net.dest==t.number):
		_stitch(t,net)
	if job!=IDLE or t.tick%180!=0 or t.lodge<0 or t.living.size()<8: return
	if t.family.expected(t)>t.family.beds(t) or t.completed<t.huts.size(): return
	if t.number>=net.realms.seats.size() or net.realms.seats[t.number].leader<0: return
	if (net.mode==net.WAR and net.dest==t.number) or net.strategy.siege(t.number): return
	var free:Vector2i=t.trades._free(t)-Vector2i(5,2)
	if free.x<1 or free.y<1: return
	var edges:Array[int]=[]
	var risk:=false
	for e in net.links.size():
		var pair:Vector2i=net.links[e]
		if t.number!=pair.x and t.number!=pair.y: continue
		if not net.towns[pair.y].settled(): continue
		edges.append(e)
		if net.campaign.hostile(net.realms,pair.x,pair.y): risk=true
	for i in gates.size():
		if gates[i].damaged and free.x>=COST[REPAIR].x and free.y>=COST[REPAIR].y:
			_order(t,REPAIR,gates[i].cell,i)
			return
	var urgent:bool=risk or t.priority==t.Policy.FORTIFY or (t.priority!=t.Policy.WORKS and net.realms.joined(t.number))
	if not urgent and (sections.is_empty() or t.tick%360==0) and _road(t,net,edges): return
	if t.wards.yard!=NONE and t.tech.known(t.tech.LAMELLAR):
		if gates.size()<PORTALS and free.x>=COST[TIMBER].x and free.y>=COST[TIMBER].y:
			if _new_gate(t,net,edges): return
		if t.tech.known(t.tech.DRILL) and free.x>=COST[STONE].x and free.y>=COST[STONE].y:
			for i in gates.size():
				if gates[i].level==1 and not gates[i].damaged and not t.damage.leveled(t.Damage.GATE,i):
					_order(t,STONE,gates[i].cell,i)
					return
	_road(t,net,edges)

# Path is oriented from the defending plaza towards the other settlement.
func passage(path:PackedVector2Array) -> int:
	for k in range(1,path.size()-3):
		for i in gates.size():
			var g:=gates[i]
			if g.cell==Vector2i(path[k]): return i
	return -1

func shut(nav):
	var g:=gates[alarm]
	for j in range(-1,2): nav.barred[g.cell+side(g)*j]=true

func close_road(path:PackedVector2Array,tick:int,damage=null):
	alarm=passage(path)
	if alarm<0: return
	var g:=gates[alarm]
	if g.level==0 or g.damaged or (damage and damage.leveled(damage.GATE,alarm)):
		alarm=-1
		return
	closed_at=tick
	sieges+=1

func strength(guards:int) -> int:
	if alarm<0 or guards==0: return 0
	var g:=gates[alarm]
	return 4*g.level+mini(guards,3)*2+mini(4,(g.left+g.right-2)/4)

func impact(won:bool,attack:int,defense:int):
	if alarm<0: return
	if won: breaches+=1
	if won or attack*5>=defense*4: gates[alarm].damaged=true

func started() -> bool:
	return job!=IDLE or not sections.is_empty() or not gates.is_empty()

func valid(t,net,used:Dictionary) -> bool:
	if job<0 or job>REPAIR or gates.size()>LEGACY_LIMIT or worker< -1: return false
	if started() and t.lodge<0: return false
	if repairs<0 or breaches<0 or sieges<0 or maxi(repairs,breaches)>sieges: return false
	if alarm< -1 or alarm>=gates.size(): return false
	if alarm<0 and closed_at!=-1: return false
	if alarm>=0 and (closed_at<0 or closed_at>t.tick): return false
	if job==IDLE and (worker!=-1 or site!=NONE): return false
	if job!=ROAD and section!=NONE: return false
	if job in [IDLE,ROAD]:
		if index!=-1: return false
	elif index<0 or index>=gates.size(): return false
	var active:=-1
	for p in t.living:
		if p.task!=t.ENGINEER: continue
		if p.id!=worker or p.age<18 or p.objective!=site or p.cargo!=t.EMPTY or p.remaining<=0 or p.remaining>LABOR[job]: return false
		if p.path.is_empty() or Vector2i(p.path[-1])!=site or not p.booked: return false
		active=p.id
	if active!=worker: return false
	var damage:=0
	for i in gates.size():
		var g:=gates[i]
		if g.size()!=(8 if g.has("link") else 6) or not g.get("cell") is Vector2i or not g.get("face") is Vector2i or not g.get("damaged") is bool: return false
		for key in ["level","left","right"]:
			if not g.get(key) is int: return false
		if g.face not in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]: return false
		if mini(g.left,g.right)<2 or maxi(g.left,g.right)>REACH or g.left+g.right<6: return false
		if g.level<0 or g.level>2 or (g.level==0)!=(index==i and job==TIMBER): return false
		if g.level==2 and not t.tech.known(t.tech.DRILL): return false
		if t.wards.yard==NONE or not t.tech.known(t.tech.LAMELLAR): return false
		if g.damaged: damage+=1
		if index==i:
			if g.cell!=site or (job==STONE and g.level!=1) or (job==REPAIR and not g.damaged): return false
		var axis:=side(g)
		for j in range(-g.left,g.right+1):
			var c:Vector2i=g.cell+axis*j
			if used.has(c) or not t.nav.area.has_point(c): return false
			if t.nav.bank[t.nav.index(c)]==0 and not t.nav.altered.has(c): return false
			if absi(j)<=1:
				if not t.nav.historic(c) or not t.nav.clearings.has(c): return false
				if t.nav.altered.is_empty() and t.nav.regions[t.nav.index(c)]!=t.nav.regions[t.nav.index(t.site.store)]: return false
			elif not t.nav.obstacles.has(c) or t.eco.trees.has(c) or t.eco.stones.has(c): return false
			used[c]=true
	var middle:=hub()
	for i in gates.size():
		if not gates[i].has("link"): continue
		if i==middle or not Curtain.valid(t,gates[i],gates[middle],used): return false
	if damage+repairs>sieges: return false
	if alarm>=0:
		var f:Dictionary=net.strategy.siege(t.number)
		if f.is_empty() and (net.mode!=net.WAR or net.leg==net.GATHER or net.dest!=t.number): return false
		if sieges==0: return false
		var edge:int=net.road(f.get("origin",net.origin),t.number)
		if edge<0 or edge>=net.roads.size() or gates[alarm].level==0: return false
		if f.is_empty() and net.leg==net.OUT and gates[alarm].damaged: return false
		if f.is_empty() and not net.roads[edge].has(Vector2(gates[alarm].cell)): return false
	return true

# Rebuild the shared surface only after the road coordinates have passed
# validation. Repeated claims (including another town's pending work) fail.
func restore_roads(t,net) -> bool:
	if alarm>=0:
		var front:Dictionary=net.strategy.siege(t.number)
		if (not front.is_empty() and not gates[alarm].damaged) or (front.is_empty() and net.leg==net.OUT): shut(t.nav)
	var all:=sections.duplicate()
	if job==ROAD: all.append(section)
	for k in all:
		if k.x<0 or k.x>=net.links.size() or t.nav.built.has(k): return false
		var pair:Vector2i=net.links[k.x]
		if t.number!=pair.x and t.number!=pair.y: return false
		var path:PackedVector2Array=net.roads[k.x]
		if k.y<0 or k.y>=blocks(path): return false
		if k==section and job==ROAD:
			if site!=center(path,k.y): return false
			t.nav.built[k]=false
		else: pave(t.nav,path,k)
	return true
