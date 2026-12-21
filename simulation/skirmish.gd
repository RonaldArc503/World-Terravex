extends RefCounted

const Army=preload("res://simulation/garrison.gd")
enum {CUT, OVERHEAD, THRUST, BOW, STONE}
enum {HURT, PARRY, BLOCK, DODGE, PIERCE}
const CONTACT:=[5,6,4,8,5]
const RECOVER:=[11,13,10,16,16]
const APPROACH:=20
const DISTANCE:=1.62
const RETREAT:=16

static func arena(t) -> Vector3:
	if t.works.alarm>=0:
		var gate=t.works.gates[t.works.alarm]
		return t.point(gate.cell+gate.face*3)
	return t.point(t.wards.yard)+Vector3.BACK*1.6 if t.wards.yard!=t.Site.NONE else t.point(t.site.store)

static func _pos(p) -> Vector3:
	return p.service.position if p.service.joined>=0 else p.current

static func _unit(t,p,index:int,side:float,axis:Vector3,center:Vector3,width:=4,field:=false):
	var s=p.service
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

static func _ready(p) -> bool:
	return p.service.alert in [Army.ENGAGE,Army.RESIST] and p.service.health>0

static func _distance(p,q) -> float:
	return _pos(p).distance_to(_pos(q))

static func _target(p,foes:Array,exposed:Array):
	var best=null
	var cost:=INF
	for q in foes:
		if not _ready(q): continue
		var d:=_distance(p,q)
		if d>13. and not q.service.unit: continue
		var score:=d+(.7 if not q.service.unit else 0.)
		if q.id==p.service.target: score-=.62
		if q.service.unit==Army.SQUIRE: score-=.55
		if score<cost:
			cost=score
			best=q
	if best: return best
	cost=10.
	for q in exposed:
		if q.age<18 or q.sheltered or q.service.health<=0 or q.service.alert not in [Army.FLEE,Army.EXILE]: continue
		var d:=_distance(p,q)
		if d<cost:
			best=q
			cost=d
	return best

static func _nerve(net,p,group:Array,foes:Array):
	var s=p.service
	var friends:=0
	var losses:=0
	var inspiration:=0
	var opposition:=0
	for q in group:
		if _ready(q): friends+=1
		if q.service.alert==Army.DOWN: losses+=1
		if _ready(q) and _distance(p,q)<7.:
			if q.service.rank==3: inspiration=maxi(inspiration,9)
			if q.service.rank==4: inspiration=15
	for q in foes:
		if _ready(q): opposition+=1
	var loyalty:int=100-net.campaign.autonomy[p.village]
	var courage:=30+int(s.health*.34+p.energy*15.+loyalty*.08)+mini(12,s.xp/4)
	courage+=clampi((friends-opposition)*5,-32,16)+inspiration-losses*6
	courage+=(6 if p.gear&2 else 0)+(4 if p.gear&13 else -7)-int((100-s.condition)*.1)
	var c:=Vector2i(roundi(s.position.x),roundi(s.position.z))
	s.sector=Army.zone(net.network if net.campaign is Dictionary else net,p.village,c)
	courage+=[0,5,3,-4,-2][s.sector]
	if not s.unit: courage-=16
	s.morale=clampi(roundi(lerpf(s.morale,courage,.55)),0,100)
	if s.morale<34 or s.health<23 or p.energy<.035:
		s.alert=Army.RALLY
		s.target=-1
		s.strike=-100
		s.until=net.towns[0].tick+26

static func cell_at(v:Vector3) -> Vector2i:
	return Vector2i(roundi(v.x),roundi(v.z))

# Commit the fighter's last footprint before the ordinary walker takes over.
# Never release a travel reservation twice or assign a tower as a road tile.
static func land(t,p):
	var s=p.service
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

static func _step(t,p,dir:Vector3,amount:float):
	var s=p.service
	if dir.length_squared()<.001: return
	var from:=cell_at(s.position)
	var planar:=Vector3(dir.x,0.,dir.z).normalized()
	for angle in [0.,.7,-.7]:
		var dest:Vector3=s.position+planar.rotated(Vector3.UP,angle)*amount
		var cell:=Vector2i(roundi(dest.x),roundi(dest.z))
		if not t.nav.edge_clear(from,cell) or t.nav.barred.has(cell): continue
		if from.x!=cell.x and from.y!=cell.y and (t.nav.barred.has(Vector2i(from.x,cell.y)) or t.nav.barred.has(Vector2i(cell.x,from.y))): continue
		var y:float=t.nav.heights[t.nav.index(cell)]
		if absf(y-s.position.y)>1.5: continue
		dest.y=lerpf(s.position.y,y,.38)
		s.position=dest
		return

# Walk around a corner rather than repeatedly pressing against its face.
# Use the cached terrain grid only when the direct step is obstructed.
static func _approach(t,p,goal:Vector3,speed:float):
	var s=p.service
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

static func _wound(t,p,q,style:int):
	var s=p.service
	var victim=q.service
	if victim.health==0 or q.sheltered: return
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
	var safe:bool=q.age>=q.lifespan or q.age<18 or q.due>0 or (q.partner>=0 and t.people[q.partner].due>0) or (not victim.unit and q.cargo!=t.EMPTY)
	victim.health=maxi(1 if safe else 0,victim.health-damage)
	victim.morale=maxi(0,victim.morale-6)
	if victim.health==0:
		victim.alert=Army.DOWN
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
static func release(t,p,q,shots:Array):
	var s=p.service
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

static func _flight(t,shots:Array):
	for j in range(shots.size()-1,-1,-1):
		var shot:Array=shots[j]
		if t.tick-shot[4]<ceili(shot[5]*shot[6]): continue
		var q=t.people[shot[1]]
		if shot[6]>=1. and (_pos(q)+Vector3.UP*.89).distance_to(shot[3])<1.2:
			_wound(t,t.people[shot[0]],q,shot[7])
		shots.remove_at(j)

static func _fight(net,t,p,group:Array,foes:Array,civilians:Array,side:Vector3,time:int,check_morale:=true):
	var s=p.service
	s.previous=s.position
	if s.alert==Army.DOWN: return
	# Keep adjacent fighters apart, including two attackers pursuing the same target.
	var push:=Vector3.ZERO
	for other in group:
		if other==p or other.service.alert==Army.DOWN: continue
		var diff:Vector3=s.position-other.service.position
		if diff.length_squared()>=1.12: continue
		if diff.length_squared()<.001: diff=Vector3.RIGHT if other.id>p.id else Vector3.LEFT
		push+=diff.normalized()
	if push.length_squared()>.001: _step(t,p,push,.11)
	if s.alert==Army.RALLY:
		s.face=side
		if t.tick<s.until: _step(t,p,side,.13)
		elif s.unit and s.health<32 and net.campaign is Dictionary:
			var safe:=arena(net.towns[net.dest])+side*9.
			if safe.distance_squared_to(s.position)>2.: _approach(t,p,safe,.13)
		p.energy=minf(1.,p.energy+.014)
		if not s.unit:
			if t.tick>=s.until:
				Army.interrupt(t,p)
				land(t,p)
				s.reset()
				s.alert=Army.FLEE
				t._plan(p,t.ROAM,t.site.store,1)
		elif t.tick>=s.until and s.health>=32:
			s.alert=Army.ENGAGE
			s.morale=55
		return
	if check_morale and (time+p.id)%10==0: _nerve(net,p,group,foes)
	if not _ready(p): return
	var field:=net.campaign is Dictionary
	if (not field or s.position.y>p.current.y+2.) and t.tick-s.joined<APPROACH+p.id%4: return
	var age:int=t.tick-s.strike
	var contact:int=CONTACT[s.style]
	var q=t.people[s.target] if s.target>=0 else null
	if age<RECOVER[s.style] and q:
		if age<=contact:
			s.face=(_pos(q)-s.position).normalized()
		if age==contact and q.service.health>0 and not q.sheltered:
			if s.style>=BOW: release(t,p,q,net.campaign.shots)
			elif _distance(p,q)<(2.55 if p.gear&1 else 2.12): _wound(t,p,q,s.style)
		return
	q=_target(p,foes,civilians)
	if not q:
		s.target=-1
		if field and s.unit:
			var b=net.towns[net.dest]
			var goal:=arena(b)+side*(1.4 if p.village==b.number else 2.)
			goal+=Vector3(-side.z,0.,side.x)*(p.id%7-3)*1.3
			if s.position.distance_to(goal)>.9:
				s.face=(goal-s.position).normalized()
				_approach(t,p,goal,.16)
			if p.village!=b.number and b.works.alarm>=0 and s.position.distance_to(arena(b))<5. and age>=RECOVER[s.style]:
				s.face=-side
				s.style=OVERHEAD
				s.strike=t.tick
		return
	s.target=q.id
	s.face=(_pos(q)-s.position).normalized()
	var distance:=_distance(p,q)
	var bow:bool=p.gear&4!=0
	var stone:bool=s.tool==8
	var reach:=10. if bow else (6. if stone else (2.08 if p.gear&1 else DISTANCE))
	if distance>reach:
		_approach(t,p,_pos(q),.24 if s.unit==Army.KNIGHT else .19)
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
	const SIZE:=4.
	var bins:={}
	var queries:={}
	func key(p) -> Vector2i:
		return Vector2i(floori(p.service.position.x/SIZE),floori(p.service.position.z/SIZE))
	func _init(group:Array):
		for p in group:
			if p.service.alert not in [Army.ENGAGE,Army.RESIST] or p.service.health<=0: continue
			var k:=key(p)
			if not bins.has(k): bins[k]=[]
			bins[k].append(p)
	func nearest(p,limit:int) -> Array:
		var c:=key(p)
		var k:=Vector3i(c.x,c.y,-limit)
		if queries.has(k): return queries[k]
		# Collect concentric rings only until there is a local opposition.
		for layer in range(1,limit+1):
			var nearby:=near(p,layer)
			if not nearby.is_empty():
				queries[k]=nearby
				return nearby
		queries[k]=[]
		return []
	func near(p,radius:int) -> Array:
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

static func _wing(net,t,group:Array,own:Neighbours,opposing:Neighbours,exposed:Array,axis:Vector3,time:int):
	var period:=clampi(2+group.size()/100,2,6)
	for p in group:
		var s:Army.Service=p.service
		s.previous=s.position
		if s.alert==Army.DOWN: continue
		var brain:bool=(time+p.id)%period==0
		var resolve:bool=(time+p.id)%10==0
		var striking:bool=t.tick-s.strike<RECOVER[s.style]
		var friends:=[p]
		var foes:=[]
		if brain or resolve: friends=own.near(p,1)
		if resolve and _ready(p):
			foes=opposing.near(p,1)
			_nerve(net,p,friends,foes)
		if s.alert==Army.RALLY or striking:
			# Keep the contact frame and projectile release at 10 Hz.
			_fight(net,t,p,friends,foes,[],axis,time,false)
			continue
		if not brain:
			if s.target>=0:
				var q=t.people[s.target]
				if _ready(q) and _distance(p,q)>(10. if p.gear&4 else 2.1): _step(t,p,s.face,.19)
			elif _ready(p): _step(t,p,-axis,.15)
			continue
		foes=opposing.nearest(p,4 if p.gear&4 else 2)
		_fight(net,t,p,friends,foes,exposed,axis,time,false)

static func advance(net,time:int):
	var a=net.towns[net.origin]
	var b=net.towns[net.dest]
	var war=net.campaign
	var center:=arena(b)
	var axis:Vector3=b.point(b.site.store)-a.point(a.site.store)
	axis=Vector3(axis.x,0.,axis.z).normalized()
	if b.works.alarm>=0:
		var face:Vector2i=b.works.gates[b.works.alarm].face
		axis=Vector3(-face.x,0.,-face.y)
	var field:=war is Dictionary
	var left:=[]
	var right:=[]
	var exposed:=[]
	for id in net.party:
		var p=a.people[id]
		if field and (p.walking() or p.task!=a.MARCH): continue
		_unit(b,p,left.size(),-1.,axis,center,maxi(4,ceili(sqrt(net.party.size()*2.))),field)
		left.append(p)
	for id in war.defenders:
		var p=b.people[id]
		if p.walking() or p.task!=b.MEET: continue
		_unit(b,p,right.size(),1.,axis,center,maxi(4,ceili(sqrt(war.defenders.size()*2.))),field)
		right.append(p)
	for p in b.living:
		if p.service.alert==Army.RESIST or (not p.service.unit and p.service.alert==Army.RALLY):
			_unit(b,p,right.size(),1.,axis,center)
			right.append(p)
		elif p.service.alert in [Army.FLEE,Army.EXILE] and not p.sheltered: exposed.append(p)
	_flight(b,war.shots)
	if not field and time<APPROACH: return
	if not field and time>=war.BATTLE-RETREAT:
		if time==war.BATTLE-RETREAT:
			for p in left+right: p.service.previous=p.service.position
		return
	if left.size()+right.size()>40:
		var attackers:=Neighbours.new(left)
		var defenders:=Neighbours.new(right)
		_wing(net,a,left,attackers,defenders,exposed,-axis,time)
		_wing(net,b,right,defenders,attackers,[],axis,time)
		return
	for p in left: _fight(net,a,p,left,right,exposed,-axis,time)
	for p in right: _fight(net,b,p,right,left,[],axis,time)
