extends RefCounted

const Politics=preload("res://simulation/realms.gd")
const Town=Politics.Town
const YEAR:=Politics.YEAR
const BATTLE:=120
const NAMES:=Politics.NAMES
var autonomy:=PackedInt32Array()
var truce:=PackedInt32Array()
var defenders:=PackedInt32Array()
var battle_at:=-1
var wars:=0
var conquests:=0
var revolts:=0
var last_result:=""

func sync(r:Politics):
	while autonomy.size()<r.seats.size():
		autonomy.append(0)
		truce.append(0)

func _breakaway(r:Politics,i:int,clock:int):
	var cap:int=r.seats[i].capital
	r.seats[i].capital=i
	autonomy[i]=0
	revolts+=1
	truce[i]=clock+3*YEAR
	var key:=r.pair(i,cap)
	r._change(key,clock,-55-r.ties[key].score,"ruptura")
	r.ties[key].contact=clock
	r.record(clock,"%s se independiza de %s"%[Politics.place_name(i),Politics.place_name(cap)])

func yearly(net):
	var r:Politics=net.realms
	var clock:int=net.towns[0].family.clock
	if clock%YEAR!=0 or net.mode==net.WAR: return
	for i in r.seats.size():
		var cap:int=r.seats[i].capital
		if cap==i:
			autonomy[i]=0
			continue
		var home:Town=net.towns[i]
		var court:Town=net.towns[cap]
		var link:Dictionary=r.ties[r.pair(i,cap)]
		# Self-sufficient councils grow more independent. Famine, occupation
		# and long gaps in trade accelerate the break with the court.
		var pressure:=3 if home.living.size()>=18 and home.completed>=7 else -3
		if home.living.size()>=court.living.size(): pressure+=2
		if r._scarce(home): pressure+=5
		if link.score<0: pressure+=7
		if clock-link.contact>=5*YEAR: pressure+=3
		if link.score>=Politics.ALLY and clock-link.contact<2*YEAR: pressure-=2
		autonomy[i]=clampi(autonomy[i]+pressure,0,100)
		if autonomy[i]==100 and r.seats[i].leader>=0 and clock>=truce[i]:
			_breakaway(r,i,clock)
			net.note(r.history[-1])
	# Competing claims need a connected border and pressure for more space.
	for key:Vector2i in r.ties:
		var a:Town=net.towns[key.x]
		var b:Town=net.towns[key.y]
		if r.seats[key.x].capital==r.seats[key.y].capital: continue
		if clock<maxi(truce[key.x],truce[key.y]) or r.ties[key].score>=Politics.PACT: continue
		if mini(a.living.size(),b.living.size())<12 or maxi(a.living.size(),b.living.size())<22: continue
		if a.site.store.distance_to(b.site.store)>78. or net.road(key.x,key.y)<0: continue
		if clock-r.ties[key].contact>=3*YEAR: r._change(key,clock,-4,"frontera")

func hostile(r:Politics,a:int,b:int) -> bool:
	var key:=r.pair(a,b)
	return r.ties.has(key) and r.seats[a].capital!=r.seats[b].capital and r.ties[key].score<=Politics.RIVAL

func recruits(t:Town,limit:int) -> Array[int]:
	var ids:Array[int]=[]
	for p in t.living:
		if p.age<18 or p.age>=58 or p.booked or p.due>0 or p.energy<.35 or p.appetite>.62 or p.thirst>.70: continue
		if p.partner>=0 and t.people[p.partner].due>0: continue
		ids.append(p.id)
	ids.sort_custom(func(x,y):
		var first:=_strength(t.people[x])
		var second:=_strength(t.people[y])
		return first>second if first!=second else x<y)
	if ids.size()>limit: ids.resize(limit)
	return ids

func _strength(p:Town.Person) -> int:
	return 10+roundi(p.energy*6.)+mini(4,p.trips/30)+mini(4,(p.skill[2]+p.skill[3]+p.skill[1])/55)

func _combat(t:Town,p:Town.Person) -> int:
	var weapon:=7 if p.gear&8 else (3 if p.gear&4 else (4 if p.gear&1 else 0))
	return _strength(p)+weapon+(2 if p.gear&2 else 0)+(2 if t.tech.known(t.tech.DRILL) else 0)

func muster(net) -> bool:
	var r:Politics=net.realms
	for i in r.seats.size():
		var a:Town=net.towns[i]
		if r.seats[i].capital!=i or a.family.clock<truce[i] or a.living.size()<14 or a.lodge<0: continue
		if r.seats[i].leader<0 or a.grain-a.held_grain<a.living.size()/2+3: continue
		for j in r.seats.size():
			if i==j or not hostile(r,i,j) or a.family.clock<truce[j]: continue
			var b:Town=net.towns[j]
			if b.lodge<0 or b.living.size()<6 or net.road(i,j)<0: continue
			var count:=mini(6,mini(a.living.size()/4,a.grain-a.held_grain-a.living.size()/2))
			var force:=recruits(a,count)
			if force.size()<3: continue
			net._plan(net.WAR,i,j,force)
			net.note("%s moviliza a %d vecinos"%[Politics.place_name(i),force.size()])
			return true
	return false

func launch(net):
	var a:Town=net.towns[net.origin]
	var b:Town=net.towns[net.dest]
	if a.grain-a.held_grain<net.party.size()+a.living.size()/3:
		net.note("Campaña suspendida por falta de grano")
		net._finish()
		return
	for id in net.party:
		var p:=a.people[id]
		a.grain-=1
		p.cargo=Town.GRAIN
		p.load_count=1
	defenders=PackedInt32Array(recruits(b,mini(5,maxi(1,b.living.size()/4))))
	for id in defenders: b.people[id].booked=true
	a.tech.issue(a,net.party)
	b.tech.issue(b,defenders)
	var approach:PackedVector2Array=net.roads[net.road(a.number,b.number)].duplicate()
	if b.number>a.number: approach.reverse()
	b.works.close_road(approach,a.tick)
	wars+=1
	net.realms.record(a.family.clock,"%s ataca a %s · %d tropas"%[Politics.place_name(a.number),Politics.place_name(b.number),net.party.size()])
	net.note(net.realms.history[-1])
	if b.works.alarm>=0:
		b.works.shut(b.nav)
		net.realms.record(a.family.clock,Politics.place_name(b.number)+" cierra sus puertas")
	net._dispatch()

func _conquer(r:Politics,a:int,b:int,clock:int):
	# The captured town changes allegiance. The other subjects of a fallen
	# capital regain self-government instead of being annexed remotely.
	for j in r.seats.size():
		if j!=b and r.seats[j].capital==b: _breakaway(r,j,clock)
	r.seats[b].capital=a
	autonomy[b]=20
	conquests+=1

func clash(net):
	var a:Town=net.towns[net.origin]
	var b:Town=net.towns[net.dest]
	if net.leg==net.BACK:
		b.works.alarm=-1
		b.works.closed_at=-1
		for id in net.party: a.tech.release(a,id)
		net._finish()
		return
	if battle_at<0:
		battle_at=a.tick
		net.note(("Asedio de " if b.works.alarm>=0 else "Batalla en ")+Politics.place_name(b.number))
		return
	if a.tick-battle_at<BATTLE: return
	var attack:=0
	var defense:=b.completed*2
	var guards:Array[int]=[]
	for id in net.party:
		var p:=a.people[id]
		attack+=_combat(a,p)
		p.cargo=Town.EMPTY
		p.load_count=0
		p.meals+=1
		a.meals+=1
		a.grain_meals+=1
		p.appetite=maxf(0.,p.appetite-.74)
	for id in defenders:
		var p:=b.people[id]
		p.booked=false
		if p.task!=Town.MEET: continue
		if not p.walking():
			guards.append(id)
			defense+=_combat(b,p)
			p.energy=maxf(0.,p.energy-.48)
		if p.travel>0.:
			b.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
			p.travel=0.
			p.current=b.point(p.cell)
		b._release(p)
	# Archers can fire from a distance. A staffed tower improves warning and coverage.
	var volley_a:=0
	var volley_b:=0
	for id in net.party:
		if a.people[id].gear&4: volley_a+=1
	for id in guards:
		if b.people[id].gear&4: volley_b+=1
	var posts:=mini(guards.size(),b.wards.towers.size())
	a.wards.volleys+=volley_a
	b.wards.volleys+=volley_b
	attack+=volley_a*3
	defense+=volley_b*3+posts*4+mini(posts,volley_b)*2
	var bonus:=b.works.strength(guards.size())
	defense+=bonus
	var won:=attack>defense
	b.works.impact(won,attack,defense)
	b.nav.barred.clear()
	for id in net.party:
		var p:=a.people[id]
		p.energy=maxf(0.,p.energy-(.38 if won else .68))
	var r:Politics=net.realms
	var clock:=a.family.clock
	var guards_armed:=false
	for id in guards:
		if b.people[id].gear&13: guards_armed=true
	var armed:=false
	for id in net.party:
		if a.people[id].gear&13: armed=true
	var losses:=0
	if not guards.is_empty():
		losses+=_casualties(a,net.party.duplicate(),won,guards_armed,net)
		losses+=_casualties(b,guards,not won,armed,net)
	for id in defenders: b.tech.release(b,id)
	if won: _conquer(r,a.number,b.number,clock)
	var key:=r.pair(a.number,b.number)
	r._change(key,clock,(-40 if won else -12)-r.ties[key].score,"batalla")
	r.ties[key].contact=clock
	truce[a.number]=clock+10*YEAR
	truce[b.number]=clock+10*YEAR
	last_result=("%s conquista %s"%[Politics.place_name(a.number),Politics.place_name(b.number)] if won else "%s resiste a %s"%[Politics.place_name(b.number),Politics.place_name(a.number)])
	last_result+=" · %d/%d · %d "%[attack,defense,losses]+("baja" if losses==1 else "bajas")
	if b.works.alarm>=0: last_result+=" · puerta +%d"%bonus
	r.record(clock,last_result)
	net.note(last_result)
	defenders.clear()
	battle_at=-1
	net._dispatch()

# A stable roll per encounter and person keeps a reload from changing deaths.
# Only combatants who reached the plaza are exposed. Rations are already eaten.
func _casualties(t:Town,group:Array[int],victory:bool,enemy_armed:bool,net) -> int:
	var losses:=0
	for id in group:
		var p:=t.people[id]
		if p.partner>=0 and t.people[p.partner].due>0: continue
		var risk:=(12 if victory else 36)+(8 if enemy_armed else 0)
		if p.gear&2: risk=roundi(risk*.5)
		if p.gear&4: risk-=3
		if t.tech.known(t.tech.DRILL): risk-=4
		if hash(Vector3i(t.eco.map.world_seed,battle_at,id))%100>=risk: continue
		t.tech.release(t,id,true)
		t.tech.fallen.append(id)
		net.party.erase(id)
		p.booked=false
		t.retire(p)
		t.family.deaths+=1
		t.family.record(t,"%s cayó en combate · %d años"%[p.first_name,p.age])
		net.realms.record(t.family.clock,"%s · %s cayó en batalla"%[Politics.place_name(t.number),p.first_name])
		losses+=1
		if losses==2: break
	if losses>0: t.family.house(t)
	return losses

func valid(net) -> bool:
	var count:int=net.realms.seats.size()
	if autonomy.size()!=count or truce.size()!=count: return false
	if conquests<0 or wars<conquests or revolts<0 or last_result.length()>100: return false
	for i in count:
		if autonomy[i]<0 or autonomy[i]>100 or truce[i]<0 or truce[i]>net.towns[0].family.clock+10*YEAR: return false
	if net.mode!=net.WAR: return defenders.is_empty() and battle_at==-1
	if net.origin>=count or net.dest>=count or net.party.size()<(1 if net.leg==net.BACK else 3): return false
	if net.leg!=net.BACK and not hostile(net.realms,net.origin,net.dest): return false
	for id in net.party:
		if net.towns[0].people[id].age<18: return false
	if net.leg!=net.OUT: return battle_at==-1 and defenders.is_empty()
	if wars<1 or defenders.size()>5: return false
	if battle_at!=-1:
		if battle_at<net.started or battle_at>net.towns[0].tick or net.towns[0].tick-battle_at>=BATTLE: return false
		for id in net.party:
			if net.towns[0].people[id].walking(): return false
	for i in defenders.size():
		var id:=defenders[i]
		if id<0 or id>=net.towns[0].people.size() or defenders.find(id)!=i: return false
		var p:Town.Person=net.towns[0].people[id]
		if not p.alive or p.age<18 or p.village!=net.dest or p.task>Town.MEET: return false
	return true
