extends RefCounted

const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
const Brigade=preload("res://simulation/brigade.gd")
var risk:=preload("res://simulation/fire_risk.gd").new()
const LIFE:=260
const REACH:=3
var fires:Dictionary[Vector2i,int]={}
var ground:Dictionary[Vector2i,int]={}
var wet:Dictionary[Vector2i,int]={}
var burned:=0
var extinguished:=0
var attacks:=0
var hunted:=0
var revision:=0
var now:=0

func light(sim:Sim,c:Vector2i) -> bool:
	if sim.map.version<2 or fires.has(c) or not sim.eco.trees.has(c): return false
	wet.erase(c)
	fires[c]=sim.tick
	now=sim.tick
	revision+=1
	return true

func light_ground(sim:Sim,c:Vector2i) -> bool:
	if sim.map.craters.flood.has(c): return false
	if fires.has(c): return true
	var fuel:=1.-sim.map.moisture(c.x,c.y)
	var duration:=24 if sim.nav.paved.has(c) else 65+roundi(55*fuel)
	ground[c]=sim.tick+clampi(duration-sim.weather.damp/2,15,120)
	now=sim.tick
	fires[c]=now
	revision+=1
	return true

func douse(c:Vector2i,radius:=5) -> int:
	var count:=0
	for cell in fires.keys():
		if c.distance_squared_to(cell)<=radius*radius:
			fires.erase(cell)
			if not ground.erase(cell): wet[cell]=now+180
			count+=1
	if count: revision+=1
	return count

# Propagate only from a live canopy. Firebreaks, wet ground and the river
# limit sparks. Stagger cohorts so a whole woodland never scans at once.
func _embers(sim:Sim,c:Vector2i,age:int):
	if sim.weather.damp>0 and posmod(hash(Vector3i(c.x,c.y,sim.tick)),100)<sim.weather.damp*3/4: return
	var bank:=sim.nav.bank[sim.nav.index(c)]
	var count:=0
	var offset:=posmod(hash(c)+age*13,49)
	for j in 49:
		var i:=(offset+j*17)%49
		var v:=c+Vector2i(i%7-REACH,i/7-REACH)
		if not sim.eco.trees.has(v) or fires.has(v) or wet.has(v): continue
		if bank!=sim.nav.bank[sim.nav.index(v)]: continue
		var d:=c.distance_squared_to(v)
		if d>10 or (d>5 and sim.map.moisture(v.x,v.y)>.72): continue
		if d>5 and sim.nav.paved.has(Vector2i(Vector2(v+c)*.5)): continue
		if light(sim,v): count+=1
		if count>=2: return

func advance(sim:Sim):
	now=sim.tick
	if not wet.is_empty():
		for c in wet.keys():
			if wet[c]<=now or not sim.eco.trees.has(c): wet.erase(c)
	if sim.tick%20==0:
		for t in sim.routes.towns:
			for k in t.damage.sites:
				if t.damage.sites[k].fire<10 or sim.tick-t.damage.sites[k].since>20: continue
				var at:=t.damage.point(t,k)
				_embers(sim,Vector2i(roundi(at.x),roundi(at.z)),sim.tick)
	if not fires.is_empty():
		for c in fires.keys():
			var age:=sim.tick-fires[c]
			if ground.has(c):
				if now>=ground[c]:
					ground.erase(c)
					fires.erase(c)
					revision+=1
				elif age==32: _embers(sim,c,age)
				continue
			var tree:Sim.Ecosystem.Plant=sim.eco.trees.get(c)
			if not tree or age>=LIFE:
				fires.erase(c)
				revision+=1
				if tree:
					sim.eco.deaths+=1
					sim.eco._remove(tree)
					burned+=1
			elif age==52+posmod(hash(c),14) or age==132:
				_embers(sim,c,age)
	risk.advance(sim)
	if sim.town and not sim.animals.is_empty() and sim.tick%10==0: encounter(sim)

func encounter(sim:Sim):
	# Keep one candidate per occupied cell, rotating when people share a
	# plaza. Query the neighbouring bins only, never people x animals.
	var bins:Dictionary[Vector2i,Dictionary]={}
	for t in sim.routes.towns:
		for p in t.living:
			if risk.burns.has(p.id) or p.age<18 or p.booked or p.sheltered or p.service.alert or p.due or p.service.joined>=0: continue
			if p.task in [Town.SAIL,Town.MARCH,Town.WITHDRAW,Town.MEET,Town.TRAIN]: continue
			if sim.tick-p.service.hit<32: continue
			var bin:=p.cell/7
			if not bins.has(bin): bins[bin]={}
			var prior:Town.Person=bins[bin].get(p.cell)
			if not prior or posmod(p.id+sim.tick/10,31)<posmod(prior.id+sim.tick/10,31): bins[bin][p.cell]=p
	for i in sim.animals.size():
		var a:=sim.animals[i]
		if risk.burns.has(-1-i) or a.action in [sim.ABSENT,sim.FEED,sim.HUNT,sim.FLEE] or a.kind==sim.FOX: continue
		var wolf:=a.kind==sim.WOLF
		var boar:=a.kind==sim.BOAR
		var danger:=wolf and a.appetite>=.5
		var key:=a.cell/7
		var nearest:=INF
		var target:Town.Person
		for z in range(key.y-1,key.y+2):
			for x in range(key.x-1,key.x+2):
				var cell:=Vector2i(x,z)
				if not bins.has(cell): continue
				for p:Town.Person in bins[cell].values():
					var d:=a.cell.distance_squared_to(p.cell)
					if d>=nearest or d>36 or sim.tick-p.service.hit<32: continue
					if sim.nav.regions[sim.nav.index(a.cell)]!=sim.nav.regions[sim.nav.index(p.cell)]: continue
					var close:=d<=2 and sim.positions[i].distance_to(p.current)<1.85 and sim.nav.edge_clear(a.cell,p.cell)
					if not danger and not (boar and close):
						if wolf or p.appetite<.41 or p.energy<.31 or p.service.unit or p.cargo!=Town.EMPTY: continue
						if p.task not in [Town.ROAM,Town.IDLE]: continue
					nearest=d
					target=p
		if not target: continue
		var t:=sim.routes.towns[target.village]
		var contact:=nearest<=2 and sim.positions[i].distance_to(target.current)<1.85 and sim.nav.edge_clear(a.cell,target.cell)
		if danger or (boar and contact):
			if contact:
				_bite(sim,t,target,i)
				bins[target.cell/7].erase(target.cell)
			elif a.travel==0.:
				var route:=sim.nav.path(a.cell,target.cell)
				if route.size()>1 and route.size()<=10:
					sim._release(a)
					a.action=sim.EXPLORE
					a.path=route
					a.waypoint=1
		elif contact or (nearest<=9 and t.tech.known(t.tech.LAMELLAR) and _clear(sim,target.cell,a.cell)):
			sim.take_prey(i,true)
			hunted+=1
			target.appetite=maxf(0.,target.appetite-.58)
			target.energy=maxf(0.,target.energy-.06)
			t._event(target.first_name+" cazó "+sim.SPECIES[a.kind].to_lower())
			bins[target.cell/7].erase(target.cell)
		elif target.travel==0. and not target.walking():
			t._plan(target,Town.ROAM,a.cell,8)

func _clear(sim:Sim,origin:Vector2i,dest:Vector2i) -> bool:
	var path:=sim.nav.path(origin,dest)
	return not path.is_empty() and path.size()<=4

func _bite(sim:Sim,t:Town,p:Town.Person,index:int):
	var a:=sim.animals[index]
	var s:=p.service
	attacks+=1
	s.hit=t.tick
	s.health=maxi(mini(8,s.health),s.health-(10 if s.unit else (23 if a.kind==sim.WOLF else 16)))
	s.morale=maxi(0,s.morale-7)
	t.guard.changed(t.number)
	t._event(sim.SPECIES[a.kind]+" atacó a "+p.first_name)
	if s.unit and s.health>40:
		sim.take_prey(index)
		hunted+=1
		return
	a.appetite=.12
	if a.travel==0.:
		sim._release(a)
		sim._stop(a,sim.FEED,26)
		sim.speeds[index]=0.
	if p.travel>0. or p.cargo!=Town.EMPTY: return
	var away:=Vector2(p.cell-a.cell).normalized()
	if away==Vector2.ZERO: away=Vector2.from_angle(p.id*2.4)
	for angle in [0.,.7,-.7,1.25,-1.25]:
		var goal:=p.cell+Vector2i((away.rotated(angle)*5.).round())
		if not t.wards._reachable(t,goal): continue
		t._release(p)
		if t._plan(p,Town.ROAM,goal,12): return

func capture(sim:Sim) -> Dictionary:
	var live:=fires.duplicate()
	for c in live.keys():
		if not sim.eco.trees.has(c) and not ground.has(c): live.erase(c)
	var damp:=wet.duplicate()
	for c in damp.keys():
		if not sim.eco.trees.has(c): damp.erase(c)
	var result:={"fires":live,"wet":damp,"burned":burned,"attacks":attacks,"hunted":hunted,
		"extinguished":extinguished,"buckets":Brigade.capture(sim),"risk":risk.capture()}
	if not ground.is_empty(): result.ground=ground.duplicate()
	return result

func restore(sim:Sim,data) -> bool:
	if not data is Dictionary or not data.get("fires") is Dictionary: return false
	for key in ["burned","attacks","hunted","extinguished"]:
		if not data.get(key) is int or data[key]<0: return false
	if data.burned>sim.eco.deaths or data.hunted>sim.kills: return false
	var patches=data.get("ground",{})
	if not patches is Dictionary: return false
	for c in patches:
		if not c is Vector2i or not sim.nav.area.has_point(c) or not data.fires.has(c): return false
		if not patches[c] is int or patches[c]<=sim.tick or patches[c]>sim.tick+120: return false
		ground[c]=patches[c]
	for c in data.fires:
		var start=data.fires[c]
		if not c is Vector2i or (not sim.eco.trees.has(c) and not ground.has(c)) or not start is int: return false
		if start<0 or start>sim.tick or sim.tick-start>=LIFE: return false
		fires[c]=start
	if not data.get("wet") is Dictionary: return false
	now=sim.tick
	for c in data.wet:
		var end=data.wet[c]
		if not c is Vector2i or not sim.eco.trees.has(c) or fires.has(c): return false
		if not end is int or end<=now or end>now+180: return false
		wet[c]=end
	burned=data.burned
	attacks=data.attacks
	hunted=data.hunted
	extinguished=data.extinguished
	return Brigade.restore(sim,data.get("buckets")) and risk.restore(sim,data.get("risk"))
