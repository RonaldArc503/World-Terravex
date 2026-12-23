extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Army=preload("res://simulation/garrison.gd")
const Motion=preload("res://simulation/native_motion.gd")
static var has_contingents:=Motion.available and ClassDB.class_has_method(Motion.CLASS,&"contingents")
enum {CUT, OVERHEAD, THRUST, BOW, STONE}
enum {HURT, PARRY, BLOCK, DODGE, PIERCE}
const CONTACT:=[5,6,4,8,5]
const RECOVER:=[11,13,10,16,16]
const APPROACH:=20
const DISTANCE:=1.62
const RETREAT:=16

static func arena(t:Town) -> Vector3:
	if t.works.alarm>=0:
		var gate=t.works.gates[t.works.alarm]
		return t.point(gate.cell+gate.face*3)
	return t.point(t.wards.yard)+Vector3.BACK*1.6 if t.wards.yard!=t.Site.NONE else t.point(t.site.store)

static func _pos(p:Town.Person) -> Vector3:
	return p.service.position if p.service.joined>=0 else p.current

static func _unit(t:Town,p:Town.Person,index:int,side:float,axis:Vector3,center:Vector3,width:=4,field:=false):
	var s:=p.service
	if s.joined>=0: return
	s.alert=Army.ENGAGE if s.unit else Army.RESIST
	s.joined=t.tick
	var wing:=Vector3(-axis.z,0.,axis.x)
	var slot:=Vector3.ZERO
	# Strategic units deploy where their march actually ends. The older
	# scripted battle still uses its fixed formation and reverse road.
	if field:
		slot=p.current
		if side>0 and t.works.alarm>=0 and p.gear&4 and index<2:
			var g=t.works.gates[t.works.alarm]
			if g.level==2 and t.works.portal(t.works.alarm) and p.cell.distance_squared_to(g.cell)<=6:
				slot=t.point(g.cell+t.works.side(g)*(2 if index%2==0 else -2))+Vector3.UP*4.19
	elif s.unit:
		var lane:=float(index%width)-(width-1)*.5
		var depth:=(4.3 if p.gear&4 else 1.35)+1.6*(index/width)
		if s.unit in [Army.COMMANDER,Army.GENERAL]: depth+=.6
		slot=center+axis*side*depth+wing*lane*1.62
		if side>0 and t.works.alarm>=0 and p.gear&4:
			var g=t.works.gates[t.works.alarm]
			if g.level==2 and index<2 and t.works.portal(t.works.alarm):
				slot=t.point(g.cell+t.works.side(g)*(2 if index%2==0 else -2))+Vector3.UP*4.19
		if slot.y<=center.y+2.:
			var cell:=Vector2i(roundi(slot.x),roundi(slot.z))
			if not t.nav.walkable(cell):
				var alternate:Vector2i=t.wards._neighbour(t,cell,p.id)
				if alternate!=t.Site.NONE: slot=t.point(alternate)
				else: slot=p.current
			else: slot.y=t.point(cell).y
	else: slot=p.current
	s.position=slot
	s.previous=slot
	s.face=-axis*side

static func _ready(p:Town.Person) -> bool:
	var r:=p.service
	return (r.alert==Army.ENGAGE or r.alert==Army.RESIST) and r.health>0

static func _distance(p:Town.Person,q:Town.Person) -> float:
	return _pos(p).distance_to(_pos(q))

static func _vulnerable(q:Town.Person) -> bool:
	return q.alive and q.age>=18 and not q.sheltered and q.service.health>0 and q.service.alert in [Army.CALM,Army.FLEE,Army.EXILE,Army.HIDDEN,Army.RETURN,Army.WATCH]

# The army's parallel planner only reads combatant snapshots. Merge local
# civilian targets afterwards, without rescanning the village per attacker.
class Bystanders:
	var bins:Dictionary[Vector2i,Array]={}
	var cache:Dictionary[Vector2i,Array]={}
	func add(p:Town.Person):
		var key:=Vector2i(floori(p.current.x/10.),floori(p.current.z/10.))
		if not bins.has(key): bins[key]=[]
		bins[key].append(p)
	func near(pos:Vector3) -> Array:
		if bins.is_empty(): return EMPTY
		var key:=Vector2i(floori(pos.x/10.),floori(pos.z/10.))
		if cache.has(key): return cache[key]
		var result:=[]
		for y in range(key.y-1,key.y+2):
			for x in range(key.x-1,key.x+2):
				var cell:=Vector2i(x,y)
				if bins.has(cell): result.append_array(bins[cell])
		cache[key]=result
		return result

static func _nearby(p:Town.Person,best:Town.Person,exposed:Array) -> Town.Person:
	if exposed.is_empty(): return best
	var cost:=minf(10.,_distance(p,best)-3.) if best else 10.
	if cost<=0.: return best
	for q:Town.Person in exposed:
		if not _vulnerable(q): continue
		var d:=_distance(p,q)
		if d<cost:
			best=q
			cost=d
	return best

static func _target(p:Town.Person,foes:Array,exposed:Array) -> Town.Person:
	var best:Town.Person
	var cost:=INF
	var at:=_pos(p)
	var target:=p.service.target
	for q:Town.Person in foes:
		var r:=q.service
		if (r.alert!=Army.ENGAGE and r.alert!=Army.RESIST) or r.health<=0: continue
		var d:=at.distance_to(r.position if r.joined>=0 else q.current)
		if d>13. and not r.unit and p.service.joined<0: continue
		var score:=d+(.7 if not r.unit else 0.)
		if q.id==target: score-=.62
		if r.unit==Army.SQUIRE: score-=.55
		if score<cost:
			cost=score
			best=q
	return _nearby(p,best,exposed)

static func _nerve(net,p:Town.Person,group:Array,foes:Array):
	var s:=p.service
	var friends:=0
	var losses:=0
	var inspiration:=0
	var opposition:=0
	var at:=_pos(p)
	for q:Town.Person in group:
		var r:=q.service
		if r.alert==Army.DOWN: losses+=1
		if (r.alert!=Army.ENGAGE and r.alert!=Army.RESIST) or r.health<=0: continue
		friends+=1
		if r.rank>=3 and at.distance_squared_to(r.position if r.joined>=0 else q.current)<49.:
			inspiration=maxi(inspiration,9 if r.rank==3 else 15)
	for q:Town.Person in foes:
		var r:=q.service
		if (r.alert==Army.ENGAGE or r.alert==Army.RESIST) and r.health>0: opposition+=1
	_resolve(net,p,friends,opposition,losses,inspiration)

static func _resolve(net,p:Town.Person,friends:int,opposition:int,losses:int,inspiration:int):
	var s:=p.service
	var loyalty:int=100-net.campaign.autonomy[p.village]
	var courage:=30+int(s.health*.34+p.energy*15.+loyalty*.08)+mini(12,s.xp/4)
	courage+=clampi((friends-opposition)*5,-32,16)+inspiration-losses*6
	courage+=(6 if p.gear&2 else 0)+(4 if p.gear&13 else -7)-int((100-s.condition)*.1)
	var c:=Vector2i(roundi(s.position.x),roundi(s.position.z))
	s.sector=Army.zone(net.network if net.campaign is Dictionary else net,p.village,c)
	courage+=[0,5,3,-4,-2][s.sector]
	if not s.unit: courage-=16
	s.morale=clampi(roundi(lerpf(s.morale,courage,.55)),0,100)
	if not s.unit and (s.morale<34 or s.health<23 or p.energy<.035):
		s.alert=Army.RALLY
		s.target=-1
		s.strike=-100
		s.until=net.towns[0].tick+26

static func cell_at(v:Vector3) -> Vector2i:
	return Vector2i(roundi(v.x),roundi(v.z))

# Commit the fighter's last footprint before the ordinary walker takes over.
# Never release a travel reservation twice or assign a tower as a road tile.
static func land(t:Town,p:Town.Person):
	var s:=p.service
	if s.joined<0 or p.walking(): return
	var c:=cell_at(s.position)
	if not t.nav.walkable(c):
		c=t.wards._neighbour(t,c,p.id)
		if c==t.Site.NONE: return
	if t.nav.regions[t.nav.index(c)]!=t.nav.regions[t.nav.index(p.cell)]: return
	t.nav.occupied[t.nav.index(p.cell)]-=1
	t.nav.occupied[t.nav.index(c)]+=1
	t.nav.clearings[c]=true
	p.cell=c
	p.previous=s.position
	p.current=t.point(c)

const ANGLES:=[0.,.7,-.7]
static func _step(t:Town,p:Town.Person,dir:Vector3,amount:float):
	var s:=p.service
	if dir.length_squared()<.001: return
	var from:=Vector2i(roundi(s.position.x),roundi(s.position.z))
	var planar:=Vector3(dir.x,0.,dir.z).normalized()
	var nav:=t.nav
	var direct:=s.position+planar*amount
	if roundi(direct.x)==from.x and roundi(direct.z)==from.y and nav.area.has_point(from) and not nav.barred.has(from):
		var idx:=nav.index(from)
		var level:=nav.heights[idx]
		if absf(level-direct.y)<=1.5 and nav.costs[idx]>0. and not nav.obstacles.has(from):
			direct.y=lerpf(direct.y,level,.38)
			s.position=direct
			return
	for angle:float in ANGLES:
		var dest:=direct if angle==0. else s.position+planar.rotated(Vector3.UP,angle)*amount
		var cell:=Vector2i(roundi(dest.x),roundi(dest.z))
		if not nav.area.has_point(cell) or (not nav.barred.is_empty() and nav.barred.has(cell)): continue
		var index:=nav.index(cell)
		if nav.costs[index]<=0. or nav.obstacles.has(cell): continue
		if from.x!=cell.x and from.y!=cell.y and (not nav.edge_clear(from,cell) or t.nav.barred.has(Vector2i(from.x,cell.y)) or t.nav.barred.has(Vector2i(cell.x,from.y))): continue
		var y:=nav.heights[index]
		if absf(y-s.position.y)>1.5: continue
		dest.y=lerpf(s.position.y,y,.38)
		s.position=dest
		return

# Walk around a corner rather than repeatedly pressing against its face.
# Use the cached terrain grid only when the direct step is obstructed.
static func _approach(t:Town,p:Town.Person,goal:Vector3,speed:float):
	var s:=p.service
	var start:Vector3=s.position
	var delta:=goal-start
	if delta.length_squared()<.04: return
	var here:=cell_at(start)
	var ahead:=cell_at(start+delta.normalized()*.85)
	if t.nav.edge_clear(here,ahead) and not t.nav.barred.has(ahead):
		_step(t,p,delta,speed)
		if s.position!=start: return
	var end:=cell_at(goal)
	if not t.nav.walkable(end): end=t.wards._neighbour(t,end,p.id)
	var path:PackedVector2Array=t.nav.path(here,end)
	if path.size()>1:
		var next:=Vector2i(path[1])
		if not t.nav.barred.has(next):
			_step(t,p,t.point(next)-start,speed)
			return
	_step(t,p,delta,speed)

static func _wound(t:Town,p:Town.Person,q:Town.Person,style:int,patrol:=false):
	var s:=p.service
	var victim:=q.service
	if victim.health==0 or q.sheltered or victim.alert==Army.SURRENDER: return
	var roll:=hash(Vector3i(p.id,q.id,t.tick))%100
	var ranged:=style>=BOW
	var armed:bool=q.gear&13!=0
	var shield:bool=q.gear&16!=0 and not q.gear&4
	var damage:=10 if not s.unit else (23 if p.gear&8 else (19 if p.gear&5 else 13))
	if style==STONE: damage=6
	if style==OVERHEAD: damage+=3
	if s.unit: damage+=s.rank+int(s.condition*.035)
	if s.unit==Army.KNIGHT: damage+=3
	if victim.unit==Army.GUARD: damage-=2
	if q.gear&2: damage-=4
	victim.reaction=PIERCE if ranged else HURT
	if victim.unit and roll<8:
		victim.reaction=DODGE
		damage=0
	elif shield and roll<(38 if victim.unit==Army.SQUIRE else 23):
		victim.reaction=BLOCK
		damage=0
	elif not ranged and armed and roll<32:
		victim.reaction=PARRY
		damage=0
	if not ranged and victim.reaction!=DODGE and (p.gear&8 or (victim.reaction==PARRY and q.gear&8)):
		t.eco.sounds.sword_contact(_pos(q))
	victim.hit=t.tick
	if victim.joined>=0:
		var dir:=_pos(q)-_pos(p)
		if victim.reaction==DODGE: dir=dir.cross(Vector3.UP)
		_step(t,q,dir,.48 if victim.reaction==DODGE else .16)
	if s.unit:
		s.xp+=2 if damage>0 else 1
		s.condition=maxi(0,s.condition-2)
	if victim.unit: victim.condition=maxi(0,victim.condition-1)
	if damage<=0: return
	var safe:bool=(not victim.unit and q.age>=q.lifespan) or q.age<18 or q.due>0 or (q.partner>=0 and t.people[q.partner].due>0) or (not victim.unit and q.cargo!=t.EMPTY)
	var was_fit:=victim.health>=55
	victim.health=maxi(1 if safe else 0,victim.health-damage)
	if victim.health==0 or (victim.unit and was_fit and victim.health<55): t.guard.changed(q.village)
	victim.morale=maxi(0,victim.morale-6)
	# Protected parents can survive a lethal strike at one point of health.
	# Wounded defenders lay down arms instead of blocking a siege forever.
	if victim.unit and q.task==Town.MEET and victim.health>0 and victim.health<=Town.Family.Rules.SURRENDER_HEALTH:
		victim.alert=Army.SURRENDER
		victim.target=-1
		victim.strike=-100
	if victim.health==0:
		t.eco.reaction(_pos(q),2,q.id,Vector2i(roundi(_pos(p).x),roundi(_pos(p).z)))
		if patrol: return
		victim.alert=Army.DOWN
		t.guard.fallen_now.append(q.id)
		victim.target=-1
		if victim.joined<0:
			victim.joined=t.tick
			victim.position=q.current
			victim.previous=q.current
		if s.unit: s.xp+=6

static func trajectory(start:Vector3,finish:Vector3,u:float) -> Vector3:
	return start.lerp(finish,u)+Vector3.UP*(4.*u*(1.-u)*clampf(start.distance_to(finish)*.13,.34,1.6))

# Sample the path through the same terrain and collision grid used by roads,
# including a closed gate. The aim point is fixed at release.
static func release(t:Town,p:Town.Person,q:Town.Person,shots:Array):
	var s:=p.service
	var a:Vector3=_pos(p)+Vector3.UP*.95+s.face*.52
	var b:Vector3=_pos(q)+Vector3.UP*.89
	var length:=a.distance_to(b)
	var duration:=clampi(ceili(length*.47),3,6)
	var samples:=maxi(2,ceili(length*3.))
	var stop:=1.
	for k in range(1,samples):
		var u:=float(k)/samples
		var at:=trajectory(a,b,u)
		var c:=Vector2i(roundi(at.x),roundi(at.z))
		if not t.nav.area.has_point(c):
			stop=u
			break
		var level:float=t.nav.heights[t.nav.index(c)]
		if t.nav.obstacles.has(c): level+=2.7
		if t.nav.barred.has(c): level+=3.
		if at.y<=level:
			stop=u
			break
	shots.append([p.id,q.id,a,b,t.tick,duration,stop,s.style])
	if s.style==BOW: t.wards.volleys+=1

static func _flight(t:Town,shots:Array):
	for j in range(shots.size()-1,-1,-1):
		var shot:Array=shots[j]
		if t.tick-shot[4]<ceili(shot[5]*shot[6]): continue
		var q:=t.people[shot[1]]
		if shot[6]>=1. and (_pos(q)+Vector3.UP*.89).distance_to(shot[3])<1.2:
			_wound(t,t.people[shot[0]],q,shot[7])
		shots.remove_at(j)

static func _fight(net,t:Town,p:Town.Person,group:Array,foes:Array,civilians:Array,side:Vector3,time:int,check_morale:=true,own:Neighbours=null,enemy:Neighbours=null,row:=-1):
	var s:=p.service
	s.previous=s.position
	if s.alert==Army.DOWN: return
	# Keep adjacent fighters apart, including two attackers pursuing the same target.
	var push:=Vector3.ZERO
	var origin:=s.position
	if row>=0:
		push=own.pushes[row]
	elif own:
		push=own.forces.get(p.id,Vector3.ZERO) if own.planned else own.pressure(p,group)
	for other:Town.Person in (EMPTY if own else group):
		var r:=other.service
		if r==s or r.alert==Army.DOWN: continue
		var diff:=origin-r.position
		var d:=diff.length_squared()
		if d>=1.12: continue
		if d<.001: diff=Vector3.RIGHT if other.id>p.id else Vector3.LEFT
		push+=diff.normalized()
	if push.length_squared()>.001: _step(t,p,push,.11)
	# Older saves may have a soldier rallying at the edge of a battle.
	if s.alert==Army.RALLY and s.unit:
		s.alert=Army.ENGAGE
		s.until=0
	if s.alert==Army.RALLY:
		s.face=side
		if t.tick<s.until: _step(t,p,side,.13)
		else:
			Army.interrupt(t,p)
			land(t,p)
			s.reset()
			s.alert=Army.FLEE
		p.energy=minf(1.,p.energy+.014)
		return
	if check_morale and (time+p.id)%10==0: _nerve(net,p,group,foes)
	if not _ready(p): return
	var field:=net.campaign is Dictionary
	if (not field or s.position.y>p.current.y+2.) and t.tick-s.joined<APPROACH+p.id%4: return
	var age:int=t.tick-s.strike
	var contact:int=CONTACT[s.style]
	var q:Town.Person=t.people[s.target] if s.target>=0 else null
	if age<RECOVER[s.style] and q:
		if age<=contact:
			s.face=(_pos(q)-s.position).normalized()
		if age==contact and q.service.health>0 and not q.sheltered and q.service.alert!=Army.SURRENDER:
			if s.style>=BOW:
				release(t,p,q,net.campaign.shots)
				if field and s.unit and net.campaign.shots[-1][6]<1.:
					s.until=t.tick+25
					_approach(t,p,_pos(q),.2)
			elif _distance(p,q)<(2.55 if p.gear&1 else 2.12):
				_wound(t,p,q,s.style)
				if enemy and not enemy.planned: enemy.refresh(q)
		return
	if own and own.planned:
		if row>=0:
			var id:=own.orders[4*row]
			q=t.people[id] if id>=0 else null
		else: q=own.targets.get(p.id)
		if q and not _ready(q): q=null
	else: q=enemy.choose(t,p,foes) if enemy else _target(p,foes,EMPTY)
	q=_nearby(p,q,civilians)
	# Fight locally. A volunteer doesn't pursue a retreating army across the map.
	if not s.unit and q and (_distance(p,q)>12. or (s.position.distance_to(p.current)>7. and _distance(p,q)>6.)):
		s.target=-1
		s.alert=Army.RALLY
		s.until=t.tick+12
		return
	var orders:Array=net.orders.get(s.army,EMPTY) if field and s.unit else EMPTY
	if field and s.unit:
		var dest:Town=net.towns[net.dest]
		var closed:bool=dest.works.alarm>=0 and not dest.works.gates[dest.works.alarm].damaged
		# Once the gate falls, a tower archer descends to join the defence.
		if not closed and p.gear&4 and s.position.y>t.point(cell_at(s.position)).y+1.4:
			s.position.y-=.32
			return
		if q:
			var gap:=_distance(p,q)
			var pursuing:=s.target==q.id and q.service.unit!=0
			var limit:=29. if pursuing else 21.
			if gap>limit or (gap>4. and s.until>t.tick): q=null
			elif closed and p.task==Town.MARCH and gap>(10. if p.gear&4 else 4.): q=null
			elif not pursuing and not orders.is_empty() and p.id%3==0 and gap>13.: q=null
	if not q:
		s.target=-1
		if field and s.unit:
			var b:Town=net.towns[net.dest]
			var goal:=arena(b)+side*(1.4 if p.village==b.number else 2.)
			goal+=Vector3(-side.z,0.,side.x)*(p.id%7-3)*1.3
			if orders.size():
				var slot:Vector2i=orders[(p.id/3)%orders.size()]
				goal=b.point(slot)
				var angle:=float(p.id)*2.39996
				var offset:=Vector2i(roundi(cos(angle)*2.),roundi(sin(angle)*2.))
				if b.nav.walkable(slot+offset) and not b.nav.barred.has(slot+offset): goal=b.point(slot+offset)
			if s.position.distance_to(goal)>.9:
				s.face=(goal-s.position).normalized()
				_approach(t,p,goal,.16)
			if p.task==Town.MARCH and b.works.alarm>=0 and not b.works.gates[b.works.alarm].damaged and s.position.distance_to(arena(b))<5. and age>=RECOVER[s.style]:
				s.face=-side
				s.style=OVERHEAD
				s.strike=t.tick
		return
	s.target=q.id
	s.face=(_pos(q)-s.position).normalized()
	var distance:=_distance(p,q)
	var stone:bool=s.tool==8
	var bow:bool=not stone and p.gear&4!=0
	var reach:=10. if bow else (6. if stone else (2.08 if p.gear&1 else DISTANCE))
	if distance>reach:
		var start:=s.position
		_approach(t,p,_pos(q),.24 if s.unit==Army.KNIGHT else .19)
		if field and s.unit and start==s.position:
			s.until=t.tick+16+p.id%8
			s.target=-1
		return
	# A staggered decision period of 3 or 5 must not prevent a unit from
	# striking forever. Create space without forfeiting this contact cycle.
	if (bow or stone) and distance<3.2:
		_step(t,p,-s.face,.12)
	elif distance<.92:
		_step(t,p,-s.face,.14)
	s.style=BOW if bow else (STONE if stone else (THRUST if p.gear&1 else (t.tick+p.id+s.xp)%3))
	if s.tool in [2,3,4,5]: s.style=OVERHEAD
	if s.tool==6: s.style=THRUST
	s.strike=t.tick
	p.energy=maxf(0.,p.energy-(.042 if s.unit else .09))

# Bucket keys are based on XZ, while actual reach still tests full 3D.
# A local query is shared by fighters in one cell for this simulation step.
class Neighbours:
	const SIZE:=2.
	var bins:Dictionary[Vector2i,Array]={}
	var queries:Dictionary[Vector3i,Array]={}
	var positions:=PackedVector3Array()
	var status:=PackedByteArray()
	var role:=PackedByteArray()
	var members:={}
	var planned:=false
	var has_officers:=false
	var forces:Dictionary[int,Vector3]={}
	var morale_at:Dictionary[int,Vector4i]={}
	var targets:Dictionary[int,Variant]={}
	# Native plans share packed rows in left-then-right combat order.
	var first:=-1
	var pushes:=PackedVector3Array()
	var orders:=PackedInt32Array()
	func key(p:Town.Person) -> Vector2i:
		var at:=p.service.position
		return Vector2i(floori(at.x/SIZE),floori(at.z/SIZE))
	func _init(group:Array,count:=0):
		# Dense team-wide indices, no per-neighbour object lookups.
		if not count:
			for p:Town.Person in group:
				count=maxi(count,p.id+1)
				members[p.id]=p
		positions.resize(count)
		status.resize(count)
		role.resize(count)
		for p:Town.Person in group:
			var s:=p.service
			if (s.alert!=Army.ENGAGE and s.alert!=Army.RESIST) or s.health<=0: continue
			var id:=p.id
			positions[id]=s.position
			status[id]=2+s.rank
			if s.rank>=3: has_officers=true
			role[id]=s.unit
			var k:=Vector2i(floori(s.position.x/SIZE),floori(s.position.z/SIZE))
			if not bins.has(k): bins[k]=[]
			bins[k].append(id)
	# Each wing has private query caches. While planning, the positions,
	# ranks and buckets published by the other wing are read-only.
	func plan(t:Town,group:Array,other:Neighbours,time:int,field:bool):
		var enemy:=Neighbours.new([])
		enemy.bins=other.bins
		enemy.positions=other.positions
		enemy.status=other.status
		enemy.role=other.role
		var period:=clampi(2+group.size()/100,2,6)
		var ordinal:=-1
		for p:Town.Person in group:
			ordinal+=1
			var s:=p.service
			if s.alert==Army.DOWN: continue
			var id:=p.id
			if (time+ordinal)%10==0 and status[id]>=2:
				# During parallel planning only live, engaged fighters are
				# in the bins. The sequential path still tracks casualties.
				var allies:=near(p,2)
				var bonus:=0
				if has_officers:
					for ally:int in allies:
						if status[ally]>=5 and s.position.distance_squared_to(positions[ally])<49.:
							bonus=maxi(bonus,9 if status[ally]==5 else 15)
				morale_at[id]=Vector4i(allies.size(),enemy.near(p,2).size(),0,bonus)
			if (time+ordinal)%period!=0: continue
			forces[id]=pressure(p,near(p,1))
			if s.alert==Army.RALLY or t.tick-s.strike<RECOVER[s.style]: continue
			var foes:=enemy.near(p,1)
			if foes.is_empty():
				# A squad keeps pursuing a live target outside the immediate
				# neighbourhood. Search farther only when that contact is lost.
				if s.target>=0 and enemy.status[s.target]>=2:
					targets[id]=t.people[s.target]
					continue
				foes=enemy.candidates(p,4 if p.gear&4 else 2)
				if foes.is_empty() and field and not enemy.bins.is_empty(): foes=enemy.remote(p)
			targets[id]=enemy.choose(t,p,foes)
		planned=true

	func refresh(p:Town.Person):
		var r:=p.service
		positions[p.id]=r.position
		status[p.id]=1 if r.alert==Army.DOWN else (2+r.rank if r.alert==Army.ENGAGE or r.alert==Army.RESIST else 0)
	func pressure(p:Town.Person,ids:Array) -> Vector3:
		var at:=p.service.position
		var push:=Vector3.ZERO
		var self_id:=p.id
		for id:int in ids:
			if self_id==id or status[id]==1: continue
			var diff:=at-positions[id]
			var d:=diff.length_squared()
			if d>=1.12: continue
			if d<.001: diff=Vector3.RIGHT if id>self_id else Vector3.LEFT
			push+=diff.normalized()
		return push
	func morale(p:Town.Person,group:Array,other:Neighbours) -> Vector4i:
		var at:=p.service.position
		var friends:=0
		var losses:=0
		var inspiration:=0
		var opposition:=0
		for id:int in group:
			var state:=status[id]
			if state==1: losses+=1
			if state<2: continue
			friends+=1
			if state>=5 and at.distance_squared_to(positions[id])<49.:
				inspiration=maxi(inspiration,9 if state==5 else 15)
		for id:int in other.near(p,2):
			if other.status[id]>=2: opposition+=1
		return Vector4i(friends,opposition,losses,inspiration)
	func choose(t:Town,p:Town.Person,ids:Array) -> Town.Person:
		var at:=p.service.position
		var target:=p.service.target
		var winner:=-1
		var cost:=INF
		for id:int in ids:
			if status[id]<2: continue
			var sq:=at.distance_squared_to(positions[id])
			if sq>(cost+1.18)*(cost+1.18): continue
			var d:=sqrt(sq)
			var unit:=role[id]
			if not unit: d+=.7
			if id==target: d-=.62
			if unit==Army.SQUIRE: d-=.55
			if d<cost:
				cost=d
				winner=id
		return t.people[winner] if winner>=0 else null
	func remote(p:Town.Person) -> Array:
		var cell:=key(p)
		var cache:=Vector3i(cell.x,cell.y,0)
		if queries.has(cache): return queries[cache]
		var best:=INF
		var result:=[]
		for bin in bins:
			var dist:=cell.distance_squared_to(bin)
			if dist<best:
				result=bins[bin]
				best=dist
		queries[cache]=result
		return result
	func nearest(p:Town.Person,limit:int) -> Array:
		var result:=[]
		for id in candidates(p,limit): result.append(members[id])
		return result
	func candidates(p:Town.Person,limit:int) -> Array:
		var c:=key(p)
		var k:=Vector3i(c.x,c.y,-limit)
		if queries.has(k): return queries[k]
		for layer in range(1,limit+1):
			var nearby:=near(p,layer)
			if not nearby.is_empty():
				queries[k]=nearby
				return nearby
		queries[k]=[]
		return []
	func near(p:Town.Person,radius:int) -> Array:
		var c:=key(p)
		var k:=Vector3i(c.x,c.y,radius)
		if queries.has(k): return queries[k]
		var result:=[]
		for y in range(c.y-radius,c.y+radius+1):
			for x in range(c.x-radius,c.x+radius+1):
				var at:=Vector2i(x,y)
				if bins.has(at): result.append_array(bins[at])
		queries[k]=result
		return result

const EMPTY:=[]

# Layout shared with native/contingents.hpp. Only the existing snapshot
# planner can be batched. Small fights and coalitions use live positions.
static func _plan_native(a:Town,b:Town,left:Array,right:Array,attackers:Neighbours,defenders:Neighbours,time:int,field:bool) -> bool:
	var count:=left.size()+right.size()
	# All decision periods (2..6 and 10) divide 60.
	var data:=PackedInt32Array([left.size(),time%60,int(field),a.people.size()])
	var points:=PackedVector3Array()
	data.resize(4+5*count)
	points.resize(count)
	var i:=0
	var j:=4
	for group:Array in [left,right]:
		var tick:=a.tick if i<left.size() else b.tick
		for p:Town.Person in group:
			var s:=p.service
			points[i]=s.position
			data[j]=p.id
			data[j+1]=2+s.rank if _ready(p) else (-1 if s.alert==Army.DOWN else 0)
			data[j+2]=s.unit
			data[j+3]=s.target
			data[j+4]=0 if s.alert==Army.RALLY or tick-s.strike<RECOVER[s.style] else (4 if p.gear&4 else 2)
			i+=1
			j+=5
	var pushes:=PackedVector3Array()
	var orders:=PackedInt32Array()
	pushes.resize(count)
	orders.resize(4*count)
	var args:=[data,points,pushes,orders]
	if ClassDB.class_call_static(Motion.CLASS,&"contingents",args)!=count: return false
	attackers.first=0
	defenders.first=left.size()
	for wing:Neighbours in [attackers,defenders]:
		wing.planned=true
		wing.pushes=args[2]
		wing.orders=args[3]
	return true

static func _wing(net,t:Town,group:Array,own:Neighbours,opposing:Neighbours,exposed:Bystanders,axis:Vector3,time:int):
	var period:=clampi(2+group.size()/100,2,6)
	var ordinal:=-1
	for p:Town.Person in group:
		ordinal+=1
		var s:=p.service
		s.previous=s.position
		if s.alert==Army.DOWN: continue
		var offset:=time+(ordinal if own.planned else p.id)
		var brain:=offset%period==0
		var resolve:=offset%10==0
		var age:=t.tick-s.strike
		var striking:bool=age<RECOVER[s.style]
		if not resolve and not brain and s.alert==Army.ENGAGE:
			if striking and age>CONTACT[s.style]: continue
			if not striking and s.target>=0:
				var victim:=t.people[s.target]
				if (_ready(victim) or (not victim.service.unit and _vulnerable(victim))) and s.position.distance_squared_to(_pos(victim))>(100. if p.gear&4 else 4.41):
					_step(t,p,s.face,.19)
					if not own.planned: own.positions[p.id]=s.position
				continue
		var row:=own.first+ordinal if own.first>=0 else -1
		var friends:=own.near(p,1) if brain and not own.planned else EMPTY
		if resolve and _ready(p):
			if row>=0:
				_resolve(net,p,own.orders[4*row+1],own.orders[4*row+2],0,own.orders[4*row+3])
			else:
				var counts:Vector4i=own.morale_at.get(p.id,Vector4i.ZERO) if own.planned else own.morale(p,own.near(p,2),opposing)
				_resolve(net,p,counts.x,counts.y,counts.z,counts.w)
		if s.alert==Army.RALLY or striking:
			_fight(net,t,p,friends,EMPTY,EMPTY,axis,time,false,own,opposing,row)
		elif not brain:
			if s.target>=0:
				var other:=t.people[s.target]
				if (_ready(other) or (not other.service.unit and _vulnerable(other))) and s.position.distance_to(_pos(other))>(10. if p.gear&4 else 2.1): _step(t,p,s.face,.19)
			elif _ready(p): _step(t,p,s.face if net.campaign is Dictionary else -axis,.15)
		else:
			var foes:=EMPTY if own.planned else opposing.candidates(p,4 if p.gear&4 else 2)
			if not own.planned and foes.is_empty() and net.campaign is Dictionary and not opposing.bins.is_empty():
				foes=opposing.remote(p)
			_fight(net,t,p,friends,foes,exposed.near(s.position) if exposed else EMPTY,axis,time,false,own,opposing,row)
		if not own.planned: own.refresh(p)

# Return the batched fighter count for per-world diagnostics.
static func advance(net,time:int) -> int:
	var a:Town=net.towns[net.origin]
	var b:Town=net.towns[net.dest]
	var war=net.campaign
	var center:=arena(b)
	var axis:Vector3=b.point(b.site.store)-a.point(a.site.store)
	axis=Vector3(axis.x,0.,axis.z).normalized()
	if b.works.alarm>=0:
		var face:Vector2i=b.works.gates[b.works.alarm].face
		axis=Vector3(-face.x,0.,-face.y)
	var field:=war is Dictionary
	var left:Array[Town.Person]=[]
	var right:Array[Town.Person]=[]
	var exposed:=Bystanders.new()
	var width_a:=maxi(4,ceili(sqrt(net.party.size()*2.)))
	var width_b:=maxi(4,ceili(sqrt(war.defenders.size()*2.)))
	for id in net.party:
		var p:=a.people[id]
		if field and (p.waypoint<p.path.size() or p.task!=Town.MARCH): continue
		if p.service.joined<0: _unit(b,p,left.size(),-1.,axis,center,width_a,field)
		left.append(p)
	for id in war.defenders:
		var p:=b.people[id]
		if p.waypoint<p.path.size() or p.task!=Town.MEET or p.service.alert==Army.SURRENDER: continue
		if p.service.joined<0: _unit(b,p,right.size(),1.,axis,center,width_b,field)
		right.append(p)
	var resist:=Town.Evac.civil_defence(net,b)
	var volunteers:Array[Town.Person]=[]
	var mixed:bool=field and net.coalition and resist and not net.realms.civil_combat
	for p in b.living:
		if p.service.unit: continue
		if p.service.alert==Army.RESIST or p.service.alert==Army.RALLY:
			# Honour a change of policy mid-battle, including legacy resistance.
			if not resist:
				land(b,p)
				p.service.reset()
				p.service.alert=Army.FLEE
				p.service.until=b.tick+10
				continue
			_unit(b,p,right.size(),1.,axis,center)
			right.append(p)
			if mixed: volunteers.append(p)
		elif _vulnerable(p) and Town.Evac._exposed(b,p): exposed.add(p)
	_flight(b,war.shots)
	if not field and time<APPROACH: return 0
	if not field and time>=war.BATTLE-RETREAT:
		if time==war.BATTLE-RETREAT:
			for p in left+right: p.service.previous=p.service.position
		return 0
	if field and net.coalition:
		# Partition the attackers by banner, so rival armies can also be
		# opponents without running the defenders or projectiles twice.
		var wings:={}
		for p in left:
			var flag:=p.service.army
			if not wings.has(flag): wings[flag]=[]
			wings[flag].append(p)
		for flag:int in wings:
			var foes:=right.duplicate()
			for rival:int in wings:
				if flag!=rival and net.realms.enemies.has(net.realms.pair(flag,rival)): foes.append_array(wings[rival])
			var own:=Neighbours.new(wings[flag],a.people.size())
			var enemy:=Neighbours.new(foes,a.people.size())
			_wing(net,a,wings[flag],own,enemy,exposed,-axis,time)
		if volunteers.is_empty():
			_wing(net,b,right,Neighbours.new(right,a.people.size()),Neighbours.new(left,a.people.size()),null,axis,time)
		else:
			# The local militia may fight only the foreign contingent. Warriors
			# keep targeting the whole attacking force.
			var troops:=right.slice(0,right.size()-volunteers.size())
			var outsiders:=[]
			var species:String=net.realms.species(b.number)
			for p in left:
				if net.realms.species(p.village)!=species: outsiders.append(p)
			for p in volunteers:
				var target:=p.service.target
				if target>=0 and net.realms.species(b.people[target].village)==species:
					p.service.target=-1
					p.service.strike=-100
			_wing(net,b,troops,Neighbours.new(troops,a.people.size()),Neighbours.new(left,a.people.size()),null,axis,time)
			_wing(net,b,volunteers,Neighbours.new(volunteers,a.people.size()),Neighbours.new(outsiders,a.people.size()),null,axis,time)
		return 0
	if left.size()+right.size()>40:
		var snapshot:=left.size()+right.size()>=160
		var native:=snapshot and has_contingents and Motion.available
		var attackers:=Neighbours.new(EMPTY if native else left,0 if native else a.people.size())
		var defenders:=Neighbours.new(EMPTY if native else right,0 if native else b.people.size())
		if native and not _plan_native(a,b,left,right,attackers,defenders,time,field):
			attackers=Neighbours.new(left,a.people.size())
			defenders=Neighbours.new(right,b.people.size())
			native=false
		if snapshot and not native:
			var job:=WorkerThreadPool.add_task(defenders.plan.bind(b,right,attackers,time,field),true,"Defensa")
			attackers.plan(a,left,defenders,time,field)
			WorkerThreadPool.wait_for_task_completion(job)
		_wing(net,a,left,attackers,defenders,exposed,-axis,time)
		_wing(net,b,right,defenders,attackers,null,axis,time)
		return left.size()+right.size() if native else 0
	for p in left: _fight(net,a,p,left,right,exposed.near(p.service.position),-axis,time)
	for p in right: _fight(net,b,p,right,left,[],axis,time)
	return 0
