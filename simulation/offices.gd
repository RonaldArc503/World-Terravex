extends RefCounted

const Rules=preload("res://simulation/civic_rules.gd")

# A coronation is not a trade convoy. Keep the regional party and its
# reservations intact, and transfer a household only if everyone can leave.
static func available(t,p) -> bool:
	if not p.alive or p.service.health<=0 or p.service.alert==t.guard.DOWN: return false
	var net=t.guard.network.get_ref()
	# Legacy campaigns are settled as one transaction. Keep the claimant
	# in line until it finishes rather than skipping to a different family.
	return net.mode!=net.WAR or (p.id not in net.party and p.id not in net.campaign.defenders)

static func household(t,p) -> Array[int]:
	var ids:Array[int]=[p.id]
	var cursor:=0
	while cursor<ids.size():
		var member=t.people[ids[cursor]]
		cursor+=1
		if not available(t,member) or member.village!=t.number: return []
		if member.partner>=0 and member.partner not in ids: ids.append(member.partner)
		if member.age<Rules.ADULT:
			for id in [member.mother,member.father]:
				if id>=0 and t.people[id].alive and t.people[id].village==t.number and id not in ids: ids.append(id)
		for id in member.children:
			var kid=t.people[id]
			if kid.alive and kid.age<Rules.ADULT and kid.village==t.number and id not in ids: ids.append(id)
	return ids

static func recall(net,t,p):
	var id:int=p.id
	if id==t.promised or id in net.party: net.interrupt_journey()
	if id in t.port.crew and t.port.job!=t.port.TRANSPORT: t.port._release(t)
	if p.cargo==t.SEED: t.seeds+=p.load_count
	elif p.cargo not in [t.EMPTY,t.PAIL]: net._add(t,p.cargo,p.load_count)
	p.cargo=t.EMPTY
	p.load_count=0
	if p.service.unit:
		# Reuse normal demobilization, including archived wars whose troops
		# are walking home, shots, banners and gear ownership.
		t.guard._release_excess(t,net,[id])
		t.guard._promote(t,net)
	else: t.guard.interrupt(t,p)
	p.booked=false
	p.service.reset()

static func move(net,a,b,ids:Array[int]):
	for id in ids:
		var p=a.people[id]
		recall(net,a,p)
		if p.state_page: p.attach_state(null,-1)
		if a.family.widows.has(id):
			b.family.widows[id]=a.family.widows[id]
			a.family.widows.erase(id)
		a.living.erase(p)
		b.living.append(p)
		p.village=b.number
		p.moved_at=a.tick
		p.home=0
		a.nav.occupied[a.nav.index(p.cell)]-=1
		p.cell=b.site.store
		p.current=b.point(p.cell)
		p.previous=p.current
		b.nav.occupied[b.nav.index(p.cell)]+=1
	b.living.sort_custom(func(x,y):return x.id<y.id)
	a.state_dirty=true
	b.state_dirty=true
	a.emigrants+=ids.size()
	b.immigrants+=ids.size()
	net.migrants+=ids.size()
	net.changed(a.number)
	net.changed(b.number)
	for i in a.huts.size():
		var hut=a.huts[i]
		if hut.owner not in ids: continue
		hut.owner=a.trades._successor(a,a.trades._heirs(a,a.people[hut.owner]),i,-1)
		if hut.owner<0: a.trades.grant(a,i)
	if a.completed>=2: a.family.house(a)
	if b.completed>=2: b.family.house(b)

static func successor(r,t,old:int) -> int:
	var net=r._network.get_ref()
	# Apply the existing dynastic law to all current villages of the crown.
	if r.court.active:
		var order:Array=r.court.successors(t,old,true,r)
		var heir:int=r.court.select_heir(t,order)
		if heir>=0: return heir
	else:
		var child:int=r._choose(t,old,true)
		if child>=0 and old in [t.people[child].father,t.people[child].mother]: return child
	var best:=-1
	var score:=-1
	for i in r.seats.size():
		if r.crown_of(i)!=t.number: continue
		var chief:int=r.chief(i)
		if chief<0: continue
		var skill:int=r.war_skill(i)
		if skill>score or (skill==score and chief<best):
			best=chief
			score=skill
	return best

static func valid(data,r,towns:Array,clock:int) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	if not data.get("chiefs") is Dictionary or not data.get("vacancies") is Dictionary: return false
	for i in data.chiefs:
		if not i is int or i<0 or i>=r.seats.size() or r.crown_of(i)!=i: return false
		var id=data.chiefs[i]
		if not id is int or id<0 or id>=towns[i].people.size() or id==r.seats[i].leader: return false
		var p=towns[i].people[id]
		if p.village!=i or not p.alive or p.age<Rules.ADULT: return false
	for i in data.vacancies:
		if not i is int or i<0 or i>=r.seats.size() or r.crown_of(i)!=i or r.seats[i].leader!=-1: return false
		var entry=data.vacancies[i]
		if not entry is Vector2i or entry.x<0 or entry.x>=towns[i].people.size() or towns[i].people[entry.x].alive: return false
		if entry.y<0 or entry.y>clock+Rules.MAX_MONTHS*Rules.MONTH: return false
	return true
