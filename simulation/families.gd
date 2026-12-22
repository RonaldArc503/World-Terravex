extends RefCounted
const Town=preload("res://simulation/settlement.gd")

# One person keeps the same index for life and in the family register.
# Only town.living takes turns, needs food, or occupies cells.
const YEAR:=360
const TERM:=YEAR*3/4
const ADULT:=18
const SENIOR:=60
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

func _partner(town,p) -> int:
	var best:=-1
	var score:=INF
	for other in town.living:
		if other.id==town.promised or other.booked or p.female==other.female or other.partner>=0 or other.age<ADULT or other.age>=SENIOR: continue
		var gap:=absi(p.age-other.age)
		if gap>19 or related(town,p.id,other.id): continue
		var cost:=gap+Vector2(p.cell).distance_to(other.cell)*.38
		if cost<score:
			score=cost
			best=other.id
	return best

func beds(town) -> int:
	var count:=0
	for h in town.huts: count+=h.beds()
	return count

func pending_births(town) -> int:
	var count:=0
	for p:Town.Person in town.living:
		if p.due>0: count+=1
	return count

func expected(town) -> int:
	return town.living.size()+pending_births(town)+town.arrivals_due

# Give first choice to couples with dependent children. The largest completed
# homes are reserved for the largest households. Keep one bed per pregnancy.
func house(town):
	var free:=[]
	for h in town.huts: free.append(h.beds())
	var groups:=[]
	var grouped:={}
	# Once a bed is reserved for a child or a migrating household, an
	# intervention may not take it away. Queue newer adults first instead.
	var waiting:=expected(town)-beds(town)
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
		if expecting: group.insert(2,-1)
		groups.append(group)
	for p in town.living:
		if not grouped.has(p.id): groups.append([p.id])
	groups.sort_custom(func(a,b): return a.size()>b.size() if a.size()!=b.size() else a[0]<b[0])
	for group in groups:
		var at:=-1
		for k in group.size():
			if at<0 or free[at]==0:
				var score:=-INF
				for i in free.size():
					if free[i]<=0: continue
					var fit:=mini(group.size()-k,free[i])*10.-float(free[i])
					if town.people[group[0]].home==i: fit+=.5
					if town.huts[i].owner>=0 and town.huts[i].owner in group: fit+=6.
					if fit>score:
						score=fit
						at=i
			if at<0: return
			free[at]-=1
			if group[k]>=0: town.people[group[k]].home=at

	for p in town.living:
		if p.service.alert or p.age>=3 or p.cell==town.huts[p.home].door: continue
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

func _birth(town,mom):
	var dad=town.people[mom.partner]
	var girl:=rng.randi()%2==0
	if mom.children.size()==1: girl=not town.people[mom.children[0]].female
	var child=_newcomer(town,girl,0,mom.home)
	child.mother=mom.id
	child.father=dad.id
	child.generation=1+maxi(mom.generation,dad.generation)
	mom.children.append(child.id)
	dad.children.append(child.id)
	if town.guard.network:
		var net=town.guard.network.get_ref()
		if net: net.realms.court.birth(net.realms,town,child)
	mom.due=0
	mom.ready_at=clock+YEAR*2
	births+=1
	town.guard.log_event(town,"Nacimientos")
	house(town)
	record(town,"Nació %s · %s y %s"%[child.first_name,mom.first_name,dad.first_name])

func _free_food(town) -> int:
	return town.grain+town.pantry-town.held_meals-town.held_grain+town.port.fish-town.port.held+town.mill.bread-town.mill.held

# The same provisions test feeds the household panel and the decision.
func growth_limit(town,size:int,capacity:int) -> String:
	if town.completed<2: return "Faltan refugios"
	if town.lodge<0: return "Falta la casa comunal"
	if size>=capacity: return "Faltan plazas en las viviendas"
	if town.guard.unrest>=50: return "Inestabilidad en la aldea"
	var reserve:int=maxi(6,ceili(size*.08))+size-town.living.size()-town.arrivals_due
	if _free_food(town)<reserve: return "Faltan reservas de comida"
	return ""

func _decide(town):
	if town.completed<2: return
	# Match a bounded batch, then consider existing households in the same turn.
	var paired:=0
	var limit:=clampi(town.living.size()/20,1,6)
	var attempts:=0
	var offset:int=0 if town.living.size()<=120 else (clock/60*17)%town.living.size()
	for i in town.living.size():
		var p=town.living[(offset+i)%town.living.size()]
		if p.id==town.promised or p.booked or p.age<ADULT or p.age>=SENIOR or p.partner>=0: continue
		if town.living.size()>120 and attempts>=16: break
		attempts+=1
		var other:=_partner(town,p)
		if other<0: continue
		_pair(town,p,town.people[other])
		paired+=1
		if paired>=limit: break
	if paired: house(town)
	var size:=expected(town)
	# Food for the household and dependents, excluding meals already claimed.
	# A whole year's census in storage used to exceed the granary itself.
	if not growth_limit(town,size,beds(town)).is_empty(): return
	var choice=null
	for p in town.living:
		if p.service.alert or p.booked or not p.female or p.partner<0 or p.due>0 or p.ready_at>clock: continue
		if p.age<ADULT or p.age>=48 or p.children.size()>=3 or p.home<0: continue
		if not town.damage.available(Town.Damage.HOUSE,p.home): continue
		var mate=town.people[p.partner]
		if mate.home<0 or not mate.alive or mate.village!=town.number or mate.service.alert or mate.booked or mate.age>=SENIOR or p.appetite>.72 or mate.appetite>.72: continue
		if choice==null or p.children.size()<choice.children.size(): choice=p
	if choice!=null:
		choice.due=clock+TERM
		house(town)
		record(town,choice.first_name+" espera un bebé")
		return
	if paired: return
	# A closed valley of three founder couples soon has only close relatives.
	# An outsider can settle only for an unpaired descendant with no local match.
	for p in town.living:
		if p.booked or p.age<23 or p.age>=40 or p.partner>=0 or p.generation<2: continue
		if attempts>=16 and town.living.size()>120: return
		if clock<next_event or _free_food(town)<size: continue
		var newcomer=_newcomer(town,not p.female,p.age,p.home)
		arrivals+=1
		next_event=clock+YEAR*4
		house(town)
		record(town,newcomer.first_name+" llegó de otro valle")
		return

func advance(town):
	clock+=1
	var changed:=false
	for p:Town.Person in town.living.duplicate():
		if p.due==clock: _birth(town,p)
		if p.birthday<0: _resume_age(p)
		if clock==p.birthday:
			if p.age<p.lifespan: p.age+=1
			p.birthday=clock+interval(p.age)
			if p.age==ADULT:
				changed=true
				record(town,p.first_name+" ya es mayor de edad")
		# Finish the current job and unload before retiring the navigation slot.
		if not p.booked and not p.service.alert and p.age>=p.lifespan and p.task==town.IDLE and p.cargo==town.EMPTY:
			town.retire(p)
			deaths+=1
			town.guard.log_event(town,"Muertes naturales")
			changed=true
			record(town,"%s murió a los %d años"%[p.first_name,p.age])
	if changed and town.completed>=2: house(town)
	if clock%60==0: _decide(town)
