extends RefCounted

# Manual interventions use the same damage records, evacuation, wildlife
# slots and fire frontier as storms and raids. Never retarget a manual bolt.
const Sim=preload("res://simulation/walkers.gd")
const Town=Sim.Settlement
enum {NONE,IGNITE,DOUSE,LIGHTNING}
const KEYS:=[0,KEY_F15,KEY_F16,KEY_F17,KEY_F18,KEY_F19,KEY_F20,KEY_F21]

static func cast(sim:Sim,point:Vector3,bolt:bool) -> bool:
	var c:=Vector2i(roundi(point.x),roundi(point.z))
	if sim.map.version<2 or not sim.nav.area.has_point(c): return false
	var w:=sim.weather
	if bolt:
		if w.mode==w.AUTO and not w.until: w._change(sim,w.CLEAR)
		w.last_cell=c
		w.last_tick=sim.tick
		w.strikes+=1
		w.manual_point=point
		_shock(sim,Vector2(point.x,point.z))
	var lit:=w.hit_bridge(sim,c,bolt)
	var reached:=lit
	for t in sim.routes.towns:
		var displaced:=false
		for key:Vector2i in t.damage.targets(t):
			if key.x==Town.Damage.BRIDGE: continue
			var at:=sim.wild.Brigade.center(t,key)
			var distance:=c.distance_squared_to(at)
			if key.x==Town.Damage.HOUSE:
				var rect:=sim.wild.risk.footprint(t,key.y)
				distance=c.distance_squared_to(c.clamp(rect.position,rect.end-Vector2i.ONE))
			if distance>(4 if bolt else 0): continue
			if t.damage.sites.has(key) and not t.damage.sites[key].hp: continue
			t.damage.strike(t,key,36 if bolt else 9,true)
			reached=true
			if t.damage.sites[key].fire: lit=true
			if key.x==Town.Damage.HOUSE: displaced=true
		if displaced: Town.Evac.rehouse(sim.routes,t)
	if sim.eco.trees.has(c):
		lit=sim.wild.light(sim,c) or sim.wild.fires.has(c) or lit
	elif not reached and sim.map.distance_to_bank(c.x,c.y)>=0. and not bolt:
		lit=sim.wild.light_ground(sim,c)
	if bolt:
		for y in range(c.y-1,c.y+2):
			for x in range(c.x-1,c.x+2):
				var v:=Vector2i(x,y)
				if v!=c and not sim.wild.wet.has(v) and sim.wild.light(sim,v): lit=true
		w.lit=lit
		if lit: w.ignitions+=1
	return lit

static func _shock(sim:Sim,point:Vector2):
	for i in sim.animals.size():
		if sim.animals[i].action==Sim.ABSENT: continue
		var at:=sim.positions[i]
		if point.distance_squared_to(Vector2(at.x,at.z))<=2.25:
			sim.take_prey(i)
			sim.wild.risk.animals_lost+=1
	for t in sim.routes.towns:
		for p:Town.Person in t.living.duplicate():
			var s:=p.service
			var at:=s.position if s.joined>=0 else p.current
			var d:=point.distance_squared_to(Vector2(at.x,at.z))
			if d>4. or s.health<=0: continue
			# A legacy village can be struck before its first unpaused tick.
			sim.routes.campaign.active=true
			s.hit=sim.tick
			s.health=maxi(0,s.health-(60 if d<1. else 30))
			if s.health==0:
				sim.eco.reaction(at,3,p.id)
				sim.wild.risk.burns.erase(p.id)
				sim.wild.risk._loss(sim,p,"rayo")
				if t.completed>=2: t.family.house(t)
				sim.routes.realms.sync(sim.routes.towns)
				sim.routes.sovereignty.reconcile(sim.routes)
				continue
			s.morale=maxi(0,s.morale-16)
			t.guard.changed(t.number)
