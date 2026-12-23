extends RefCounted

# Simulation time in 100 ms steps. No camera or global RNG is involved in
# natural weather. Only a player-requested storm supplies a first strike area.
enum {AUTO, CLEAR, RAIN, STORM}
const NAMES:=["Automático","Despejado","Lluvia","Tormenta"]
const NONE:=Vector2i(1000000,1000000)
const TARGET:=[0,0,52,100]
var mode:=AUTO
var sky:=CLEAR
var until:=0
var next_bolt:=0
var aim:=NONE
var amount:=0
var damp:=0
var strikes:=0
var ignitions:=0
var quenched:=0
var last_cell:=NONE
var manual_point:=Vector3.INF
var last_tick:=-1
var lit:=false

func _roll(sim,salt:int,span:int) -> int:
	return posmod(hash(Vector3i(sim.map.world_seed,sim.tick,salt)),span)

func _change(sim,value:int):
	var previous:=sky
	sky=value
	next_bolt=sim.tick+17 if sky==STORM else 0
	aim=NONE
	until=0
	if mode!=AUTO: return
	match sky:
		CLEAR: until=sim.tick+680+_roll(sim,1,490)
		RAIN: until=sim.tick+(140 if previous==STORM else 260)+_roll(sim,2,150)
		STORM: until=sim.tick+280+_roll(sim,3,130)

func choose(sim,value:int,near:Vector2i=NONE):
	if value<AUTO or value>STORM or mode==value: return
	mode=value
	_change(sim,sky if mode==AUTO else mode)
	if mode==STORM and sim.nav.area.has_point(near): aim=near

func _target(sim) -> Vector2i:
	var c:=aim
	if c==NONE:
		var r:int=sim.map.extent-10
		c=Vector2i(_roll(sim,5,2*r)-r,_roll(sim,6,2*r)-r)
		# Some bolts fall in open ground or water, without fuel.
		if _roll(sim,7,5)==0: return c
	# Do not deflect a direct hit on a wooden span towards a nearby tree.
	for t in sim.routes.towns:
		var deck=t.crossing
		if deck.exists() and deck.solid(deck.at(c)): return c
	# Look for the nearest canopy on a bounded patch. Cell order must be
	# identical even after loading a save with a rebuilt plant index.
	var best:=c
	var score:=INF
	for z in range(-10,11):
		for x in range(-10,11):
			var v:=c+Vector2i(x,z)
			var d:=x*x+z*z
			if d>=score or d>100 or not sim.eco.trees.has(v): continue
			if sim.wild.wet.has(v) or sim.wild.fires.has(v): continue
			best=v
			score=d
	return best

func hit_bridge(sim,c:Vector2i,bolt:bool) -> bool:
	for t in sim.routes.towns:
		var deck=t.crossing
		if not deck.exists() or not deck.ignite(t,sim,c,bolt): continue
		if bolt: manual_point=deck.deck_point(t,deck.at(c))
		return true
	return false

func _strike(sim):
	manual_point=Vector3.INF
	last_cell=_target(sim)
	last_tick=sim.tick
	strikes+=1
	# Dry wood catches much more easily than wet wood. A deliberate
	# storm over dry trees has a predictable first ignition.
	var chance:=maxi(9,76-damp)
	if aim!=NONE and damp<20: chance=100
	aim=NONE
	lit=hit_bridge(sim,last_cell,true) or (not sim.wild.wet.has(last_cell) and _roll(sim,8,100)<chance and sim.wild.light(sim,last_cell))
	if lit: ignitions+=1
	next_bolt=sim.tick+86+_roll(sim,9,71)

func _cool(sim):
	var wild=sim.wild
	if amount<12: return
	var drop:=3 if amount<70 else 6
	for town in sim.routes.towns:
		var deck=town.crossing
		for i in deck.gaps:
			if deck.gaps[i]<=0: continue
			deck.gaps[i]=maxi(0,deck.gaps[i]-drop)
			if not deck.gaps[i]:
				deck.revision+=1
				quenched+=1
		for key in town.damage.sites:
			var d:Dictionary=town.damage.sites[key]
			if d.fire<=0: continue
			if d.fire<=drop:
				town.damage.quench(town,key)
				quenched+=1
			else:
				d.fire-=drop
				town.damage.revision+=1
	if wild.fires.is_empty(): return
	for c in wild.fires.keys():
		var age:int=sim.tick-wild.fires[c]
		if age<20: continue
		# Independent cooling avoids extinguishing the entire forest on one tick.
		var chance:=amount/4+damp/7
		if posmod(hash(Vector3i(c.x,c.y,sim.tick)),100)>=chance: continue
		wild.fires.erase(c)
		if not wild.ground.erase(c): wild.wet[c]=sim.tick+180
		wild.revision+=1
		quenched+=1

func advance(sim):
	if mode==AUTO:
		if not until: _change(sim,CLEAR)
		elif sim.tick>=until:
			match sky:
				CLEAR: _change(sim,RAIN if _roll(sim,4,3)==0 else STORM)
				STORM: _change(sim,RAIN)
				RAIN: _change(sim,CLEAR)
	amount=clampi(TARGET[sky],amount-3,amount+3)
	if amount>=15: damp=mini(100,damp+1)
	elif sim.tick%4==0: damp=maxi(0,damp-1)
	if sky==STORM and sim.tick>=next_bolt: _strike(sim)
	if amount>0 and sim.tick%10==0: _cool(sim)

func capture() -> Dictionary:
	return {"mode":mode,"sky":sky,"until":until,"next":next_bolt,"aim":aim,
		"amount":amount,"damp":damp,"strikes":strikes,"ignitions":ignitions,
		"quenched":quenched,"cell":last_cell,"tick":last_tick,"lit":lit}

func restore(sim,d) -> bool:
	if not d is Dictionary: return false
	for k in ["mode","sky","until","next","amount","damp","strikes","ignitions","quenched","tick"]:
		if not d.get(k) is int or (k!="tick" and d[k]<0): return false
	if not d.get("aim") is Vector2i or not d.get("cell") is Vector2i or not d.get("lit") is bool: return false
	if d.sky<CLEAR or d.sky>STORM or (d.mode!=AUTO and d.mode!=d.sky): return false
	if d.amount>100 or d.damp>100 or d.ignitions>d.strikes: return false
	if d.mode==AUTO:
		if d.until<=sim.tick or d.until>sim.tick+1170: return false
	elif d.until!=0: return false
	if d.sky==STORM:
		if d.next<=sim.tick or d.next>sim.tick+156: return false
	elif d.next!=0: return false
	if d.aim!=NONE and (d.mode!=STORM or not sim.nav.area.has_point(d.aim)): return false
	if d.strikes==0:
		if d.cell!=NONE or d.tick!=-1 or d.lit: return false
	elif d.tick<0 or d.tick>sim.tick or not sim.nav.area.has_point(d.cell): return false
	mode=d.mode
	sky=d.sky
	until=d.until
	next_bolt=d.next
	aim=d.aim
	amount=d.amount
	damp=d.damp
	strikes=d.strikes
	ignitions=d.ignitions
	quenched=d.quenched
	last_cell=d.cell
	last_tick=d.tick
	lit=d.lit
	return true
