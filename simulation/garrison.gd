extends RefCounted

# The civil apprenticeship is kept for retirement. A posting never owns
# equipment, so finishing it cannot disarm a member of the standing army.
enum {CIVIL, SWORD, ARCHER, PIKE, SQUIRE, KNIGHT, GUARD, COMMANDER, GENERAL}
const UNITS:=["Civil","Espadachín","Arquero","Lancero","Escudero","Caballero","Guardia","Comandante","General"]
const RANKS:=["Recluta","Soldado","Veterano","Oficial","General"]
const DUTIES:=["Ronda de frontera","Custodia al líder","Vigila el camino","Protege el puente","Guardia del portón","Vigila el granero","Entrenamiento","Repara el equipo","Descansa en el patio","Ahuyenta lobos","Recupera la frontera"]
const RECLAIM:=10
enum {CALM, FLEE, COVER, RESIST, EXILE, RETURN, ENGAGE, RALLY, DOWN, SURRENDER, WATCH, HIDDEN}
const ALERT:=["","Huye del combate","A resguardo","Defensa civil","Evacúa a un aliado","Regresa a casa","En combate","Se repliega","Ha caído","Se ha rendido","Vigila la aldea","Se oculta fuera"]
const TOOLS:=["","Hoz","Martillo","Hacha","Pico","Azadón","Pala","Palo","Piedra"]
const RECORD:=[&"unit",&"army",&"rank",&"xp",&"morale",&"health",&"condition",&"post",&"rounds",&"alert",&"until",&"refuge",&"tool",&"target",&"strike",&"style",&"reaction",&"hit",&"position",&"previous",&"face",&"joined",&"sector"]
const LEDGER:=[&"casualties",&"unrest",&"evacuated",&"sheltered",&"resistance",&"repairs",&"repelled"]
var casualties:=0
var fallen_now:Array[int]=[]
var unrest:=0
var evacuated:=0
var sheltered:=0
var resistance:=0
var repairs:=0
var repelled:=0

const StatePage=preload("res://simulation/resident_page.gd")
static var has_roster:=StatePage.Motion.available and ClassDB.class_has_method(StatePage.Motion.CLASS,&"roster")
var native_rosters:=0
class Service:
	var state_page:StatePage
	var state_slot:=-1
	var unit:=0:
		set(value):
			unit=value
			if state_page: state_page.change(state_slot,StatePage.UNIT,value)
	var army:=-1:
		set(value):
			army=value
			if state_page: state_page.change(state_slot,StatePage.ARMY,value)
	var rank:=0:
		set(value):
			rank=value
			if state_page: state_page.change(state_slot,StatePage.RANK,value)
	var xp:=0:
		set(value):
			xp=value
			if state_page: state_page.change(state_slot,StatePage.XP,value)
	var morale:=75
	var health:=100
	var condition:=100
	var post:=0
	var rounds:=0
	var alert:=0:
		set(value):
			alert=value
			if state_page: state_page.change(state_slot,StatePage.ALERT,value)
	var until:=0
	var refuge:=Vector2i(-1,-1)
	var tool:=0
	var target:=-1
	var strike:=-100
	var style:=0
	var reaction:=0
	var hit:=-100:
		set(value):
			hit=value
			if state_page: state_page.change(state_slot,StatePage.HIT,value)
	var position:=Vector3.ZERO
	var previous:=Vector3.ZERO
	var face:=Vector3.RIGHT
	var joined:=-1:
		set(value):
			joined=value
			if state_page: state_page.change(state_slot,StatePage.JOINED,value)
	var sector:=0

	func reset():
		alert=CALM
		until=0
		refuge=Vector2i(-1,-1)
		tool=0
		target=-1
		strike=-100
		hit=-100
		reaction=0
		joined=-1

	func caption(roaming:bool) -> String:
		if alert==RESIST and tool==8: return "Lanza piedras"
		if alert!=CALM: return ALERT[alert]
		return DUTIES[post] if unit and roaming else ""

	func pieces(gear:int) -> String:
		var parts:=PackedStringArray()
		if gear&1: parts.append("Lanza")
		elif gear&4: parts.append("Arco")
		elif gear&8: parts.append("Espada")
		else: parts.append("Sin arma")
		if gear&2: parts.append("coraza y casco")
		if gear&16: parts.append("escudo")
		return " · ".join(parts)

# Patrol destinations are derived, never persisted. Recompute only on departure.
var network:WeakRef

static func zone(net,i:int,c:Vector2i) -> int:
	var j:int=net.territory.at(c)
	if j<0 or i>=net.realms.seats.size(): return 0
	if net.territory.contested(net.territory.n.index(c),net): return 4
	var a:int=net.realms.seats[i].capital
	var b:int=net.territory.flag(net.territory.n.index(c))
	if a==b: return 1
	if net.realms.ties[net.realms.pair(a,b)].score>=net.realms.ALLY: return 2
	if net.realms.enemies.has(net.realms.pair(a,b)): return 3
	return 3 if net.mode==net.WAR and net.leg!=net.BACK and net.origin in [a,b] and net.realms.seats[net.dest].capital in [a,b] else 0

func changed(i:int):
	if network:
		var net=network.get_ref()
		if net: net.changed(i)

func log_event(t,kind:String):
	var net=network.get_ref() if network else null
	if net: net.realms.count_event(t.family.clock,t.number,kind)

func enlist(p,cap:int):
	changed(p.village)
	p.service.unit=GUARD
	p.service.army=cap
	p.service.rounds=p.id%7
	specialize(p)

func specialize(p):
	var s:Service=p.service
	s.rank=4 if s.xp>=110 else (3 if s.xp>=48 else (2 if s.xp>=22 else int(s.xp>=6)))
	if p.gear&4: s.unit=ARCHER
	elif s.rank>=3: s.unit=GENERAL if s.rank==4 else COMMANDER
	elif p.gear&8: s.unit=KNIGHT if s.rank>=2 else SWORD
	elif p.gear&16 and p.id%3==1: s.unit=SQUIRE
	elif p.gear&1 and p.id%3!=2: s.unit=PIKE
	else: s.unit=GUARD

static func interrupt(t,p):
	if p.travel>0.:
		t.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
		p.current=t.point(p.cell)
		p.travel=0.
	t._release(p)

func _retire(t,p):
	interrupt(t,p)
	t.tech.release(t,p.id)
	p.service.unit=CIVIL
	changed(t.number)
	p.service.army=-1
	t.family.record(t,p.first_name+" se retira del ejército")

# Header from roster.hpp, then n retirement slots, n (id, kit/rank/unit)
# pairs and up to four ordered equipment lists. Only changed guards return.
const ROSTER_HEADER:=8
const HOLDERS:=[&"spears",&"armor",&"bows",&"swords"]
func _roster_native(t,net,cap:int,urgent:bool) -> bool:
	var page:StatePage=t.state
	if not page or t.state_dirty or page.count!=t.living.size() or page.count<StatePage.MIN_RESIDENTS: return false
	var n:=page.count
	var tech=t.tech
	var spec:=PackedInt32Array([n,t.people.size(),net.realms.seats[t.number].leader,int(urgent),
		int(t.damage.available(t.Damage.HOUSE,t.depot)),tech.total(0),tech.total(1),tech.total(2),tech.total(3),
		net.realms.chief(t.number),Rules.percent(_war(t,net)) if n>Rules.LEVY_AFTER else 0])
	var out:=PackedInt32Array()
	out.resize(ROSTER_HEADER+7*n)
	var args:=[spec,page.facts,out,tech.spears,tech.armor,tech.bows,tech.swords]
	var count:int=ClassDB.class_call_static(StatePage.Motion.CLASS,&"roster",args)
	if count<0: return false
	out=args[2]
	args.clear() # Release shared inputs before the setters change the page.
	native_rosters+=1
	for i in out[0]: _retire(t,t.people[out[ROSTER_HEADER+i]])
	for i in count:
		var offset:=ROSTER_HEADER+n+2*i
		var p=t.people[out[offset]]
		var code:=out[offset+1]
		var s:Service=p.service
		if i>=count-out[2]:
			interrupt(t,p)
			changed(p.village)
			s.army=cap
			s.rounds=p.id%7
		p.gear=code&31
		s.rank=(code>>5)&7
		s.unit=code>>8
	if out[1]==0 and out[2]>0:
		net.realms.record(t.family.clock,"Guardia de %s · %d soldados"%[net.Realms.place_name(t.number),out[2]])
	if out[4]>=0:
		var start:=ROSTER_HEADER+3*n
		for k in 4:
			tech.set(HOLDERS[k],out.slice(start,start+out[4+k]))
			start+=out[4+k]
	return true

const Rules=preload("res://simulation/civic_rules.gd")
var captain:=-1
var checked:=Vector3i(-1,-1,-1)

func _war(t,net) -> int:
	return net.realms.war_skill(t.number) if net.realms.chief(t.number)>=0 else -1

func limit(t,net) -> int:
	var adults:=0
	for p in t.living:
		if p.age>=Rules.ADULT: adults+=1
	return Rules.quota(t.living.size(),adults,_war(t,net))

func _position(p) -> Vector3:
	return p.service.position if p.service.joined>=0 else p.current

func fallen(t,p):
	var at:=_position(p)
	var distance:=INF
	captain=-1
	for q in t.living:
		if q==p or not q.service.unit or q.service.health<=0: continue
		var d:=at.distance_squared_to(_position(q))
		if d<distance:
			captain=q.id
			distance=d

func lead(t,ids:Array):
	if ids.is_empty(): return
	var index:=ids.find(captain)
	if index<0: captain=ids[0]
	elif index>0:
		ids[index]=ids[0]
		ids[0]=captain

func _promote(t,net):
	if captain>=0:
		var p=t.people[captain]
		if not p.alive or p.village!=t.number or not p.service.unit or p.service.health<=0: captain=-1
	if captain<0:
		var rank:=-1
		for p in t.living:
			if p.service.unit and p.service.health>0 and p.service.rank>rank:
				rank=p.service.rank
				captain=p.id
	for f in net.strategy.fronts:
		if f.origin!=t.number or f.phase==net.strategy.RETURN or f.party.is_empty(): continue
		if captain not in f.party: captain=f.party[0]
		f.banner=captain

# Prefer retiring guards at home. Only enter the deployed dictionaries on
# an actual overrun. Clean both endpoints of shots and reservations once.
func _release_excess(t,net,ids:Array):
	var removed:={}
	var s=net.strategy
	for id in ids:
		var p=t.people[id]
		if s.deployed.has(id):
			var f:Dictionary=s.deployed[id]
			s._demob(net,t,p,s.wars.get(f.war,{}))
			removed[id]=true
		_retire(t,p)
	if removed.is_empty(): return
	for f in s.fronts.duplicate():
		f.party=f.party.filter(func(id): return not removed.has(id))
		f.defenders=f.defenders.filter(func(id): return not removed.has(id))
		f.shots=f.shots.filter(func(shot):return not removed.has(shot[0]) and not removed.has(shot[1]))
		if f.party.is_empty():
			if f.phase==s.RETURN: s.fronts.erase(f)
			else: s.withdraw(net,f,"Licenciamiento")
		elif f.get("banner",-1) not in f.party: f.banner=f.party[0]

func enforce(t,net,force:=false):
	if t.number>=net.realms.seats.size(): return
	var key:=Vector3i(t.living.size(),net.realms.chief(t.number),net.realms.king(t.number))
	if not force and checked==key and (captain<0 or t.people[captain].service.unit): return
	checked=key
	var adults:=0
	var reserved:=0
	var mandatory:Array[int]=[]
	var ranks:Array[int]=[]
	var away:Array[int]=[]
	for p in t.living:
		if p.age>=Rules.ADULT: adults+=1
		if not p.service.unit: continue
		# The original pre-front expedition must finish before its
		# booked participants can be released from the legacy ledger.
		if net.mode==net.WAR and (p.id in net.party or p.id in net.campaign.defenders):
			reserved+=1
			continue
		if p.id==key.z or p.id==key.y or p.age<Rules.ADULT: mandatory.append(p.id)
		elif net.strategy.deployed.has(p.id) or p.id==captain: away.append(p.id)
		else: ranks.append(p.id)
	var extra:=reserved+ranks.size()+away.size()-Rules.quota(key.x,adults,_war(t,net))
	if extra>0:
		ranks.reverse()
		away.reverse()
		ranks.append_array(away)
		mandatory.append_array(ranks.slice(0,extra))
	if not mandatory.is_empty(): _release_excess(t,net,mandatory)
	_promote(t,net)

func roster(t,net,urgent:=false):
	if t.number>=net.realms.seats.size(): return
	enforce(t,net)
	_recruit(t,net,urgent)
	_promote(t,net)

func _recruit(t,net,urgent:bool):
	if t.number>=net.realms.seats.size(): return
	var cap:int=net.realms.seats[t.number].capital
	if t.living.size()<=Rules.LEVY_AFTER or net.strategy.pending_annexations.has(t.number): return
	if has_roster and StatePage.Motion.available and _roster_native(t,net,cap,urgent): return
	var force:Array[int]=[]
	var pool:Array[int]=[]
	var adults:=0
	var evacuation:=false
	for p in t.living:
		if not p.service.unit and p.service.alert: evacuation=true
		if p.age<18: continue
		adults+=1
		if p.service.unit:
			if p.age>=63 and not p.booked and p.service.alert==CALM:
				_retire(t,p)
			else:
				force.append(p.id)
			continue
		if p.age>=63 or p.booked or p.cargo!=t.EMPTY or p.peer>=0 or p.service.alert: continue
		if not urgent and (p.bridge_work or p.task not in [t.IDLE,t.ROAM]): continue
		if net.has_office(t.number,p.id): continue
		pool.append(p.id)
	# Children never count towards the levy. Leave a civilian workforce.
	var goal:=Rules.quota(t.living.size(),adults,_war(t,net))
	var first:=force.is_empty()
	for id in pool:
		if force.size()>=goal: break
		var p=t.people[id]
		interrupt(t,p)
		enlist(p,cap)
		force.append(id)
	if first and not force.is_empty(): net.realms.record(t.family.clock,"Guardia de %s · %d soldados"%[net.Realms.place_name(t.number),force.size()])
	# Never issue upgrades in the field. Only a home arsenal can supply them.
	var local:Array[int]=[]
	for id in force:
		# Keep returning guards equipped until the civilians are back home.
		if evacuation and t.people[id].gear!=0: continue
		if not t.people[id].booked and not t.people[id].service.alert: local.append(id)
	if t.damage.available(t.Damage.HOUSE,t.depot): t.tech.issue(t,local)
	for id in force: specialize(t.people[id])

func prepare(t,net):
	if not network: network=weakref(net)
	if t.tick%60==0:
		roster(t,net)
		unrest=maxi(0,unrest-1)

func _border(t,net,p) -> Vector2i:
	var dir:=Vector2.from_angle(p.id*2.4+p.service.rounds*.41)
	var best:Vector2i=t.site.store
	for k in range(3,32):
		var c:Vector2i=t.site.store+Vector2i((dir*k).round())
		var area:=zone(net,t.number,c)
		if area not in [1,4]: break
		if t.wards._reachable(t,c): best=c
	return best

# Use ordinary walking and reservations. Patrols reclaim land only on
# arrival, and leave the district battle system in charge of sieges.
func _patrol(t,net,p) -> bool:
	var land=net.territory
	if not land.patrols.has(t.number): return false
	var cells:Array=land.patrols[t.number].keys()
	var start:int=(p.id+p.service.rounds)%cells.size()
	for j in mini(4,cells.size()):
		var k:int=cells[(start+j)%cells.size()]
		if land.control.has(k) or land.disputed.has(k): continue
		var goal:Vector2i=land.cell(k)
		if not t.wards._reachable(t,goal): goal=t.wards._neighbour(t,goal,p.id)
		if goal==t.Site.NONE or t.wards._busy(t,goal)>=2 or not t._plan(p,t.ROAM,goal,5): continue
		p.service.post=RECLAIM
		net.strategy.patrol(net,t.number,p.id,k)
		p.service.sector=zone(net,t.number,p.cell)
		return true
	return false

func assign(t,p):
	var net=network.get_ref()
	var s:Service=p.service
	s.post=s.rounds%7
	s.rounds+=1
	if s.condition<=78: s.post=7
	elif p.energy<.28: s.post=8
	elif s.rounds%2 and _patrol(t,net,p): return
	if t.living.size()>=48 and s.rounds%3!=0 and s.post<7 and t.wards.stroll(t,p):
		s.sector=zone(net,t.number,p.cell)
		return
	var goal:Vector2i=t.site.store
	var yard:Vector2i=t.wards.yard
	var quarters:Vector2i=t.huts[t.lodge].door if t.lodge>=0 else t.site.store
	var watch:=18
	match s.post:
		0: goal=_border(t,net,p)
		1:
			var leader:int=net.realms.seats[t.number].leader
			if leader>=0: goal=t.people[leader].cell
		2:
			for k in net.links.size():
				var link:Vector2i=net.links[k]
				if t.number not in [link.x,link.y]: continue
				var path:PackedVector2Array=net.roads[k]
				if path.is_empty(): continue
				var n:=mini(path.size()/3,12)
				goal=Vector2i(path[n if t.number==link.x else -1-n])
				break
		3:
			if t.crossing.span!=Vector2i.ZERO: goal=Vector2i(t.crossing.span.x,t.crossing.row)
			else: goal=t.site.water
		4:
			if not t.works.gates.is_empty(): goal=t.works.gates[s.rounds%t.works.gates.size()].cell
			elif not t.wards.towers.is_empty(): goal=t.wards.towers[0]
			else: goal=_border(t,net,p)
		5: goal=t.huts[t.granary].door if t.granary>=0 else quarters
		6:
			if t.wards.train(t,p): return
			goal=quarters
		7,8:
			goal=yard if yard!=t.Site.NONE else quarters
			watch=42
	if s.post in [1,4,5,7,8]: goal=t.wards._neighbour(t,goal,p.id)
	if not t.wards._reachable(t,goal) or not t._plan(p,t.ROAM,goal,watch):
		t._plan(p,t.ROAM,t.site.store,10)
	s.sector=zone(net,t.number,p.cell)

func complete(t,p):
	var s:Service=p.service
	if p.task==t.TRAIN:
		s.xp=mini(21,s.xp+1) if s.xp<21 else s.xp
		specialize(p)
	elif p.task==t.ROAM:
		if s.post in [0,RECLAIM] and network:
			var net=network.get_ref()
			if net: net.territory.recover(net,t.number,p.cell)
		if s.post==7:
			s.condition=100
			repairs+=1
		if s.post==8:
			p.energy=minf(1.,p.energy+.68)
			p.rests+=1
