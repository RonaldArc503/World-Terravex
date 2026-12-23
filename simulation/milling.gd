extends RefCounted

const Plan=preload("res://world/expansion.gd")
const NAMES:=["Molino de viento","Panadería","Silo de harina","Establo","Mansión"]
const STABLE:=3
const MANOR:=4
const LANDMARKS:=["mill","oven","silo","stable","manor"]
const COST:=[Vector2i(9,4),Vector2i(5,4),Vector2i(6,2),Vector2i(7,2),Vector2i(11,5)]
const LABOR:=[126,92,78,98,156]
const FIELDS:=[&"sites",&"completed",&"worker",&"flour",&"bread",&"held",&"ground",&"baked",&"eaten"]
var sites:Array[Vector2i]=[]
var survey:=Plan.new()
var completed:=0
var worker:=-1
var flour:=0
var bread:=0
var held:=0
var ground:=0
var baked:=0
var eaten:=0

func capacity() -> int:
	return 12 if completed>=3 else 4

func materials() -> Vector2i:
	var total:=Vector2i.ZERO
	for i in sites.size(): total+=COST[i]
	return total

func door(i:int) -> Vector2i:
	return Plan.door(sites[i],Plan.MILL+i)

func base(t,i:int) -> Vector3:
	var size:Vector2i=Plan.SIZES[Plan.MILL+i]
	var center:=Vector2(sites[i])+Vector2(size-Vector2i.ONE)*.5
	var high:=-INF
	for y in size.y:
		for x in size.x:
			high=maxf(high,t.point(sites[i]+Vector2i(x,y)).y)
	return Vector3(center.x,high+.04,center.y)

func active(t,index:int) -> bool:
	return completed>index and t.damage.available(t.Damage.MILL,index)

func develop(t):
	if completed>=NAMES.size() or completed!=sites.size() or t.lodge<0 or t.fields.size()<4: return
	if not t.tech.known(t.tech.LAMELLAR) or t.living.size()<8: return
	if t.completed<t.huts.size() or (survey.project<0 and t.tick%120!=0): return
	if completed==2 and t.fields.size()<6: return
	if completed==MANOR and t.tech.era()<3: return
	if t.family.expected(t)>t.family.beds(t): return
	var free:Vector2i=t.trades._free(t)
	var cost:Vector2i=COST[completed]
	if free.x<cost.x+4 or free.y<cost.y+1: return
	var lot:=survey.advance(t,Plan.MILL+completed)
	if lot==Plan.NONE: return
	t.stock-=cost
	sites.append(lot)
	t.nav.streets[door(completed)]=true
	t._event("Nueva obra · "+NAMES[completed])

func assign(t,p) -> bool:
	if worker>=0 or sites.is_empty() or p.energy<.38 or p.appetite>.48 or p.thirst>.52: return false
	var task:int
	var index:int
	var duration:int
	if completed<sites.size():
		task=t.RAISE
		index=completed
		duration=LABOR[completed]
	elif completed>=2 and flour>0 and bread<capacity():
		task=t.BAKE
		index=1
		duration=32
	elif completed>=1 and flour<capacity() and t.grain-t.held_grain>maxi(8,t.living.size()/3):
		task=t.GRIND
		index=0
		duration=42
	else: return false
	if not t.damage.available(t.Damage.MILL,index): return false
	if not t._plan(p,task,door(index),duration): return false
	worker=p.id
	p.booked=true
	return true

func finish(t,p):
	if p.task!=t.RAISE and not t.damage.available(t.Damage.MILL,int(p.task==t.BAKE)): return
	match p.task:
		t.RAISE:
			t._event("Obra terminada · "+NAMES[completed])
			completed+=1
			t.trades.learn(t,p,t.Trades.BUILD,6)
		t.GRIND:
			var n:=mini(3,mini(capacity()-flour,t.grain-t.held_grain-4))
			if n<=0: return
			t.grain-=n
			flour+=n
			ground+=n
			t.trades.learn(t,p,t.Trades.FARM,3)
		t.BAKE:
			var n:=mini(3,mini(capacity()-bread,flour))
			flour-=n
			bread+=n
			baked+=n
			t.trades.learn(t,p,t.Trades.FARM,3)

func valid(t,used:Dictionary) -> bool:
	if completed<0 or completed>NAMES.size() or sites.size()>NAMES.size() or sites.size() not in [completed,completed+1]: return false
	if not sites.is_empty() and (t.lodge<0 or not t.tech.known(t.tech.LAMELLAR)): return false
	if (sites.size()>MANOR or survey.project==Plan.MANOR) and t.tech.era()<3: return false
	if flour<0 or bread<0 or held<0 or held>bread or maxi(flour,bread)>capacity(): return false
	if ground!=flour+baked or baked!=bread+eaten or eaten<0 or eaten>t.grain_meals: return false
	if (completed<1 and ground>0) or (completed<2 and baked>0): return false
	if survey.project!=-1 and (survey.project!=Plan.MILL+sites.size() or sites.size()>=NAMES.size()): return false
	if survey.radius<1 or survey.radius>t.nav.area.size.x or survey.cursor<0 or (survey.project!=-1 and survey.cursor>=(2*survey.radius+1)**2): return false
	for i in sites.size():
		var size:Vector2i=Plan.SIZES[Plan.MILL+i]
		if not t.nav.historic(door(i)): return false
		if t.nav.altered.is_empty() and t.nav.regions[t.nav.index(door(i))]!=t.nav.regions[t.nav.index(t.site.store)]: return false
		for y in size.y:
			for x in size.x:
				var c:=sites[i]+Vector2i(x,y)
				if used.has(c) or not t.nav.area.has_point(c) or not t.nav.obstacles.has(c) or t.eco.trees.has(c) or t.eco.stones.has(c): return false
				used[c]=true
	var meals:=0
	var active:=-1
	for p in t.living:
		if p.task==t.EAT and p.reserved==2: meals+=1
		if p.task not in [t.RAISE,t.GRIND,t.BAKE]: continue
		if active>=0 or p.age<18 or p.remaining<=0 or p.cargo!=t.EMPTY: return false
		active=p.id
		if p.task==t.RAISE:
			if completed==sites.size() or p.objective!=door(completed) or p.remaining>LABOR[completed]: return false
		elif p.task==t.GRIND:
			if completed<1 or p.objective!=door(0) or p.remaining>42: return false
		elif completed<2 or flour<=0 or p.objective!=door(1) or p.remaining>32: return false
	return meals==held and active==worker
