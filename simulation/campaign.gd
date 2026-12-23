extends RefCounted

const Politics=preload("res://simulation/realms.gd")
const Town=Politics.Town
const YEAR:=Politics.YEAR
const Combat=preload("res://simulation/skirmish.gd")
const BATTLE:=200
const Rules=preload("res://simulation/civic_rules.gd")
const LEVY:=Rules.LEVY_LOYALTY
const MAX_AUTONOMY:=100-Rules.LOYALTY_MIN

func loyalty(i:int) -> int:
	return 100-autonomy[i] if i<autonomy.size() else 100

func willing(r:Politics,i:int) -> bool:
	while r.lord(i)!=i:
		if loyalty(i)<LEVY: return false
		i=r.lord(i)
	return true
const NAMES:=Politics.NAMES
var active:=false
var shots:Array=[]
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
	r.pledge(i,i)
	autonomy[i]=0
	revolts+=1
	truce[i]=clock+3*YEAR
	var key:=r.pair(i,cap)
	r._change(key,clock,-55-r.ties[key].score,"ruptura")
	r.ties[key].contact=clock
	r.record(clock,"%s se independiza de %s"%[Politics.place_name(i),Politics.place_name(cap)])

func domain_pressure(net,i:int,clock:int) -> int:
	var cap:int=net.realms.crown_of(i)
	if cap==i: return 0
	var distance:float=net.towns[i].site.store.distance_to(net.towns[cap].site.store)
	var villages:int=net.census(cap).houses+1
	var cost:=maxi(0,villages-Rules.DOMAIN_ALLOWANCE)*Rules.DOMAIN_COST
	cost+=floori(distance/maxi(1,Rules.CAPITAL_DISTANCE))*Rules.DISTANCE_COST
	if net.strategy.occupations.has(i) and not net.strategy.pending_annexations.has(i):
		var elapsed:int=clock-net.strategy.occupations[i][2]
		cost+=Rules.RECENT_CONQUEST_COST if elapsed<Rules.CONQUEST_GRACE*YEAR else -Rules.INTEGRATION_RECOVERY
	return cost

func yearly(net):
	var r:Politics=net.realms
	var clock:int=net.towns[0].family.clock
	if clock%YEAR!=0 or net.mode==net.WAR: return
	# Autonomy is the inverse of loyalty. Keep one source of truth for
	# morale, the military ledger and old saves.
	var candidates:=[]
	for i in r.seats.size():
		var cap:int=r.seats[i].capital
		if cap==i:
			autonomy[i]=0
			continue
		var home:Town=net.towns[i]
		var court:Town=net.towns[cap]
		var link:Dictionary=r.ties[r.pair(i,r.lord(i))]
		var local:Dictionary=net.census(i)
		var ruler:Dictionary=net.census(cap)
		var leader:int=r.seats[i].leader
		var ambitious:bool=leader>=0 and (home.people[leader].service.rank>=3 or home.people[leader].trips>=30 or (leader+home.culture.style)%3==0)
		var pressure:=Rules.LOYALTY_DEVELOPED if local.own>=18 and home.completed>=7 else -Rules.LOYALTY_SMALL
		if local.own>=ruler.own: pressure+=Rules.LOYALTY_POPULATION
		if r._scarce(home): pressure+=Rules.LOYALTY_SCARCITY
		elif home.grain+home.pantry>local.own*2: pressure-=Rules.LOYALTY_SURPLUS
		pressure+=mini(Rules.LOYALTY_UNREST,home.guard.unrest/6)
		pressure+=Rules.LOYALTY_HOSTILE if link.score<0 else (-Rules.LOYALTY_BOND if link.score>=Politics.ALLY else 0)
		pressure+=Rules.LOYALTY_ISOLATION if clock-link.contact>=Rules.CONTACT_YEARS*YEAR else -Rules.LOYALTY_CONTACT
		if home.culture.group!=court.culture.group: pressure+=Rules.LOYALTY_CULTURE
		if home.culture.faith!=court.culture.faith: pressure+=Rules.LOYALTY_CULTURE
		if ambitious: pressure+=Rules.LOYALTY_AMBITION
		if net.strategy.at_war(cap): pressure+=Rules.LOYALTY_WAR
		if ruler.own_army<local.own_army or r.seats[cap].leader<0: pressure+=Rules.LOYALTY_WEAKNESS
		else: pressure-=Rules.LOYALTY_SECURITY
		var front:Dictionary=net.strategy.siege(i)
		if not front.is_empty():
			var protected:=false
			for id in front.defenders:
				var p:=home.people[id]
				if p.village!=i and p.service.health>0:
					protected=true
					break
			pressure+=-Rules.LOYALTY_RELIEF if protected else Rules.LOYALTY_ABANDONED
		pressure+=domain_pressure(net,i,clock)+r.court.discontent(net,i)
		autonomy[i]=clampi(autonomy[i]+clampi(pressure,-Rules.LOYALTY_RECOVERY,Rules.LOYALTY_LOSS),0,MAX_AUTONOMY)
		if loyalty(i)<Rules.REBEL_BELOW and r.chief(i)>=0 and clock>=truce[i]: candidates.append(i)
	net.refresh_loyalty()
	net.strategy.uprisings(net,candidates)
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
	if not r.ties.has(key): return false
	if r.enemies.has(r.pair(r.seats[a].capital,r.seats[b].capital)): return true
	if r.ties[key].score>Politics.RIVAL: return false
	var rulers:=r.pair(r.seats[a].capital,r.seats[b].capital)
	return rulers.x!=rulers.y and r.ties[rulers].score<Politics.ALLY

func recruits(t:Town,limit:int) -> Array[int]:
	var ids:Array[int]=[]
	var patrol:=false
	for p in t.living:
		if not p.service.unit or p.service.alert or p.due>0 or p.service.health<55: continue
		# Keep one guard on the way to the disputed ground, even when
		# a general muster recalls the rest of the local garrison.
		if not patrol and p.task==Town.ROAM and p.service.post==Town.Army.RECLAIM:
			patrol=true
			continue
		if p.booked and p.task!=Town.TRAIN: continue
		ids.append(p.id)
	ids.sort_custom(func(x,y):
		var first:=_strength(t.people[x])
		var second:=_strength(t.people[y])
		return first>second if first!=second else x<y)
	if ids.size()>limit: ids.resize(limit)
	return ids

func _strength(p:Town.Person) -> int:
	return 10+mini(5,p.service.rank*2)+roundi(p.energy*6.)+mini(4,p.trips/30)+mini(4,(p.skill[2]+p.skill[3]+p.skill[1])/55)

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
			a.guard.roster(a,net,true)
			var force:=recruits(a,count+1)
			if not force.is_empty(): force.pop_back()
			if force.size()<3: continue
			for id in force: Town.Army.interrupt(a,a.people[id])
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
	b.guard.roster(b,net,true)
	defenders=PackedInt32Array(recruits(b,12))
	for id in defenders:
		Town.Army.interrupt(b,b.people[id])
		b.people[id].booked=true
	var approach:PackedVector2Array=net.route_path(net.road(a.number,b.number)).duplicate()
	if b.number>a.number: approach.reverse()
	b.works.close_road(approach,a.tick,b.damage)
	wars+=1
	net.realms.record(a.family.clock,"%s ataca a %s · %d tropas"%[Politics.place_name(a.number),Politics.place_name(b.number),net.party.size()])
	net.note(net.realms.history[-1])
	if b.works.alarm>=0:
		b.works.shut(b.nav)
		net.realms.record(a.family.clock,Politics.place_name(b.number)+" cierra sus puertas")
	net._dispatch()

func _conquer(r:Politics,a:int,b:int,clock:int) -> bool:
	# Old campaigns finish under the same rules of succession.
	if not r.pledge(b,a): return false
	autonomy[b]=100-Rules.CONQUEST_LOYALTY
	conquests+=1
	return true

func clash(net):
	var a:Town=net.towns[net.origin]
	var b:Town=net.towns[net.dest]
	if net.leg==net.BACK:
		b.works.alarm=-1
		b.works.closed_at=-1
		net._finish()
		return
	if battle_at<0:
		battle_at=a.tick
		net.note(("Asedio de " if b.works.alarm>=0 else "Batalla en ")+Politics.place_name(b.number))
		return
	if a.tick-battle_at<BATTLE:
		Combat.advance(net,a.tick-battle_at)
		# Legacy campaigns settle the original roster in _stand_down.
		a.guard.fallen_now.clear()
		b.guard.fallen_now.clear()
		return
	shots.clear()
	var attack:=0
	var defense:=b.completed*2
	var guards:Array[int]=[]
	for id in net.party:
		var p:=a.people[id]
		attack+=_effective(a,p)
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
			if p.service.health>0: guards.append(id)
			defense+=_effective(b,p)
			p.energy=maxf(0.,p.energy-.48)
		if p.travel>0.:
			b.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
			p.travel=0.
			p.current=b.point(p.cell)
		b._release(p)
	for p in b.living:
		if p.service.alert==Town.Army.RESIST: defense+=3
	defense+=mini(guards.size(),b.wards.towers.size())*4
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
	var losses:=_stand_down(a,net)+_stand_down(b,net)
	b.guard.unrest=mini(100,b.guard.unrest+30+5*losses)
	a.guard.unrest=mini(100,a.guard.unrest+10+3*losses)
	var annexed:=won and _conquer(r,a.number,b.number,clock)
	var key:=r.pair(a.number,b.number)
	r._change(key,clock,(-40 if won else -12)-r.ties[key].score,"batalla")
	r.ties[key].contact=clock
	truce[a.number]=clock+10*YEAR
	truce[b.number]=clock+10*YEAR
	last_result=("%s conquista %s"%[Politics.place_name(a.number),Politics.place_name(b.number)] if won else "%s resiste a %s"%[Politics.place_name(b.number),Politics.place_name(a.number)])
	if won and not annexed: last_result=Politics.place_name(a.number)+" vence sin anexión · límite de población"
	last_result+=" · %d/%d · %d "%[attack,defense,losses]+("baja" if losses==1 else "bajas")
	if b.works.alarm>=0: last_result+=" · puerta +%d"%bonus
	r.record(clock,last_result)
	net.note(last_result)
	defenders.clear()
	battle_at=-1
	if net.party.is_empty():
		b.works.alarm=-1
		b.works.closed_at=-1
		net._finish()
	else: net._dispatch()

func _effective(t:Town,p:Town.Person) -> int:
	var s:=p.service
	if s.alert in [Town.Army.RALLY,Town.Army.DOWN]: return 0
	return roundi(_combat(t,p)*(.38+.0062*s.health)*(.6+.005*s.morale))

# Only a simulated hit can take a life. Settle the ledger once the column
# has eaten its rations and the corresponding navigation slots are free.
func _stand_down(t:Town,net) -> int:
	var losses:=0
	for p:Town.Person in t.living.duplicate():
		var s:=p.service
		if s.alert==Town.Army.CALM: continue
		if s.alert!=Town.Army.DOWN:
			if s.unit:
				t.guard.specialize(p)
				s.reset()
			else:
				s.until=t.tick+10+p.id%38
				s.target=-1
				s.joined=-1
				s.strike=-100
				if s.alert in [Town.Army.RESIST,Town.Army.RALLY]: s.alert=Town.Army.FLEE
			continue
		if s.unit:
			t.tech.release(t,p.id,true)
			t.tech.fallen.append(p.id)
		else: t.guard.casualties+=1
		net.party.erase(p.id)
		p.booked=false
		Town.Army.interrupt(t,p)
		if t.guard.captain==p.id: t.guard.fallen(t,p)
		s.reset()
		t.retire(p)
		t.family.deaths+=1
		t.family.record(t,"%s cayó en combate · %d años"%[p.first_name,p.age])
		net.realms.record(t.family.clock,"%s · %s cayó en batalla"%[Politics.place_name(t.number),p.first_name])
		losses+=1
	if losses>0: t.family.house(t)
	return losses

func valid(net) -> bool:
	var count:int=net.realms.seats.size()
	if autonomy.size()!=count or truce.size()!=count: return false
	if conquests<0 or wars<0 or revolts<0 or last_result.length()>100: return false
	for i in count:
		if autonomy[i]<0 or autonomy[i]>MAX_AUTONOMY or truce[i]<0 or truce[i]>net.towns[0].family.clock+10*YEAR: return false
	if net.mode!=net.WAR: return defenders.is_empty() and battle_at==-1
	if net.origin>=count or net.dest>=count or net.party.size()<(1 if net.leg==net.BACK else 3): return false
	if net.leg!=net.BACK and not hostile(net.realms,net.origin,net.dest): return false
	for id in net.party:
		if net.towns[0].people[id].age<18: return false
	if net.leg!=net.OUT: return battle_at==-1 and defenders.is_empty()
	if wars<1 or defenders.size()>12: return false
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
