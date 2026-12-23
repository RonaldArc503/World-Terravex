extends RefCounted
const Town=preload("res://simulation/settlement.gd")

# One person keeps the same index for life and in the family register.
# Only town.living takes turns, needs food, or occupies cells.
const Rules=preload("res://simulation/civic_rules.gd")
const YEAR:=Rules.YEAR
const HUMAN_LIMIT:=Rules.HUMAN_LIMIT
const TERM:=YEAR*3/4
const ADULT:=Rules.ADULT
const SENIOR:=Rules.SENIOR
const MIN_LIFE:=84
const MAX_LIFE:=90

# Personal years in simulation steps, independent of the regional YEAR.
const CHILD_YEAR:=180
const ADULT_YEAR:=1440
const SENIOR_YEAR:=1800

static func interval(age:int) -> int:
	if age<ADULT: return CHILD_YEAR
	return ADULT_YEAR if age<SENIOR else SENIOR_YEAR

static func months(p,now:int) -> int:
	if p.birthday<0: return (now-p.born)*12/YEAR
	return clampi((interval(p.age)+now-p.birthday)*12/interval(p.age),0,11)

func _resume_age(p):
	# Keep the fraction of the old year, with no extra draw from the family RNG.
	var left:int=YEAR-posmod(clock-1-p.born,YEAR)
	p.birthday=clock-1+ceili(float(left)*interval(p.age)/YEAR)
	p.lifespan=maxi(mini(MAX_LIFE,p.age+1),MIN_LIFE+(p.lifespan-70)*(MAX_LIFE-MIN_LIFE)/14)

const DAUGHTERS:=["Vera","Sol","Nora","Inés","Alma","Eva","Luna","Iria","Aina","Lía","Clara","Aroa","Mía","Ada","Vega","Noa","Alda","Ema"]
const SONS:=["Teo","Bruno","Gael","Leo","Dani","Noel","Raúl","Hugo","Iván","Eric","Luis","Ciro","Omar","Ariel","Axel","Saúl","Roque","Nil"]
var clock:=0
var births:=0
var widows:={} # Expectant mother → father who died during the pregnancy.
var deaths:=0
var arrivals:=0
var unions:=0
var next_event:=0
var recent:PackedStringArray=[]
var rng:=RandomNumberGenerator.new()

func start(town):
	rng.seed=town.eco.map.world_seed+86491
	for p in town.living:
		p.female=p.id%2==0
		p.born=-p.age*YEAR-rng.randi_range(0,YEAR-1)
		p.lifespan=rng.randi_range(MIN_LIFE,MAX_LIFE)
		p.birthday=interval(p.age)-posmod(-p.born,YEAR)*interval(p.age)/YEAR
		p.home=p.id%2
		p.style=p.id

func record(town,message:String):
	recent.append("Año %d   ·   %s"%[1+clock/YEAR,message])
	if recent.size()>5: recent.remove_at(0)
	town._event(message)

static func stage(age:int) -> String:
	if age<3: return "Bebé"
	if age<13: return "Infancia"
	if age<ADULT: return "Adolescencia"
	if age<SENIOR: return "Adultez"
	return "Vejez"

func _kin(town,id:int) -> Dictionary:
	var relatives:={id:0}
	var pending:=[id]
	var cursor:=0
	while cursor<pending.size():
		var member:int=pending[cursor]
		cursor+=1
		var p=town.people[member]
		for parent:int in [p.mother,p.father]:
			if parent<0 or relatives.has(parent): continue
			relatives[parent]=relatives[member]+1
			pending.append(parent)
	return relatives

func related(town,a:int,b:int) -> bool:
	var left:=_kin(town,a)
	var right:=_kin(town,b)
	if left.has(b) or right.has(a): return true
	# Parents, grandparents, siblings, aunts, uncles and first cousins.
	for id in left:
		if left[id]<=2 and right.get(id,3)<=2: return true
	return false

const DISTANCE_WEIGHT:=.38

func _partner(town:Town,p:Town.Person,candidates:Array=[]) -> int:
	var best:=-1
	var score:=INF
	var founder:=p.mother<0 and p.father<0
	var all_residents:=candidates.is_empty()
	for other:Town.Person in town.living if all_residents else candidates:
		if other.partner>=0 or (all_residents and (other.female==p.female or not _available(town,other))): continue
		var gap:=absi(p.age-other.age)
		if gap>19: continue
		var cost:=gap+Vector2(p.cell).distance_to(other.cell)*DISTANCE_WEIGHT
		if cost>=score: continue
		# Two unrelated arrivals have no family tree to traverse. A single
		# founder can still be an ancestor of a locally born candidate.
		if not (founder and other.mother<0 and other.father<0) and related(town,p.id,other.id): continue
		score=cost
		best=other.id
		if score==0.: break
	return best

# The age gap is a lower bound on the score at any distance. Inside each
# age bucket sort by signed cell X, then the original resident list index.
# This also handles entire waves of newcomers with the same age.
const ORDER_BITS:=32
const ORDER_MASK:=(1<<ORDER_BITS)-1

func _candidates(men:Array) -> Array[Array]:
	var ages:Array[Array]=[]
	for age in SENIOR: ages.append([])
	for i in men.size():
		var candidate:Town.Person=men[i]
		ages[candidate.age].append((candidate.cell.x<<ORDER_BITS)|i)
	for entries in ages: entries.sort()
	return ages

# Called only when the winner will be paired immediately. Removing him
# from this temporary index avoids rescanning already matched residents.
func _nearby_partner(town:Town,p:Town.Person,men:Array,ages:Array[Array]) -> int:
	var best:=-1
	var slot:=-1
	var score:=INF
	var founder:=p.mother<0 and p.father<0
	var at:=Vector2(p.cell)
	var column:=p.cell.x
	var key:=column<<ORDER_BITS
	for gap in 20:
		if gap>score: break
		for side in (1 if gap==0 else 2):
			var age:=p.age-gap if side==0 else p.age+gap
			if age<ADULT or age>=SENIOR: continue
			var entries:=ages[age]
			if entries.is_empty(): continue
			var pivot:=entries.bsearch(key)
			for direction in 2:
				var j:=pivot if direction==0 else pivot-1
				while j>=0 and j<entries.size():
					var entry:int=entries[j]
					# Beyond this X no candidate can improve or tie the score.
					if gap+absi((entry>>ORDER_BITS)-column)*DISTANCE_WEIGHT>score: break
					var i:=entry&ORDER_MASK
					var other:Town.Person=men[i]
					var cost:=gap+at.distance_to(other.cell)*DISTANCE_WEIGHT
					if cost<score or (cost==score and i<best):
						if (founder and other.mother<0 and other.father<0) or not related(town,p.id,other.id):
							score=cost
							best=i
							slot=j
							if cost==gap: break
					j+=1 if direction==0 else -1
	if best<0: return -1
	var partner:Town.Person=men[best]
	ages[partner.age].remove_at(slot)
	return partner.id

func beds(town,shared:=true) -> int:
	var count:=0
	for h in town.huts: count+=h.beds()-(0 if shared else h.shared_beds)
	return count

# Families can share completed homes while the builders catch up. Return
# the temporary places as permanent dwellings become available.
func _share_homes(town,needed:int):
	var homes:=[]
	for h in town.huts:
		h.shared_beds=0
		if h.beds()==0: continue
		needed-=h.beds()
		homes.append(h)
	if needed<=0: return
	for i in homes.size():
		homes[i].shared_beds=needed/homes.size()+int(i<needed%homes.size())

func pending_births(town) -> int:
	var count:=0
	for p:Town.Person in town.living:
		if p.due>0: count+=1
	return count

func expected(town,pending:=-1) -> int:
	return town.living.size()+(pending_births(town) if pending<0 else pending)+town.arrivals_due

# Give first choice to couples with dependent children. The largest completed
# homes are reserved for the largest households. Keep one bed per pregnancy.
func house(town:Town):
	var waiting:=expected(town)
	if town.completed>=2: _share_homes(town,waiting)
	var free:Array[int]=[]
	var homes:Array[int]=[]
	for h in town.huts:
		var count:=h.beds()
		if count>0: homes.append(free.size())
		free.append(count)
		waiting-=count
	var groups:=[]
	var singles:Array[int]=[]
	var grouped:={}
	# Once a bed is reserved for a child or a migrating household, an
	# intervention may not take it away. Queue newer adults first instead.
	if waiting>0:
		for index in range(town.living.size()-1,-1,-1):
			var newcomer=town.living[index]
			if newcomer.age<ADULT or newcomer.due>0: continue
			newcomer.home=-1
			grouped[newcomer.id]=true
			waiting-=1
			if waiting==0: break
	for p in town.living:
		if p.age<ADULT or grouped.has(p.id): continue
		if p.partner<0 and p.children.is_empty() and not p.due: continue
		var group:=[p.id]
		grouped[p.id]=true
		if p.partner>=0 and not grouped.has(p.partner):
			group.append(p.partner)
			grouped[p.partner]=true
		var expecting:=false
		for id in group.duplicate():
			var adult=town.people[id]
			if adult.due>0: expecting=true
			for child in adult.children:
				var kid=town.people[child]
				if kid.village==town.number and kid.age<ADULT and kid.alive and not grouped.has(child):
					group.append(child)
					grouped[child]=true
		if expecting: group.insert(mini(2,group.size()),-1)
		if group.size()==1: singles.append(p.id)
		else: groups.append(group)
	for p in town.living:
		if not grouped.has(p.id): singles.append(p.id)
	# Single residents follow larger households in ID order. Sorting their
	# IDs directly avoids a comparator call per pair of new arrivals.
	groups.sort_custom(func(a,b): return a.size()>b.size() if a.size()!=b.size() else a[0]<b[0])
	singles.sort()
	for id in singles: groups.append([id])
	for group in groups:
		var at:=-1
		for k in group.size():
			if at<0 or free[at]==0:
				var score:=-INF
				var home:=town.people[group[0]].home
				var needed:int=group.size()-k
				for i in homes:
					if free[i]<=0: continue
					var fit:=mini(needed,free[i])*10.-float(free[i])
					if home==i: fit+=.5
					var owner:=town.huts[i].owner
					if owner>=0 and owner in group: fit+=6.
					if fit>score:
						score=fit
						at=i
			if at<0: return
			free[at]-=1
			if group[k]>=0: town.people[group[k]].home=at

	for p in town.living:
		if p.booked or p.service.alert or p.age>=3 or p.cell==town.huts[p.home].door: continue
		town.nav.occupied[town.nav.index(p.cell)]-=1
		p.cell=town.huts[p.home].door
		p.current=town.point(p.cell)
		p.previous=p.current
		town.nav.occupied[town.nav.index(p.cell)]+=1

func _pair(town,p,other):
	p.partner=other.id
	other.partner=p.id
	unions+=1
	record(town,p.first_name+" y "+other.first_name+" forman pareja")

# Shared by all villages, just like the append-only resident register.
# Rebuild lazily on load. Retired names become available again.
var names_used:={}

func _newcomer(town,female:bool,age:int,home:int):
	var p=town.new_resident(home)
	p.female=female
	p.age=age
	p.born=clock-age*YEAR
	p.lifespan=rng.randi_range(MIN_LIFE,MAX_LIFE)
	p.birthday=clock+interval(age)
	p.style=2*rng.randi_range(0,2)+(0 if female else 1)
	p.pace=rng.randf_range(1.51,1.89)
	p.rate=rng.randf_range(.88,1.1)
	var names:Array=DAUGHTERS if female else SONS
	var taken:=names_used
	for i in range(taken.get(-1,0),p.id):
		var resident:Town.Person=town.people[i]
		if resident.alive and not resident.first_name.contains(" "): taken[resident.first_name]=true
	var first:=rng.randi_range(0,names.size()-1)
	# Once a name pool is exhausted the last candidate acquires the
	# resident ID. Preserve the same random draw and exact naming order.
	var full:=-2 if female else -3
	if taken.has(full):
		p.first_name=names[posmod(first-1,names.size())]+" "+str(p.id)
		taken[-1]=p.id+1
		return p
	for n in names.size():
		p.first_name=names[(first+n)%names.size()]
		if not taken.has(p.first_name): break
	if taken.has(p.first_name):
		var more:=["Elsa","Rosa","Iris","Paz","Julia","Nina","Sofía","Luz","Maia","Abril","Elena","Ana","Lara","Sara","Alicia","Irene","Olga","Nela","Lola","Zoe"] if female else ["Pablo","Diego","Alan","Luca","Joel","Álex","Enzo","Adán","Gus","Jairo","Santi","Marcos","Ángel","Óscar","Andrés","Rui","Jorge","Martín","Fran","Juan"]
		for name in more:
			if not taken.has(name):
				p.first_name=name
				break
		if taken.has(p.first_name):
			taken[full]=true
			p.first_name+=" "+str(p.id)
	taken[p.first_name]=true
	taken[-1]=p.id+1
	return p

func _growth_room(town:Town,planning:=false) -> int:
	var net=town.guard.network.get_ref() if town.guard.network else null
	if net: return net.growth_room(town.number,planning)
	return maxi(0,HUMAN_LIMIT-town.living.size()-(pending_births(town) if planning else 0))

func _birth(town,mom) -> bool:
	if not _growth_room(town):
		# Keep the family (including a deceased father's identity) intact
		# when a manual arrival or a legacy save filled the last place.
		mom.due=clock+60
		return false
	var dad=town.people[widows.get(mom.id,mom.partner)]
	widows.erase(mom.id)
	var girl:=rng.randi()%2==0
	if mom.children.size()==1: girl=not town.people[mom.children[0]].female
	var child=_newcomer(town,girl,0,mom.home)
	# Keep the original random draws. Only the blend changes.
	child.pace=lerpf(child.pace,(mom.pace+dad.pace)*.5,Rules.PARENT_SHARE)
	child.rate=lerpf(child.rate,(mom.rate+dad.rate)*.5,Rules.PARENT_SHARE)
	mom.appetite=minf(1.,mom.appetite+Rules.BIRTH_COST)
	if dad.alive: dad.appetite=minf(1.,dad.appetite+Rules.BIRTH_COST)
	child.mother=mom.id
	child.father=dad.id
	child.generation=1+maxi(mom.generation,dad.generation)
	mom.children.append(child.id)
	dad.children.append(child.id)
	if town.guard.network:
		var net=town.guard.network.get_ref()
		if net: net.realms.court.birth(net.realms,town,child)
	mom.due=0
	mom.ready_at=clock+YEAR*3/2-TERM
	births+=1
	town.guard.log_event(town,"Nacimientos")
	record(town,"Nació %s · %s y %s"%[child.first_name,mom.first_name,dad.first_name])
	return true

# Death must release convoy, military and construction reservations.
# Queue it until the regional turn has released all census snapshots.
var famine:Array[int]=[]

func nutrition(town:Town):
	if _free_food(town)>town._voyage_grain: return
	for p in town.living:
		if p.appetite<Rules.HUNGER_THRESHOLD or p.task in [Town.EAT,Town.EAT_GRAIN]: continue
		var s:=p.service
		if s.health<=0: continue
		if s.unit and s.health>=55 and s.health-Rules.HUNGER_DAMAGE<55: town.guard.changed(town.number)
		if s.health<=Rules.HUNGER_DAMAGE: famine.append(p.id)
		s.health=maxi(1,s.health-Rules.HUNGER_DAMAGE)

func _free_food(town) -> int:
	return town.grain+town.pantry-town.held_meals-town.held_grain+town.port.fish-town.port.held+town.mill.bread-town.mill.held

func growth_limit(town,_size:int,_capacity:int) -> String:
	if not _growth_room(town): return "Límite del reino · %d humanos"%HUMAN_LIMIT
	if town.completed<2: return "Faltan refugios"
	if _free_food(town)<6: return "Pocas reservas de comida"
	for h in town.huts:
		if h.shared_beds: return "Viviendas compartidas"
	return ""

func _available(town,p) -> bool:
	if p.age<ADULT or p.age>=SENIOR or p.due or p.id==town.promised or p.service.alert: return false
	return not p.booked or p.task in [Town.TRAIN,Town.ENGINEER,Town.GRIND,Town.BAKE,Town.RAISE]

func _decide(town):
	if town.completed<2: return
	var men:=[]
	var women:=[]
	for p in town.living:
		if p.partner>=0 or not _available(town,p): continue
		if p.female: women.append(p)
		else: men.append(p)
	var paired:=false
	var ages:Array[Array]=[]
	if men.size()>=96 and women.size()>=16:
		ages=_candidates(men)
	var remaining:=men.size()
	for p:Town.Person in women:
		if not remaining: break
		var other:=_partner(town,p,men) if ages.is_empty() else _nearby_partner(town,p,men,ages)
		if other<0: continue
		_pair(town,p,town.people[other])
		remaining-=1
		paired=true
	var size:=expected(town)
	if paired or size>beds(town): house(town)
	var room:=_growth_room(town,true)
	if not room: return
	# Only permanent beds count towards density. Stagger conceptions across
	# the year, preserving pregnancies already under way in a loaded world.
	var permanent:=beds(town,false)
	var crowded:=size>=24 and size>permanent*2
	var period:=YEAR*(3 if crowded else 2) if size>=24 else YEAR*3/2
	var expecting:=0
	for p in town.living:
		if not p.female or p.partner<0 or p.age>=Rules.MATERNAL_LIMIT or not _available(town,p): continue
		if not p.children.is_empty():
			p.ready_at=town.people[p.children[-1]].born+period-TERM
		if p.ready_at>clock: continue
		var cohorts:=6 if crowded else (3 if size>=24 else 1)
		if (clock/60)%cohorts!=hash(str(p.id))%cohorts: continue
		var mate=town.people[p.partner]
		if not mate.alive or mate.village!=town.number or not _available(town,mate): continue
		if maxf(p.appetite,mate.appetite)>1.-Rules.MIN_SATIETY: continue
		if p.children.size()>=Rules.child_limit(p.age) or mate.children.size()>=Rules.child_limit(mate.age): continue
		if size+expecting>=permanent and (not p.children.is_empty() or not mate.children.is_empty()): continue
		p.due=clock+TERM
		expecting+=1
		if expecting>=room: break
	if expecting:
		house(town)
		record(town,"Un bebé en camino" if expecting==1 else "%d bebés en camino"%expecting)
		return
	if paired or size>=beds(town): return
	# A closed valley of three founder couples soon has only close relatives.
	# An outsider can settle only for an unpaired descendant with no local match.
	for p in town.living:
		if p.booked or p.age<23 or p.age>=40 or p.partner>=0 or p.generation<2: continue
		if p.due: continue
		if clock<next_event or _free_food(town)<size: continue
		var newcomer=_newcomer(town,not p.female,p.age,p.home)
		arrivals+=1
		next_event=clock+YEAR*4
		house(town)
		record(town,newcomer.first_name+" llegó de otro valle")
		return

# Workers only read residents. Each chunk owns both its family events and
# its census records. Join in living order before applying any changes.
class Calendar:
	const PART:=1400
	class Chunk:
		var events:Array[Town.Person]=[]
		var records:=PackedFloat64Array()
	var source:Array[Town.Person]
	var day:int
	var area:Rect2i
	var parts:Array[Chunk]=[]
	var job:=-1
	var ordered:Array[Town.Person]=[]
	func _init(residents:Array[Town.Person],when:int,bounds:=Rect2i()):
		if residents.is_empty(): return
		source=residents
		day=when
		area=bounds
		for i in range(0,residents.size(),PART): parts.append(Chunk.new())
		job=WorkerThreadPool.add_group_task(scan,parts.size(),mini(parts.size(),3),true,"Calendario y censo")
		if job<0:
			for i in parts.size(): scan(i)

	static func snapshot(residents:Array[Town.Person],start:int,end:int,rect:Rect2i,when:int,part:Chunk):
		var records:=PackedFloat64Array()
		var census:=rect.has_area()
		if census: records.resize(3*(end-start))
		var j:=0
		for i in range(start,end):
			var p:=residents[i]
			if when>=0 and (p.due==when or p.birthday==when or p.birthday<0 or p.age>=p.lifespan):
				part.events.append(p)
			if not census: continue
			records[j]=p.id
			records[j+1]=p.task+(p.cargo<<6)+(512 if p.due>0 else 0)
			records[j+2]=-1.
			if p.waypoint<p.path.size():
				var c:=p.objective
				if not rect.has_point(c):
					# A foreign destination requires the sparse fallback. All
					# remaining calendar events must still be collected.
					census=false
					continue
				records[j+2]=(c.y-rect.position.y)*rect.size.x+c.x-rect.position.x
			j+=3
		if census: part.records=records

	func scan(index:int):
		var start:=index*PART
		snapshot(source,start,mini(start+PART,source.size()),area,day,parts[index])

	func join():
		if job>=0:
			WorkerThreadPool.wait_for_group_task_completion(job)
			job=-1

	func finish() -> Array[Town.Person]:
		if parts.is_empty(): return ordered
		join()
		var events:Array[Town.Person]=[]
		for part in parts: events.append_array(part.events)
		return events

func advance(town:Town,calendar:Calendar=null):
	clock+=1
	var changed:=false
	# The normal loop walks the live array. A calendar is an independent
	# ordered snapshot, so retire() does not shift its next event.
	var residents:=calendar.finish() if calendar else town.living
	var i:=0
	for _turn in residents.size():
		var p:=residents[i]
		i+=1
		if p.due==clock and _birth(town,p): changed=true
		if p.birthday<0: _resume_age(p)
		if clock==p.birthday:
			if p.age<p.lifespan: p.age+=1
			p.birthday=clock+interval(p.age)
			if p.age==ADULT:
				changed=true
				record(town,p.first_name+" ya es mayor de edad")
		# Finish the current job and unload before retiring the navigation slot.
		if p.age>=p.lifespan and not p.booked and not p.service.alert and p.task==town.IDLE and p.cargo==town.EMPTY:
			town.eco.reaction(p.current,0,p.id)
			town.retire(p)
			if not calendar: i-=1
			deaths+=1
			town.guard.log_event(town,"Muertes naturales")
			changed=true
			record(town,"%s murió a los %d años"%[p.first_name,p.age])
	if changed and town.completed>=2: house(town)
	if clock%Rules.NUTRITION_PERIOD==0: nutrition(town)
	if clock%60==0: _decide(town)
	# Births, deaths and partner decisions may have changed the census.
	if changed or clock%60==0: town._pending_births=-1
