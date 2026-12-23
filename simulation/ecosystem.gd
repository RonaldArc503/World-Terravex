extends RefCounted

const Basin = preload("res://world/basin.gd")
const Trails = preload("res://world/trails.gd")
const NAMES := ["Pino","Abeto","Manzano","Peral","Arce","Ciruelo","Abedul"]
const STAGES := ["Semilla","Brote","Árbol joven","Adulto"]
const FRUIT := ["","","Manzana","Pera","","Ciruela",""]
const CAPACITY := 5
const NEAR := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const SECTOR := 8

class Plant:
	var cell:Vector2i
	var point:Vector3
	var kind:int
	var art:int
	var full_height:float
	var tint:Color
	var age:=0
	var maturity:int
	var lifespan:int
	var fruit:=0
	var produced:=0
	var reserved:=0
	var next_fruit:int
	var next_seed:int
	var stage:=0
	var alive:=true
	# Keep in the same order as WorldState.PLANT. All fields are values.
	func record() -> Array:
		return [cell,point,kind,art,full_height,tint,age,maturity,lifespan,fruit,produced,reserved,next_fruit,next_seed,stage,alive]
	func height() -> float:
		if stage==0: return .38
		return full_height*(.13+.87*minf(1.,float(age)/maturity))
	func timber() -> int:
		if stage<2: return 0
		return maxi(1,floori(height()*(1.65 if kind<2 else 1.25)))
	func phase() -> int:
		if age>=maturity: return 3
		if age*2>=maturity: return 2
		return 1 if age>=4 else 0

const SoundEvents=preload("res://simulation/sound_events.gd")
var sounds:=SoundEvents.new()
var map:Basin
var trails:Trails
var rng:=RandomNumberGenerator.new()
# Visual events are copied at the moment of contact, before freeing
# navigation and combat slots. A renderless simulation allocates none.
var witnesses:=Rect2()
var reactions:=[]
func reaction(pos:Vector3,cause:int,id:int,source:=Vector2i.ZERO,height:=1.,subject:=0,slot:=Vector3i.ZERO):
	if witnesses.has_area() and witnesses.has_point(Vector2(pos.x,pos.z)):
		reactions.append([pos,cause,id,source,height,subject,slot])

var ash:Dictionary[Vector2i,Vector3i]={}
var trees:Dictionary[Vector2i,Plant]={}
var stones:Dictionary[Vector2i,float]={}
var changes:Dictionary[Vector2i,bool]={}
var tiles:Dictionary[Vector2i,Array]={}
var schedule:Array[Array]=[]
var stages:=[0,0,0,0]
var food:=0
var available_wood:=0
var available_stone:=0
var wood:=0
var picked:=0
var stone:=0
var seeds:=6
var eaten:=0
var foraged:=0
var logged:=0
var quarried:=0
var stone_changes:Dictionary[Vector2i,bool]={}
var born:=0
var deaths:=0
var produced:=0
var lost:=0
var cut:=0
var planted:=0

# The minute checkpoint holds a shallow copy of the two traversal orders.
# A plant touched before its turn must keep its value at that checkpoint.
var freezing:=false
var frozen:Dictionary[Plant,Array]={}
var atlas_dirty:Dictionary[Vector2i,bool]={}
const ATLAS_SIDE:=16

func preserve(t:Plant):
	if freezing and not frozen.has(t): frozen[t]=t.record()

func mark_resource(c:Vector2i):
	atlas_dirty[(c-trails.area.position)/ATLAS_SIDE]=true

func reserve(t:Plant,amount:int):
	preserve(t)
	var available:=t.fruit>t.reserved
	t.reserved+=amount
	if available!=(t.fruit>t.reserved): mark_resource(t.cell)

func tile(c:Vector2i) -> Vector2i:
	return Vector2i(floori(float(c.x)/SECTOR),floori(float(c.y)/SECTOR))

func _init(model:Basin):
	map=model
	trails=Trails.new(map)
	rng.seed=map.world_seed+789
	for n in 10: schedule.append([])
	if map.edits.ocean: return
	if map.version>1:
		_populate()
		trails.build()
		return
	for side in [-1,1]:
		for i in 830:
			var z:=rng.randi_range(-87,87)
			var x:=roundi(map.shore(z,side)+side*rng.randf_range(1.65,34.))
			var c:=Vector2i(x,z)
			if not trails.area.has_point(c) or trails.bank[trails.index(c)]==0 or stones.has(c): continue
			stones[c]=rng.randf_range(.19,.69)
			available_stone+=stone_yield(c)
			trails.block(c,true)
	for z in range(-87,88):
		for x in range(-87,88):
			if rng.randf()>.315: continue
			var c:=Vector2i(x,z)
			if not trails.area.has_point(c) or trails.bank[trails.index(c)]==0 or stones.has(c): continue
			if map.noise.get_noise_2d(x*.12+43.,z*.12)<-.19: continue
			if map.distance_to_bank(x,z)<4.8 and rng.randf()<.61: continue
			var warmth:=map.moisture(x,z)
			var roll:=rng.randf()
			var kind:=0
			if warmth>.68:
				kind=3 if roll<.56 else (4 if roll<.78 else 2)
			elif warmth<.36:
				kind=0 if roll<.42 else (1 if roll<.75 else 6)
			else:
				kind=5 if roll<.43 else (2 if roll<.7 else 0)
			if rng.randf()<.115: kind=rng.randi_range(0,6)
			_add(c,kind,true)
	trails.build()

func _populate():
	var inner:=trails.area.grow(-1)
	var potential:=0.
	var cells:Array[Vector2i]=[]
	for z in range(inner.position.y,inner.end.y):
		for x in range(inner.position.x,inner.end.x):
			var c:=Vector2i(x,z)
			var i:=trails.index(c)
			if not trails.bank[i]: continue
			var j:=map.index(x,z)
			var rock:float=(.005+.185*map.minerals[j])*map.settings.resources*.01
			if map.geography[j]==Basin.PLAIN and map.margin[j]>9.: rock*=.48 if map.channels.is_empty() else .14
			if rng.randf()<rock*(1.-map.meadow[j]):
				stones[c]=rng.randf_range(.19,.69)
				available_stone+=stone_yield(c)
				trails.block(c,true)
				continue
			cells.append(c)
			potential+=map.forest[j]
	# Weight by habitat, then scale the whole population, preserving zeroes.
	var scale:float=inner.get_area()*.143*map.settings.trees*.01/maxf(1.,potential)
	for c in cells:
		var j:=map.index(c.x,c.y)
		if rng.randf()>=minf(.73,map.forest[j]*scale): continue
		var temp:=map.temperature[j]
		var rain:=map.moisture_map[j]
		var roll:=rng.randf()
		var kind:int
		if map.settings.has("layout"):
			kind=_grove(c,j,roll)
		elif temp<.4 or map.geography[j]==Basin.MOUNTAIN:
			kind=1 if roll<.56 else (0 if roll<.91 else 6)
		elif rain>.55 and map.fertility[j]>.48:
			kind=2 if roll<.24 else (3 if roll<.43 else (5 if roll<.55 else (4 if roll<.78 else 6)))
		else:
			kind=0 if roll<.32 else (1 if roll<.47 else (4 if roll<.67 else (6 if roll<.82 else 5)))
		_add(c,kind,true)

# Keep the legacy seed sequence for pre-layout worlds. The canopy density
# already includes clearings and the meadow. Two continuous fields select
# neighbouring stands within it, with some overlap along the ecotones.
func _grove(c:Vector2i,j:int,roll:float) -> int:
	var cold:=map.temperature[j]<.4 or map.geography[j]==Basin.MOUNTAIN
	var bank:=1.-smoothstep(3.,12.,map.margin[j])
	var mix_field:=map.noise.get_noise_2d(c.x*.039+73.,c.y*.044-18.)
	var local:=map.noise.get_noise_2d(c.x*.082-54.,c.y*.078+22.)
	var grove:=.48+mix_field*.98+.27*local+.68*(map.moisture_map[j]-.5)+bank*.16
	var broad:=clampf(grove,.08,.94) if not cold else .095
	if roll>broad:
		return 1 if (roll-broad)/(1.-broad)<clampf(.48+local*.83,.1,.88) else 0
	var species:=map.noise.get_noise_2d(c.x*.052+12.,c.y*.048+51.)
	var leaf:=species*.81+.46*(roll/broad-.5)+.19*local
	if cold or leaf<-.24: return 6
	if leaf>.345: return 4
	if leaf>.172: return 3
	if leaf>-.043: return 2
	return 5

func _add(c:Vector2i,kind:int,initial:=false) -> Plant:
	var t:=Plant.new()
	t.cell=c
	t.point=Vector3(c.x,trails.heights[trails.index(c)]-.045,c.y)
	t.kind=kind
	t.art=kind*2+rng.randi_range(0,1)
	t.full_height=rng.randf_range(2.95,5.6)*(1.12 if kind<2 else .9)
	var tone:=rng.randf_range(.79,1.12)
	t.tint=Color(tone*rng.randf_range(.92,1.08),tone,tone*rng.randf_range(.85,1.16))
	var humidity:=map.moisture(c.x,c.y)
	t.maturity=roundi(38.+(1.-humidity)*21.+(12. if kind<2 else 0.))
	t.lifespan=rng.randi_range(520,960)
	if initial:
		t.age=rng.randi_range(0,t.maturity-1) if rng.randf()<.18 else rng.randi_range(t.maturity,t.lifespan-1)
	t.stage=t.phase()
	if not FRUIT[kind].is_empty() and t.stage==3:
		t.fruit=rng.randi_range(1,CAPACITY)
	t.next_fruit=maxi(t.age,t.maturity)+rng.randi_range(2,14)
	t.next_seed=maxi(t.age,t.maturity)+rng.randi_range(4,65)
	stages[t.stage]+=1
	food+=t.fruit
	available_wood+=t.timber()
	trees[c]=t
	trails.block(c,true)
	var key:=tile(c)
	if not tiles.has(key): tiles[key]=[]
	tiles[key].append(t)
	schedule[rng.randi_range(0,9)].append(t)
	changes[c]=true
	if t.stage>=2: mark_resource(c)
	return t

func suitable(c:Vector2i) -> bool:
	return not ash.has(c) and trails.site(c) and trails.costs[trails.index(c)]<2.85 and map.moisture(c.x,c.y)>.075

func suitable_wild(c:Vector2i) -> bool:
	if map.craters.flood.has(c) or trails.wading.has(c): return false
	if ash.has(c) or not trails.area.has_point(c) or trails.obstacles.has(c) or trails.clearings.has(c): return false
	if map.version>1 and map.forest[map.index(c.x,c.y)]<.016: return false
	var i:=trails.index(c)
	if trails.occupied[i]>0 or trails.grade_at[i]>1.56: return false
	# Keep a free exit from each occupied end of a narrow trail.
	for dir:Vector2i in NEAR:
		var near:=c+dir
		if trails.occupied[trails.index(near)]==0: continue
		var exit:=false
		for step:Vector2i in NEAR:
			if near+step!=c and trails.walkable(near+step):
				exit=true
				break
		if not exit: return false
	return true

func sow(c:Vector2i) -> Plant:
	if seeds<=0 or not suitable(c): return null
	seeds-=1
	planted+=1
	return _add(c,2)

func _spread(parent:Plant):
	for n in 3:
		var c:=parent.cell+Vector2i(rng.randi_range(-5,5),rng.randi_range(-5,5))
		if c.distance_squared_to(parent.cell)<4 or not suitable_wild(c): continue
		var key:=tile(c)
		var capacity:=17
		if map.version>1:
			capacity=clampi(roundi(map.forest[map.index(c.x,c.y)]*map.settings.trees*.78),1,46)
		if tiles.has(key) and tiles[key].size()>=capacity: continue
		var humidity:=map.moisture(c.x,c.y)
		if rng.randf()>.095+.17*humidity: continue
		_add(c,parent.kind)
		born+=1
		return

func _remove(t:Plant):
	preserve(t)
	if t.stage>=2: mark_resource(t.cell)
	t.alive=false
	stages[t.stage]-=1
	available_wood-=t.timber()
	lost+=t.fruit
	food-=t.fruit
	t.fruit=0
	trees.erase(t.cell)
	tiles[tile(t.cell)].erase(t)
	trails.block(t.cell,false)
	changes[t.cell]=true

func fell(t:Plant,worker:=false,actor:=-1) -> int:
	if not t or not t.alive or t.timber()==0: return 0
	var amount:=t.timber()
	if worker: logged+=amount
	else: wood+=amount
	cut+=1
	_remove(t)
	# Both manual and village felling reach this point only after a successful cut.
	if sounds.radius_sq>0.: sounds.emit(SoundEvents.FALL,t.cell,actor)
	return amount

func harvest(t:Plant) -> int:
	if not t or not t.alive: return 0
	var amount:=t.fruit-t.reserved
	if amount<=0: return 0
	preserve(t)
	mark_resource(t.cell)
	food-=amount
	picked+=amount
	if t.kind==2: seeds+=amount
	t.fruit-=amount
	changes[t.cell]=true
	return amount

func stone_yield(c:Vector2i) -> int:
	return ceili(stones.get(c,0.)*6.)

func mine(c:Vector2i,worker:=false) -> int:
	if not stones.has(c): return 0
	var amount:=stone_yield(c)
	if worker: quarried+=amount
	else: stone+=amount
	mark_resource(c)
	stone_changes[tile(c)]=true
	available_stone-=amount
	stones.erase(c)
	trails.block(c,false)
	return amount

func gather(t:Plant,amount:int) -> bool:
	if not t or not t.alive or amount<=0 or t.reserved<amount or t.fruit<amount: return false
	preserve(t)
	t.reserved-=amount
	t.fruit-=amount
	foraged+=amount
	food-=amount
	changes[t.cell]=true
	return true

func consume(t:Plant) -> bool:
	if not t or not t.alive or t.reserved<=0 or t.fruit<=0: return false
	preserve(t)
	t.reserved-=1
	t.fruit-=1
	food-=1
	eaten+=1
	changes[t.cell]=true
	return true

# One tenth of the population ages each simulation tick. New seedlings enter
# a later pass, even when they land in the bucket currently being processed.
func advance(tick:int):
	var bucket:=schedule[tick%10]
	for i in range(bucket.size()-1,-1,-1):
		var t:Plant=bucket[i]
		var old_wood:=t.timber() if t.stage!=3 else 0
		if t.alive:
			if freezing: preserve(t)
			t.age+=1
			if t.age>=t.lifespan:
				deaths+=1
				_remove(t)
		if not t.alive:
			bucket[i]=bucket.back()
			bucket.pop_back()
			continue
		if t.stage!=3:
			stages[t.stage]-=1
			available_wood-=old_wood
			t.stage=t.phase()
			stages[t.stage]+=1
			available_wood+=t.timber()
			if old_wood==0 and t.stage==2: mark_resource(t.cell)
			if t.stage!=0: changes[t.cell]=true
			continue
		if not FRUIT[t.kind].is_empty() and t.age>=t.next_fruit:
			t.next_fruit=t.age+12
			if t.fruit<CAPACITY:
				if t.fruit==t.reserved: mark_resource(t.cell)
				t.fruit+=1
				t.produced+=1
				food+=1
				produced+=1
				changes[t.cell]=true
		if t.age>=t.next_seed:
			t.next_seed=t.age+rng.randi_range(64,102)
			_spread(t)
