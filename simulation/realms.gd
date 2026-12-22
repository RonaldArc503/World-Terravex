extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const YEAR:=Town.Family.YEAR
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
const ALLY:=36
const UNION:=60
const RIVAL:=-15
# One seat per settled village, indexed like the permanent regional register.
# An expedition's empty destination has no seat until the families arrive.
var court:=preload("res://simulation/courts.gd").new()
var seats:Array=[]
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

func pledge(i:int,liege:int):
	var group:=branch(i)
	if i!=liege and liege in group: return
	var root:int=i if i==liege else seats[liege].capital
	# Preserve each existing direct oath when the entire house changes sides.
	for j in group:
		var parent:=liege if j==i else lord(j)
		if parent==root: lords.erase(j)
		else: lords[j]=parent
		seats[j].capital=root
	revision+=1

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
	if court.active and court.houses[cap].empire: return "Imperio de "+place_name(cap)
	return ("Reino de " if joined(i) or (court.active and established) else "Concejo de ")+place_name(cap)

func tier(score:int) -> String:
	if score>=ALLY: return "Alianza"
	if score>=PACT: return "Pacto comercial"
	if score<=RIVAL: return "Rivalidad"
	return "Neutral"

func _choose(t:Town,previous:int,royal:bool) -> int:
	var best:=-1
	var merit:=-1
	for p in t.living:
		if p.age<Town.Family.ADULT: continue
		var score:=mini(50,p.age)+mini(30,p.trips)
		for knowledge in p.skill: score+=knowledge
		if royal and previous>=0 and previous in [p.mother,p.father]: score+=1000
		if score>merit or (score==merit and p.id<best):
			best=p.id
			merit=score
	return best

func _office(t:Town):
	var i:=t.number
	var s:Dictionary=seats[i]
	var clock:=t.family.clock
	var old:int=s.leader
	var royal:=(court.active and t.lodge>=0) or crown(i)
	var reason:="elección"
	if old>=0:
		var prior:=t.people[old]
		if not prior.alive: reason="fallecimiento"
		elif prior.village!=i: reason="mudanza"
		elif royal or clock-s.since<TERM:
			if court.active:
				var h:Dictionary=court.houses[i]
				var regent:int=h.regent
				var heir:int=h.heir
				if (regent>=0 and (prior.age>=18 or not t.people[regent].alive or t.people[regent].village!=i)) or (heir>=0 and (not t.people[heir].alive or t.people[heir].village!=i)):
					court.councillors(self,t)
			return
		else: reason="fin de mandato"
	var winner:=court.success(self,t,old) if court.active and royal and old>=0 else _choose(t,old,royal)
	if old==winner and old<0: return
	s.since=clock
	s.leader=winner
	var label:="Sin titular"
	if winner>=0:
		var p:=t.people[winner]
		label=p.first_name
		if winner==old: reason="reelección"
		elif royal and old>=0 and old in [p.mother,p.father]: reason="herencia"
	if court.active and old!=winner: court.install(self,t,old,reason)
	else: record(clock,"%s · %s (%s)"%[place_name(i),label,reason])

func sync(towns:Array):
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

func _change(key:Vector2i,clock:int,delta:int,why:String):
	var tie:Dictionary=ties[key]
	relations_revision+=1
	var before:=tier(tie.score)
	tie.score=clampi(tie.score+delta,-100,100)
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
	pledge(y,x)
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
		if clock-tie.contact>=3*YEAR:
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
	if court.active: data.court=court.capture()
	if not lords.is_empty(): data.lords=lords.duplicate()
	return data

func restore(data,network) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	if not data.get("seats") is Array or not data.get("ties") is Dictionary or not data.get("history") is PackedStringArray: return false
	var towns:Array=network.towns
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
		elif _choose(t,-1,false)>=0: return false
	var trades:=0
	for i in count:
		var cap:int=data.seats[i].capital
		if data.seats[cap].capital!=cap: return false
		if cap!=i and (towns[cap].lodge<0 or (towns[i].lodge<0 and (towns[i].founded<=0 or towns[i].pioneer))): return false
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
	if not data.get("lords",{}) is Dictionary or not _valid_lords(data.get("lords",{})): return false
	lords=data.get("lords",{}).duplicate()
	revision+=1
	ties=data.ties.duplicate(true)
	history=data.history.duplicate()
	return not data.has("court") or court.restore(data.court,network,self)
