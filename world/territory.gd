extends RefCounted
# A positive label stores remaining influence, village (one-based) and
# originating land use. The crown is resolved separately, so secession
# preserves administrative land, even where two provinces share a colour.
const Use=preload("res://world/occupation.gd")
const Rules=preload("res://simulation/realms.gd")
const Trails=preload("res://world/trails.gd")
const CHUNK:=16
const BUDGET:=176
const INTERVAL:=72
var field:=PackedInt32Array()
var sources:Array[Dictionary]=[]
var seeds:Dictionary[int,int]={}
var sizes:=PackedInt32Array()
var previous:=PackedInt32Array()
var trend:=PackedInt32Array()
var crowns:=PackedInt32Array()
var colors:=PackedColorArray()
var pending:=PackedInt32Array()
var cursor:=0
var marked:=PackedByteArray()
var costs:=PackedByteArray()
var paved_count:=0
var steps:=PackedInt32Array()
var atlas_dirty:Dictionary[Vector2i,bool]={}
var dirty:Dictionary[Vector2i,bool]={}
var occupied:Dictionary[int,bool]={}
var edges:Dictionary[int,bool]={}
var active:=false
var n:Trails
var width:int
var updates:=0
# Military possession overlays civil land. Farms and their influence survive liberation.
var control:Dictionary[int,int]={}
var disputed:Dictionary[int,bool]={}
# Cross-border pressure only moves military flags during an existing war.
# Siege control always has priority over these provisional border flags.
var incursion_revision:=0
var pressure:Dictionary[int,int]={} # last competing label, even after a patrol returns
var incursions:Dictionary[int,int]={} # cell -> invading village
var patrols:Dictionary[int,Dictionary]={} # defending village -> cells, derived

func _occupy(k:int,attacker:int):
	var defender:=owner(k)
	incursion_revision+=1
	incursions[k]=attacker
	if not patrols.has(defender): patrols[defender]={}
	patrols[defender][k]=true
	_touch(k)

func _liberate(k:int):
	var defender:=owner(k)
	incursion_revision+=1
	incursions.erase(k)
	patrols[defender].erase(k)
	if patrols[defender].is_empty(): patrols.erase(defender)
	_touch(k)

func ceasefire(pair:Vector2i):
	for k:int in incursions.keys():
		var a:=crowns[incursions[k]]
		var b:=crowns[owner(k)]
		if Vector2i(mini(a,b),maxi(a,b))==pair: _liberate(k)

func recover(net,i:int,position:Vector2i):
	if not patrols.has(i): return
	var cleared:=0
	for k:int in patrols[i].keys():
		if cell(k).distance_squared_to(position)>9 or control.has(k) or disputed.has(k): continue
		_liberate(k)
		cleared+=1
	if cleared and not patrols.has(i):
		net.strategy._event(net,{},Rules.place_name(i)+" recupera su frontera")

func flag(k:int) -> int:
	var i:=owner(k)
	if i<0: return -1
	if control.has(k): return control[k]
	return crowns[incursions.get(k,i)]

func claim(k:int,cap:int,contested_cell:bool):
	if control.get(k,-1)==cap and disputed.has(k)==contested_cell: return
	if cap<0: control.erase(k)
	else: control[k]=cap
	if contested_cell: disputed[k]=true
	else: disputed.erase(k)
	_touch(k)

static func survey(net) -> PackedInt32Array:
	var grid=net.territory
	var result:=PackedInt32Array()
	result.resize(grid.field.size())
	result.fill(-1)
	for k:int in grid.occupied: result[k]=grid.owner(k)
	return result

func owner(k:int) -> int:
	return ((field[k]&65535)>>3)-1

func cell(k:int) -> Vector2i:
	return n.area.position+Vector2i(k%width,k/width)

func at(c:Vector2i) -> int:
	return owner(n.index(c)) if n and n.area.has_point(c) else -1

func strength(c:Vector2i) -> int:
	return field[n.index(c)]>>16 if at(c)>=0 else 0

func zone(c:Vector2i) -> int:
	if at(c)<0: return -1
	var k:=n.index(c)
	for d in [1,-1,width,-width]:
		var other:=owner(k+d)
		if other<0 or crowns[other]!=crowns[owner(k)]: return Use.BORDER
	return Use.OUTSKIRTS if (field[k]>>16)<24 else field[k]&7

func contested(k:int,net) -> bool:
	if disputed.has(k) or incursions.has(k): return true
	if not edges.has(k): return false
	var id:=owner(k)
	for d in [1,-1,width,-width]:
		var j:=owner(k+d)
		if j<0 or crowns[j]==crowns[id]: continue
		if net.campaign.hostile(net.realms,id,j) or net.campaign.hostile(net.realms,crowns[id],crowns[j]): return true
	return false

func _allocate(net):
	n=net.towns[0].nav
	width=n.area.size.x
	var count:=n.area.get_area()
	field.resize(count)
	marked.resize(count)
	costs.resize(count)
	steps=PackedInt32Array([-1,1,-width,width,-width-1,-width+1,width-1,width+1])
	paved_count=n.paved.size()
	# A later road extension must only enqueue new paving, also after load.
	for c:Vector2i in n.paved: costs[n.index(c)]=4

func _enqueue(k:int):
	if marked[k]!=0 or n.bank[k]==0 or n.costs[k]<=0.: return
	marked[k]=1
	pending.append(k)

func reshape(patch:Dictionary):
	if not n: return
	for c:Vector2i in patch:
		var k:=n.index(c)
		costs[k]=0
		if n.bank[k]==0 or n.costs[k]<=0.:
			if field[k]: _write(k,0)
			pressure.erase(k)
			if seeds.erase(k):
				for sites in sources: sites.erase(k)
		else: _enqueue(k)

func _touch(k:int):
	var sector:=Vector2i(k%width,k/width)/CHUNK
	dirty[sector]=true
	atlas_dirty[sector]=true

func _edge(k:int):
	if field[k]>0:
		var id:=owner(k)
		for d in [1,-1,width,-width]:
			if field[k+d]>0 and owner(k+d)!=id:
				edges[k]=true
				return
	edges.erase(k)

func _write(k:int,code:int):
	var old:=owner(k)
	if incursions.has(k) and ((code&65535)>>3)-1!=old: _liberate(k)
	field[k]=code
	var id:=owner(k)
	if old==id: return
	control.erase(k)
	disputed.erase(k)
	if old>=0: sizes[old]-=1
	if id>=0:
		sizes[id]+=1
		occupied[k]=true
	else: occupied.erase(k)
	_touch(k)
	_edge(k)
	for d in [1,-1,width,-width]: _edge(k+d)

# A second, domestic pass is needed only on a possible foreign takeover.
func _influence(k:int,toll:int,cap:=-1) -> int:
	var best:int=seeds.get(k,0)
	if cap>=0 and best and crowns[((best&65535)>>3)-1]!=cap:
		best=0
		for i in sources.size():
			if crowns[i]==cap: best=maxi(best,sources[i].get(k,0))
	for j in 8:
		var v:=k+steps[j]
		if field[v]<=best or n.bank[v]!=n.bank[k]: continue
		if cap>=0 and crowns[owner(v)]!=cap: continue
		if j>=4:
			var dx:=1 if j%2 else -1
			if n.costs[k+dx]<=0. or n.costs[v-dx]<=0.: continue
		var turn:=toll if j<4 else (toll*14+5)/10
		best=maxi(best,field[v]-(turn<<16) if (field[v]>>16)>turn else 0)
	return best

func _border(net,k:int,best:int) -> int:
	var old:=owner(k)
	var rival:=((best&65535)>>3)-1
	if crowns[old]==crowns[rival] or net.towns[old].living.is_empty():
		pressure.erase(k)
		return best
	var local:=_influence(k,costs[k],crowns[old])
	var key:Vector2i=net.realms.pair(crowns[old],crowns[rival])
	if not net.strategy.enemies.has(key):
		pressure.erase(k)
		# A foreign anchor can outlast the competing local one. Preserve a
		# minimal title without radiating extra influence to neighbours.
		return local if local else ((1<<16)|(field[k]&65535))
	# Abandoned land drains naturally. A tie on power (different low bits)
	# or a fall in domestic support alone is not an act of aggression.
	if not local:
		pressure.erase(k)
		return best
	# A survey, a truce ending or a patrol arriving does not by itself
	# constitute another push. Only a growing foreign label can do that.
	var prior:int=pressure.get(k,0)
	pressure[k]=best
	var growing:=((prior&65528)!=(best&65528) or (best>>16)>(prior>>16))
	# Reserve changes fluctuate by a few points. Hold the line until a
	# rival actually builds here or can push a full terrain step inside.
	var margin:=(best>>16)-maxi(field[k]>>16,local>>16)
	var threshold:=1 if seeds.get(k,0)==best else costs[k]
	if growing and margin>=threshold and not incursions.has(k) and not control.has(k) and not disputed.has(k):
		if net.strategy.encroach(net,rival,old,cell(k)): _occupy(k,rival)
	# A border patrol answers to the original province for the duration
	# of the dispute, even if another province of its realm grows nearby.
	if incursions.has(k) and ((local&65535)>>3)-1!=old:
		return (local&~65528)|((old+1)<<3)
	return local

# Asynchronous relaxation. A changed anchor only wakes its neighbours if
# its winning label changes. Positive edge costs also drain abandoned land.
func _process(net,budget:int):
	var basin=net.towns[0].eco.map
	var stop:=cursor+budget
	while cursor<pending.size() and cursor<stop:
		var k:=pending[cursor]
		cursor+=1
		marked[k]=0
		if n.bank[k]==0 or n.costs[k]<=0.: continue
		if not costs[k]:
			var pos:=cell(k)
			var forest:float=basin.forest[basin.index(pos.x,pos.y)]
			costs[k]=4 if n.paved.has(pos) else 5+roundi(n.grade_at[k]*12.+forest*7.)
		var best:=_influence(k,costs[k])
		if active and best and field[k] and (best&65528)!=(field[k]&65528):
			best=_border(net,k,best)
		elif not pressure.is_empty(): pressure.erase(k)
		if best==field[k]: continue
		_write(k,best)
		for d in steps: _enqueue(k+d)
	updates+=cursor-(stop-budget)
	if cursor>=pending.size() or cursor>4096:
		pending=pending.slice(cursor)
		cursor=0

func _reseed(k:int):
	var strongest:=0
	for sites in sources: strongest=maxi(strongest,sites.get(k,0))
	if strongest>0: seeds[k]=strongest
	else: seeds.erase(k)
	_enqueue(k)

func _inspect(net,i:int,first:bool):
	var next:=Use.survey(net.towns[i],net)
	var current:=sources[i]
	if current==next: return
	for k:int in current.keys():
		if not next.has(k): next[k]=0
	for k:int in next:
		var value:int=next[k]
		var prior:int=current.get(k,0)
		if value==prior: continue
		if not first:
			var power:=clampi(value>>16,(prior>>16)-5,(prior>>16)+10)
			value=(power<<16)|((value if value else prior)&65535) if power else 0
		if value: current[k]=value
		else: current.erase(k)
		_reseed(k)

# Keep the historic four colours. Later founders select a permanent hue
# with the greatest contrast to nearby seats, even if those seats secede.
func _choose_color(net,id:int) -> Color:
	if id<Rules.NAMES.size(): return Rules.tint(id)
	var best:=-1.
	var chosen:=Rules.tint(id)
	var site:Vector2i=net.towns[id].site.store
	for candidate in range(4,32):
		var swatch:=Rules.tint(candidate)
		var score:=INF
		for j in id:
			var other:=colors[j]
			var d:=Vector3(swatch.r-other.r,swatch.g-other.g,swatch.b-other.b)
			var distance:=site.distance_to(net.towns[j].site.store)
			score=minf(score,d.length_squared()*(1.+distance/55.))
		if score>best:
			best=score
			chosen=swatch
	return chosen

func _politics(net):
	var changed:={}
	for i in crowns.size():
		var cap:int=net.realms.seats[i].capital
		if crowns[i]!=cap:
			crowns[i]=cap
			changed[i]=true
			net.towns[i].culture.livery=colors[cap]
	if not changed.is_empty():
		for k:int in pressure.keys():
			if changed.has(owner(k)) or changed.has(((pressure[k]&65535)>>3)-1): pressure.erase(k)
		for k:int in incursions.keys():
			if changed.has(owner(k)) or changed.has(incursions[k]): _liberate(k)
		for k:int in occupied:
			if changed.has(owner(k)): _touch(k)

func found(net):
	if not n: _allocate(net)
	while sources.size()<net.realms.seats.size():
		var i:=sources.size()
		colors.append(_choose_color(net,i))
		crowns.append(-1)
		sources.append({})
		sizes.append(0)
		previous.append(0)
		trend.append(0)
		# A convoy establishes a foothold. Later surveys grow it with local work.
		_inspect(net,i,net.towns[i].founded==0 or net.towns[i].pioneer)
	_politics(net)

func start(net):
	if net.realms.seats.is_empty(): return
	found(net)
	_process(net,2147483647)
	previous=sizes.duplicate()

func advance(net):
	active=true
	if crowns.size()!=net.realms.seats.size(): found(net)
	else: _politics(net)
	var tick:int=net.towns[0].tick
	if n.paved.size()!=paved_count:
		paved_count=n.paved.size()
		for c:Vector2i in n.paved:
			var k:=n.index(c)
			if costs[k]!=4:
				costs[k]=4
				_enqueue(k)
	for i in sources.size():
		if (tick+i*17)%INTERVAL==0: _inspect(net,i,false)
	if cursor<pending.size(): _process(net,BUDGET)
	if tick%360==0:
		for i in sizes.size():
			trend[i]=sizes[i]-previous[i]
			if trend[i]>=32: net.realms.count_event(net.towns[i].family.clock,i,"Expansión · celdas +",trend[i])
			previous[i]=sizes[i]

# Caches (edge contacts, costs, dirty tiles) are derived from these data.
# The exact queue order is part of the world, including halfway through a wave.
func capture(net) -> Dictionary:
	var mines:=[]
	for i in sources.size():
		mines.append(net.towns[i].quarries.duplicate())
	var queue:=PackedInt32Array()
	for i in range(cursor,pending.size()):
		var k:=pending[i]
		if n.bank[k]!=0 and n.costs[k]>0.: queue.append(k)
	var data:={"version":1,"field":field.duplicate(),"seeds":sources.duplicate(true),
		"queue":queue,"previous":previous.duplicate(),"trend":trend.duplicate(),
		"mines":mines,"colors":colors.duplicate()}
	if not pressure.is_empty(): data.pressure=pressure.duplicate()
	if not incursions.is_empty(): data.incursions=incursions.duplicate()
	return data

func _valid(k:int,value:int,count:int) -> bool:
	if k<0 or k>=field.size() or n.bank[k]==0 or n.costs[k]<=0.: return false
	var id:=((value&65535)>>3)-1
	return id>=0 and id<count and (value&7)<=Use.OUTSKIRTS and (value>>16)>0 and (value>>16)<=128

func restore(net,data) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	if not data.get("field") is PackedInt32Array or not data.get("queue") is PackedInt32Array: return false
	if not data.get("seeds") is Array or not data.get("mines") is Array or not data.get("colors") is PackedColorArray: return false
	if not data.get("previous") is PackedInt32Array or not data.get("trend") is PackedInt32Array: return false
	_allocate(net)
	var count:int=net.realms.seats.size()
	for key in ["seeds","mines","previous","trend","colors"]:
		if data[key].size()!=count: return false
	if data.field.size()!=field.size() or data.queue.size()>field.size(): return false
	for i in count:
		if not data.seeds[i] is Dictionary or not data.mines[i] is Dictionary: return false
		if data.colors[i]!=_choose_color(net,i): return false
		colors.append(data.colors[i])
		if data.previous[i]<0 or data.previous[i]>field.size() or absi(data.trend[i])>field.size(): return false
		for k in data.seeds[i]:
			var value=data.seeds[i][k]
			if not k is int or not value is int or not _valid(k,value,count) or ((value&65535)>>3)-1!=i: return false
			seeds[k]=maxi(seeds.get(k,0),value)
		sources.append(data.seeds[i].duplicate())
		for c in data.mines[i]:
			var use=data.mines[i][c]
			if not c is Vector2i or not use is Vector2i or not n.area.has_point(c): return false
			if use.x<1 or use.x>3 or use.y<0 or use.y>net.towns[0].tick: return false
			net.towns[i].quarries[c]=use
		crowns.append(-1)
		sizes.append(0)
	previous=data.previous.duplicate()
	trend=data.trend.duplicate()
	for k in field.size():
		var code:int=data.field[k]
		if code==0: continue
		if not _valid(k,code,count): return false
		field[k]=code
		occupied[k]=true
		sizes[owner(k)]+=1
	for k in data.queue:
		if k<0 or k>=field.size() or marked[k]!=0 or n.bank[k]==0 or n.costs[k]<=0.: return false
		_enqueue(k)
	for k:int in occupied: _edge(k)
	_politics(net)
	if not data.get("pressure",{}) is Dictionary: return false
	for k in data.get("pressure",{}):
		var value=data.pressure[k]
		if not k is int or not occupied.has(k) or not value is int or not _valid(k,value,count): return false
		pressure[k]=value
	if not data.get("incursions",{}) is Dictionary: return false
	for k in data.get("incursions",{}):
		var attacker=data.incursions[k]
		if not k is int or not occupied.has(k) or not attacker is int or attacker<0 or attacker>=count: return false
		var pair:Vector2i=net.realms.pair(crowns[owner(k)],crowns[attacker])
		if not net.strategy.enemies.has(pair): return false
		_occupy(k,attacker)
	active=true
	return true
