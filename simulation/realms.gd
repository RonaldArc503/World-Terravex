extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Rules=preload("res://simulation/civic_rules.gd")
const Offices=preload("res://simulation/offices.gd")
const YEAR:=Town.Family.YEAR
const HUMAN_LIMIT:=Town.Family.HUMAN_LIMIT
const TERM:=8*YEAR
const HISTORY:=320
const NAMES:=["Ámbar","Sauceda","Olmeda","Ribera"]
const PEOPLES:=["Albares","Sálvaros","Olmedanos","Ribereños"]
const COLORS:=[Color("ffce78"),Color("6edaff"),Color("ff836c"),Color("cdb4ff"),Color("7be59b"),Color("f784b1"),Color("e1eb68"),Color("63edd6")]
const PLACES:=["Fresno","Encina","Bruma","Alba","Pinar","Loma","Cedro","Sierra","Lago","Valle","Prado","Roca"]
const LOCALS:=["Fresnenses","Encineros","Brumenses","Albenses","Pinariegos","Lomeros","Cedrenses","Serranos","Lacustres","Vallenses","Pradenses","Roqueños"]

static func place_name(i:int) -> String:
	if i<NAMES.size(): return NAMES[i]
	var k:=i-NAMES.size()
	return PLACES[k%PLACES.size()]+(" "+str(1+k/PLACES.size()) if k>=PLACES.size() else "")

static func demonym(i:int) -> String:
	return PEOPLES[i] if i<PEOPLES.size() else LOCALS[(i-PEOPLES.size())%LOCALS.size()]

static func tint(i:int) -> Color:
	return COLORS[i] if i<COLORS.size() else Color.from_hsv(fposmod((i-COLORS.size())*.618+.65,1.),.58,1.)

const PACT:=18
const ALLY:=Rules.ALLIANCE_SCORE
const UNION:=60
const RIVAL:=Rules.BAD_OPINION
# One seat per settled village, indexed like the permanent regional register.
# An expedition's empty destination has no seat until the families arrive.
var court:=preload("res://simulation/courts.gd").new()
var seats:Array=[]
# Species belongs to the local population. Conquest may change a crown
# without silently changing that population. Old saves contain only humans.
const HUMAN:="humano"
var _species:Dictionary={}
var civil_combat:=Rules.CIVIL_COMBAT_DEFAULT

func species(i:int) -> String:
	return _species.get(i,HUMAN)

func set_species(i:int,kind:String) -> bool:
	if i<0 or i>=seats.size() or kind.is_empty() or kind!=kind.strip_edges() or kind.length()>64: return false
	if kind==HUMAN: _species.erase(i)
	else: _species[i]=kind
	return true

# Keep the three original seat fields. The capital alone has two offices.
var chiefs:Dictionary={}
var vacancies:Dictionary={} # capital -> (late monarch, coronation day)
var _installing:=false # A recalled column may trigger sync() during a coronation.
var _network:WeakRef
var enemies:Dictionary={}
var ties:Dictionary={}
var history:=PackedStringArray()
# The capital remains a flat index for navigation, combat and diplomacy.
# Only indirect oaths need a separate parent in the save.
var lords:Dictionary={}
var revision:=0
var relations_revision:=0

func lord(i:int) -> int:
	return lords.get(i,seats[i].capital)

func branch(i:int) -> Array[int]:
	var result:Array[int]=[i]
	var cursor:=0
	while cursor<result.size():
		var head:=result[cursor]
		for j in seats.size():
			if j!=head and lord(j)==head: result.append(j)
		cursor+=1
	return result

func crown_of(i:int) -> int:
	return seats[i].capital if i<seats.size() else i

func king(i:int) -> int:
	if i<0 or i>=seats.size(): return -1
	return seats[seats[i].capital].leader

func chief(i:int) -> int:
	if i<0 or i>=seats.size(): return -1
	return chiefs.get(i,-1) if seats[i].capital==i else seats[i].leader

func war_skill(i:int) -> int:
	var id:=chief(i)
	if id<0: return 0
	# Stable personal attribute, including after a change of residence.
	var t:Town=_network.get_ref().towns[i]
	return posmod(hash([t.eco.map.world_seed,id,"guerra"]),Rules.WAR_MAX+1)

func free_slots(i:int,planning:=false) -> int:
	var net=_network.get_ref() if _network else null
	if not net: return HUMAN_LIMIT
	var root:=crown_of(i)
	var room:=HUMAN_LIMIT
	# Each local living list excludes past generations.
	for t:Town in net.towns:
		if crown_of(t.number)==root: room-=t.living.size()
	# At most one pregnancy per resident. Only count them when planning
	# new families above half capacity, never per birth.
	if planning and room>0 and room<HUMAN_LIMIT/2:
		for t:Town in net.towns:
			if crown_of(t.number)!=root: continue
			room-=t.family.pending_births(t)
			if room<=0: break
	return maxi(0,room)

func can_absorb(group:Array,root:int) -> bool:
	var net=_network.get_ref() if _network else null
	if not net or net.towns[0].people.size()<=HUMAN_LIMIT: return true
	var room:=free_slots(root)
	for id in group:
		room-=net.towns[id].living.size()
		if room<0: return false
	return true

func pledge(i:int,liege:int) -> bool:
	var group:=branch(i)
	if i!=liege and liege in group: return false
	var root:int=i if i==liege else seats[liege].capital
	if i!=liege and root!=seats[i].capital and not can_absorb(group,root): return false
	var original:int=seats[i].capital
	var head:=chief(i)
	# Preserve each existing direct oath when the entire house changes sides.
	for j in group:
		var parent:=liege if j==i else lord(j)
		if parent==root: lords.erase(j)
		else: lords[j]=parent
		seats[j].capital=root
	revision+=1
	if original!=root and _network and _network.get_ref():
		var t:Town=_network.get_ref().towns[i]
		if original==i:
			chiefs.erase(i)
			vacancies.erase(i)
			_install_chief(t,head)
		elif root==i and head>=0:
			coronate(i,head)
	return true

func _valid_lords(data:Dictionary) -> bool:
	for i in data:
		var j=data[i]
		if not i is int or not j is int or mini(i,j)<0 or maxi(i,j)>=seats.size(): return false
		if seats[i].capital==i or seats[i].capital!=seats[j].capital or j==seats[i].capital: return false
		var cursor:int=i
		for step in data.size():
			if not data.has(cursor): break
			cursor=data[cursor]
		if data.has(cursor): return false
	return true

# Group the high-volume counters in the same persisted diary as politics.
func count_event(clock:int,i:int,kind:String,amount:=1):
	var year:="%d  ·  "%[1+clock/YEAR]
	var name:=place_name(i)
	if i<seats.size() and seats[i].capital!=i: name+=" ("+place_name(seats[i].capital)+")"
	var label:=name+" · "+kind+" "
	var prefix:=year+label
	for j in range(history.size()-1,-1,-1):
		if not history[j].begins_with(year): break
		if history[j].begins_with(prefix):
			history[j]=prefix+str(int(history[j].substr(prefix.length()))+amount)
			return
	record(clock,label+str(amount))

func record(clock:int,event:String):
	if history.size()>=HISTORY: history.remove_at(0)
	history.append("%d  ·  %s"%[1+clock/YEAR,event])

func pair(a:int,b:int) -> Vector2i:
	return Vector2i(mini(a,b),maxi(a,b))

func joined(i:int) -> bool:
	for j in seats.size():
		if j!=i and seats[j].capital==seats[i].capital: return true
	return false

func crown(i:int) -> bool:
	return seats[i].capital==i and joined(i)

func title(i:int,established:=false) -> String:
	if i>=seats.size(): return "En fundación"
	var cap:int=seats[i].capital
	var net=_network.get_ref() if _network else null
	var name:String=net.heraldry.kingdom_name(cap) if net else place_name(cap)
	if court.active and court.houses[cap].empire: return "Imperio de "+name
	return ("Reino de " if joined(i) or (court.active and established) else "Concejo de ")+name

func tier(score:int) -> String:
	if score>=ALLY: return "Alianza"
	if score>=PACT: return "Pacto comercial"
	if score<=RIVAL: return "Rivalidad"
	return "Neutral"

func _choose(t:Town,previous:int,royal:bool,exclude:=-1) -> int:
	var best:=-1
	var merit:=-1
	for p in t.living:
		if p.age<Town.Family.ADULT or p.id==exclude or not p.alive or p.service.health<=0: continue
		var score:=mini(50,p.age)+mini(30,p.trips)
		for knowledge in p.skill: score+=knowledge
		if royal and previous>=0 and previous in [p.mother,p.father]: score+=1000
		if score>merit or (score==merit and p.id<best):
			best=p.id
			merit=score
	return best

func _install_chief(t:Town,id:int):
	var i:=t.number
	var s:Dictionary=seats[i]
	var old:int=s.leader
	if id<0 or not t.people[id].alive or t.people[id].village!=i or t.people[id].age<Rules.ADULT:
		id=_choose(t,-1,false)
	if old==id: return
	s.leader=id
	s.since=t.family.clock
	if court.active: court.install(self,t,old,"jefatura local")

func _capital_chief(t:Town):
	var id:int=chief(t.number)
	if id>=0 and t.people[id].alive and t.people[id].village==t.number and id!=king(t.number): return
	id=_choose(t,-1,false,king(t.number))
	if id>=0: chiefs[t.number]=id
	else: chiefs.erase(t.number)

func coronate(i:int,id:int) -> bool:
	if i<0 or i>=seats.size() or seats[i].capital!=i or id<0: return false
	var net=_network.get_ref()
	var t:Town=net.towns[i]
	if id>=t.people.size(): return false
	var p:=t.people[id]
	var home:Town=net.towns[p.village]
	if _installing or not Offices.available(home,p): return false
	var group:Array[int]=[]
	if home!=t:
		group=Offices.household(home,p)
		if group.is_empty(): return false
	_installing=true
	if home!=t:
		Offices.move(net,home,t,group)
		if crown_of(home.number)!=home.number and chief(home.number) in group: _install_chief(home,-1)
	elif p.service.unit or id in net.party or p.service.joined>=0 or id==t.promised: Offices.recall(net,t,p)
	var s:Dictionary=seats[i]
	var old:int=vacancies[i].x if vacancies.has(i) else s.leader
	s.leader=id
	if old!=id:
		s.since=t.family.clock
		if court.active: court.install(self,t,old,"sucesión" if vacancies.has(i) else "elección")
		else: record(t.family.clock,"%s · %s (%s)"%[place_name(i),p.first_name,"coronación"])
	vacancies.erase(i)
	_capital_chief(t)
	_installing=false
	return true

func _vacate(t:Town,old:int):
	var i:=t.number
	var clock:=t.family.clock
	seats[i].leader=-1
	seats[i].since=clock
	if court.active: court.install(self,t,old,"fallecimiento")
	var months:=court.dice(t,old,clock).randi_range(Rules.MIN_MONTHS,Rules.MAX_MONTHS)
	vacancies[i]=Vector2i(old,clock+months*Rules.MONTH)

func relocate_crown(old:int,successor:int):
	revision+=1
	var net=_network.get_ref()
	var a:Town=net.towns[old]
	var b:Town=net.towns[successor]
	var previous:int=seats[old].leader
	var next_head:int=seats[successor].leader
	if previous>=0 and not a.people[previous].alive: _vacate(a,previous)
	var pending:Vector2i=vacancies.get(old,Vector2i(-1,-1))
	vacancies.erase(old)
	if next_head>=0: chiefs[successor]=next_head
	if pending.x>=0:
		seats[successor].leader=-1
		seats[successor].since=seats[old].since
		if court.active: court.install(self,b,next_head,"traslado de la corte")
		vacancies[successor]=pending
	elif not coronate(successor,previous):
		coronate(successor,next_head)
	if court.active and (pending.x>=0 or king(successor)==previous):
		var source:Dictionary=court.houses[old]
		var dest:Dictionary=court.houses[successor]
		dest.dynasty=source.dynasty
		dest.law=source.law
		if previous>=0 and king(successor)==previous and not dest.reigns.is_empty():
			dest.reigns[-1].dynasty=source.dynasty
			court.nobles[previous].dynasty=source.dynasty
	_capital_chief(b)
	var acting:int=chiefs.get(old,-1)
	chiefs.erase(old)
	_install_chief(a,acting)
	if seats[old].capital==old: _capital_chief(a)

func _office(t:Town):
	var i:=t.number
	var s:Dictionary=seats[i]
	var clock:=t.family.clock
	var old:int=s.leader
	if s.capital!=i:
		if old<0 or not t.people[old].alive or t.people[old].village!=i or t.people[old].age<Rules.ADULT:
			_install_chief(t,-1)
		return
	_capital_chief(t)
	if old>=0:
		var prior:=t.people[old]
		if not prior.alive:
			_vacate(t,old)
			return
		if prior.village==i:
			if prior.service.unit and Offices.available(t,prior): coronate(i,old)
			if court.active:
				var h:Dictionary=court.houses[i]
				var regent:int=h.regent
				var heir:int=h.heir
				if (regent>=0 and (prior.age>=18 or not t.people[regent].alive or t.people[regent].village!=i)) or (heir>=0 and (not t.people[heir].alive or t.people[heir].village!=i)):
					court.councillors(self,t)
			return
		s.leader=-1
	if vacancies.has(i):
		if clock<vacancies[i].y: return
		coronate(i,Offices.successor(self,t,vacancies[i].x))
	elif not t.living.is_empty():
		if not coronate(i,_choose(t,-1,false)):
			for p in t.living:
				if p.age>=Rules.ADULT and coronate(i,p.id): break

func sync(towns:Array):
	if _installing: return
	if not _network and not towns.is_empty(): _network=towns[0].guard.network
	for t:Town in towns:
		if not t.settled() and t==towns.back(): continue
		var i:=t.number
		if i==seats.size():
			revision+=1
			seats.append({"capital":i,"leader":-1,"since":t.family.clock})
			for j in i:
				ties[Vector2i(j,i)]={"score":0,"trades":0,"allied":-1,"contact":t.family.clock}
		if court.active and i==court.houses.size(): court.found(self,t)
		_office(t)

func _change(key:Vector2i,clock:int,delta:int,why:String,by_player:=false):
	var tie:Dictionary=ties[key]
	relations_revision+=1
	var before:=tier(tie.score)
	var next:=clampi(tie.score+delta,-100,100)
	# Trade and marriages improve relations but cannot bypass the
	# prestige required for a new military alliance. A loss of prestige
	# does not dissolve a pact that already exists.
	if court.active and not by_player and tie.score<ALLY and next>=ALLY and crown_of(key.x)==key.x and crown_of(key.y)==key.y:
		if not court.may_ally(self,key.x,key.y) and not court.may_ally(self,key.y,key.x):
			next=ALLY-1
	tie.score=next
	if before==tier(tie.score): return
	tie.allied=clock if tie.score>=ALLY else -1
	if why in ["guerra","paz"]: return # The conflict ledger names both parties and the cause.
	record(clock,"%s y %s · %s (%s)"%[place_name(key.x),place_name(key.y),tier(tie.score),why])

func contact(a:int,b:int,clock:int,trade:bool):
	var key:=pair(a,b)
	var tie:Dictionary=ties[key]
	tie.contact=clock
	if trade: tie.trades+=1
	_change(key,clock,10 if trade else 6,"trueque" if trade else "mudanza")

func priority(key:Vector2i) -> int:
	var score:int=ties[key].score
	if score>=PACT: return 1
	if score<=RIVAL: return -1
	return 0

func _scarce(t:Town) -> bool:
	return t.grain-t.held_grain+t.pantry-t.held_meals<t.living.size()/2

func _union(a:Town,b:Town):
	var x:int=seats[a.number].capital
	var y:int=seats[b.number].capital
	if x==y or a.lodge<0 or b.lodge<0: return
	if seats[x].leader<0 or seats[y].leader<0: return
	# Existing crowns take precedence. Otherwise the larger council hosts the court.
	if crown(y) or (not crown(x) and b.living.size()>a.living.size()):
		var temp:=x
		x=y
		y=temp
	if not pledge(y,x): return
	record(a.family.clock,"%s se une a %s · alianza estable"%[place_name(y),place_name(x)])

func advance(towns:Array,truce:=PackedInt32Array()):
	sync(towns)
	var clock:int=towns[0].family.clock
	if clock%YEAR!=0: return
	for key:Vector2i in ties:
		var a:Town=towns[key.x]
		var b:Town=towns[key.y]
		var tie:Dictionary=ties[key]
		var crowns:=pair(seats[key.x].capital,seats[key.y].capital)
		if enemies.has(crowns): continue
		if clock-tie.contact>=3*YEAR and not court.standing_alliance(key):
			if _scarce(a) and _scarce(b):
				_change(key,clock,-5,"escasez")
			elif tie.score>0: _change(key,clock,-1,"sin trato")
			elif tie.score<0: _change(key,clock,1,"tregua")
		if key.y<truce.size() and clock<maxi(truce[key.x],truce[key.y]): continue
		if not enemies.is_empty() or court.active: continue
		if tie.score>=UNION and mini(a.living.size(),b.living.size())<18 and tie.trades>=4 and clock-tie.allied>=5*YEAR:
			_union(a,b)

func capture() -> Dictionary:
	var data:={"version":1,"seats":seats.duplicate(true),"ties":ties.duplicate(true),"history":history.duplicate()}
	data.offices={"version":1,"chiefs":chiefs.duplicate(),"vacancies":vacancies.duplicate()}
	data.civil_combat=civil_combat
	if not _species.is_empty(): data.species=_species.duplicate()
	if court.active: data.court=court.capture()
	if not lords.is_empty(): data.lords=lords.duplicate()
	return data

func restore(data,network) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	if not data.get("seats") is Array or not data.get("ties") is Dictionary or not data.get("history") is PackedStringArray: return false
	var towns:Array=network.towns
	_network=towns[0].guard.network
	var clock:int=towns[0].family.clock
	var count:=towns.size()
	if count>1 and not towns[-1].settled(): count-=1
	if data.seats.size()!=count or data.ties.size()!=count*(count-1)/2 or data.history.size()>HISTORY: return false
	for message in data.history:
		if message.length()>128: return false
	for i in count:
		var s=data.seats[i]
		if not s is Dictionary or s.size()!=3: return false
		for field in ["capital","leader","since"]:
			if not s.get(field) is int: return false
		var t:Town=towns[i]
		if s.capital<0 or s.capital>=count or s.since<0 or s.since>clock: return false
		if s.leader< -1 or s.leader>=t.people.size(): return false
		if s.leader>=0:
			var p:=t.people[s.leader]
			if not p.alive or p.village!=i or (p.age<18 and not data.has("court")): return false
		elif _choose(t,-1,false)>=0 and not (data.get("offices") is Dictionary and data.offices.get("vacancies") is Dictionary and data.offices.vacancies.has(i)): return false
	var trades:=0
	for i in count:
		var cap:int=data.seats[i].capital
		if data.seats[cap].capital!=cap: return false
		# A player-ordered conquest can predate either communal hall.
		if cap!=i and network.campaign.conquests==0 and (towns[cap].lodge<0 or (towns[i].lodge<0 and (towns[i].founded<=0 or towns[i].pioneer))): return false
		for j in i:
			var tie=data.ties.get(Vector2i(j,i))
			if not tie is Dictionary or tie.size()!=4: return false
			for field in ["score","trades","allied","contact"]:
				if not tie.get(field) is int: return false
			if tie.score< -100 or tie.score>100 or tie.trades<0 or tie.trades>network.swaps: return false
			if tie.contact<0 or tie.contact>clock or tie.allied< -1 or tie.allied>clock: return false
			if (tie.allied>=0)!=(tie.score>=ALLY): return false
			trades+=tie.trades
	if trades>network.swaps: return false
	seats=data.seats.duplicate(true)
	if not data.get("civil_combat",false) is bool or not data.get("species",{}) is Dictionary: return false
	civil_combat=data.get("civil_combat",false)
	_species.clear()
	for i in data.get("species",{}):
		if not i is int or not data.species[i] is String or not set_species(i,data.species[i]): return false
	if data.has("offices"):
		if not Offices.valid(data.offices,self,towns,clock): return false
		chiefs=data.offices.chiefs.duplicate()
		vacancies=data.offices.vacancies.duplicate()
	else:
		for i in count:
			if crown_of(i)==i: _capital_chief(towns[i])
	if not data.get("lords",{}) is Dictionary or not _valid_lords(data.get("lords",{})): return false
	lords=data.get("lords",{}).duplicate()
	revision+=1
	ties=data.ties.duplicate(true)
	history=data.history.duplicate()
	return not data.has("court") or court.restore(data.court,network,self)
