extends RefCounted

# The family register owns people. A lineage stores only stable citizen IDs,
# personal qualities, origin, and the succession of offices.
const Civic=preload("res://simulation/civic_rules.gd")
const YEAR:=Civic.YEAR
const MILITARY:="Alianza militar"
const SHIELD:="Pacto defensivo"
const SAFE:="No agresión"
const MARKET:="Acuerdo comercial"
const PROTECT:="Protección"
const TAX:="Tributo"
const WEDDING:="Matrimonio dinástico"
const OATH:="Vasallaje voluntario"
const LAWS:=["Primogenitura","Preferencia masculina","Elección de la casa"]
const TRAITS:=["Ambición","Agresividad","Diplomacia","Estrategia","Autoritarismo","Prudencia","Avaricia","Generosidad","Honor","Valentía","Paciencia","Administración","Expansión","Fidelidad","Liderazgo"]
enum {AMBITION,AGGRESSION,DIPLOMACY,STRATEGY,CONTROL,CAUTION,GREED,GIVING,HONOUR,COURAGE,PATIENCE,ADMIN,EXPANSION,FIDELITY,LEAD}
const GOALS:=["Vivienda","Alimentos","Infraestructura","Comercio","Exploración","Colonización","Reclutamiento","Fortificación","Administración"]
enum {HOUSING,FOOD,WORKS,TRADE,EXPLORE,COLONY,RECRUIT,FORTIFY,GOVERN}
var houses:Array=[]
var nobles:Dictionary={}
var accords:Dictionary={}
var claims:Dictionary={}
var promise:=Vector2i(-1,-1)
var active:=false

# Independent streams keep a ruler's character stable even when the order
# of economic or military updates changes.
func dice(t,person:int,salt:int) -> RandomNumberGenerator:
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash([t.eco.map.world_seed,t.number,person,salt])
	return rng

func _house(i:int) -> Dictionary:
	return {"law":0,"dynasty":-1,"heir":-1,"regent":-1,"rival":-1,"council":[-1,-1,-1],
		"prestige":Civic.PRESTIGE_INITIAL,"legitimacy":65,"stability":70,"approval":65,"authority":55,
		"influence":0,"power":0,"wealth":0,"land":0,"tax":10,"paid":0,"wins":0,"losses":0,
		"empire":false,"strain":0,"goal":GOVERN,"aim":"Consolidar la casa","next":0,
		"reigns":[],"log":[],"seat":i,"lord":i,"recognized":0,"support":0,"memory":-1,"last":-1}

func name_of(t,id:int) -> String:
	return t.people[id].first_name if id>=0 else "Vacante"

func family_name(r,t,id:int) -> String:
	if id<0 or not nobles.has(id): return "Sin linaje"
	return "%s de %s"%[name_of(t,id),r.place_name(nobles[id].origin)]

func record(r,t,message:String,world:=true,actor:=-1):
	var h:Dictionary=houses[t.number]
	var line:="%s · %s"%[r.place_name(t.number),message]
	if world: r.record(t.family.clock,line.left(108))
	h.log.append([t.family.clock,actor if actor>=0 else r.seats[t.number].leader,message])

func _identity(t,id:int,line:int,origin:int):
	if id<0 or nobles.has(id): return
	var rng:=dice(t,id,913)
	var stats:=PackedByteArray()
	for j in TRAITS.size(): stats.append(rng.randi_range(0,100))
	nobles[id]={"origin":origin,"dynasty":line if line>=0 else id,"traits":stats}

func related(t,p,old) -> int:
	if old.id in [p.mother,p.father]: return 0
	for parent in [p.mother,p.father]:
		if parent<0: continue
		if old.id in [t.people[parent].mother,t.people[parent].father]: return 1
		if parent in [old.mother,old.father]: return 2
		if t.family.related(t,old.id,p.id): return 3
	return 4

func _kin(t,leader:int) -> Array:
	var result:=[]
	var old=t.people[leader]
	for id in old.children:
		var child=t.people[id]
		if child.alive and child.village==t.number: result.append(child)
	for parent in [old.mother,old.father]:
		if parent<0: continue
		for id in t.people[parent].children:
			var person=t.people[id]
			if id!=leader and person.alive and person.village==t.number and person not in result: result.append(person)
	return result

func successors(t,leader:int,full:=false,realm=null) -> Array:
	var order:=[]
	if leader<0: return order
	var h:Dictionary=houses[t.number]
	var old=t.people[leader]
	# Only a succession expands the search beyond the household. Keep the
	# ordinary council update local and avoid scanning the whole register.
	var pool:Array=t.living if full else _kin(t,leader)
	if realm!=null:
		pool=[]
		for village in realm._network.get_ref().towns:
			if realm.crown_of(village.number)==t.number: pool.append_array(village.living)
	for p in pool:
		if p.id==leader or (realm==null and p.village!=t.number) or p.service.health==0: continue
		var kin:=related(t,p,old)
		if kin==4 and (not nobles.has(p.id) or nobles[p.id].dynasty!=h.dynasty): continue
		var score:int=(4-kin)*1000+p.age*2
		if h.law==1 and p.female: score-=250
		if h.law==2:
			score=(4-kin)*20+p.age+mini(50,p.trips)+p.service.rank*16+int(p.age>=18)*85
			if nobles.has(p.id): score+=nobles[p.id].traits[LEAD]
		order.append(Vector2i(score,p.id))
	order.sort_custom(func(a,b):return a.x>b.x or (a.x==b.x and a.y<b.y))
	return order

func success(r,t,old:int) -> int:
	var order:=successors(t,old,true)
	if order.is_empty(): return r._choose(t,old,false)
	return select_heir(t,order)

func select_heir(t,order:Array) -> int:
	var h:Dictionary=houses[t.number]
	h.rival=-1
	if order.is_empty(): return -1
	if order.size()>1 and (order[0].x-order[1].x<12 or h.stability<42):
		h.rival=order[1].y
	return order[0].y

func councillors(r,t):
	var h:Dictionary=houses[t.number]
	var id:int=r.seats[t.number].leader
	var candidates:=[]
	for p in t.living:
		if p.id==id or p.age<18 or p.service.health==0: continue
		candidates.append(p)
	var regent:=id>=0 and int(t.people[id].age)<18
	var previous:int=h.regent
	h.regent=-1
	for j in range(-1 if regent else 0,3):
		var best=-1
		var merit=-1
		for p in candidates:
			var skill:int=mini(30,p.trips)+mini(30,p.age)
			if j==1: skill+=p.service.rank*24+int(p.service.unit!=0)*30
			elif j==2:
				for n in p.skill: skill+=n
			elif j==0: skill+=p.generation+int(p.partner>=0)*8
			elif p.id in [t.people[id].mother,t.people[id].father]: skill+=100
			if skill>merit:
				best=p.id
				merit=skill
		if j<0: h.regent=best
		else: h.council[j]=best
		if best>=0:
			_identity(t,best,-1,t.number)
			candidates.erase(t.people[best])
	if previous!=h.regent:
		record(r,t,"Regencia de "+name_of(t,h.regent) if h.regent>=0 else "Fin de la regencia")
	var order:=successors(t,id)
	h.heir=-1 if order.is_empty() else order[0].y

func install(r,t,old:int,reason:String,legacy:=false):
	var i:int=t.number
	var s:Dictionary=r.seats[i]
	var h:Dictionary=houses[i]
	var id:int=s.leader
	var now:int=t.family.clock
	if not h.reigns.is_empty() and h.reigns[-1].end<0:
		h.reigns[-1].end=now
		h.reigns[-1].prestige=h.prestige
		h.reigns[-1].legitimacy=h.legitimacy
	if old>=0 and not t.people[old].alive and not r.vacancies.has(i):
		record(r,t,"Fallece "+name_of(t,old)+" · sucesión",true,old)
	if id<0:
		h.heir=-1
		h.regent=-1
		h.rival=-1
		h.council=[-1,-1,-1]
		record(r,t,"Sede vacante")
		return
	var direct:bool=old>=0 and related(t,t.people[id],t.people[old])<4
	var previous:int=h.dynasty
	_identity(t,id,previous if direct else -1,i)
	if direct and previous>=0: nobles[id].dynasty=previous
	h.dynasty=nobles[id].dynasty
	for kid in t.people[id].children: _identity(t,kid,h.dynasty,i)
	if previous>=0 and previous!=h.dynasty:
		record(r,t,"Cambio de dinastía · "+family_name(r,t,h.dynasty))
	h.legitimacy=clampi((78 if direct else 58)-(23 if h.rival>=0 else 0)+int(nobles[id].traits[HONOUR])/10,0,100)
	h.prestige=clampi((h.prestige+Civic.PRESTIGE_SUCCESSION)/2,0,100)
	h.reigns.append({"id":id,"start":s.since,"end":-1,"dynasty":h.dynasty,"prestige":h.prestige,"legitimacy":h.legitimacy})
	h.next=now+(3 if legacy else 1)*YEAR
	h.aim="Afianzar el trono" if h.rival<0 else "Sucesión disputada"
	councillors(r,t)
	if not legacy:
		var office:="Coronación" if s.capital==i else "Nombramiento"
		record(r,t,"%s de %s · %s"%[office,name_of(t,id),reason])
		if h.rival>=0:
			record(r,t,name_of(t,h.rival)+" reclama el trono")
			h.stability=maxi(0,h.stability-14)
		h.memory=old if direct else -1

func found(r,t):
	var h:=_house(t.number)
	h.law=posmod(t.culture.style+t.culture.group+t.number,LAWS.size())
	h.lord=r.seats[t.number].capital
	houses.append(h)
	if r.seats[t.number].leader>=0: install(r,t,-1,"fundación",true)

func birth(r,t,p):
	if not active or t.number>=houses.size(): return
	var id:int=r.seats[t.number].leader
	if id<0 or id not in [p.mother,p.father]: return
	var h:Dictionary=houses[t.number]
	_identity(t,p.id,h.dynasty,t.number)
	var order:=successors(t,id)
	h.heir=-1 if order.is_empty() else order[0].y
	record(r,t,"Nace %s · %s"%[p.first_name,"hereda en primer lugar" if h.heir==p.id else "línea de sucesión"])

func personality(a:PackedByteArray) -> Array[String]:
	var types:Array[String]=[]
	if a[DIPLOMACY]>=65: types.append("Diplomacia")
	if a[EXPANSION]+a[AMBITION]>=126: types.append("Conquista")
	if a[AGGRESSION]>=68: types.append("Agresión")
	if a[CONTROL]>=70: types.append("Autoritarismo")
	if a[STRATEGY]>=68: types.append("Estrategia")
	if a[AGGRESSION]<40 and a[CAUTION]+a[GIVING]>=82: types.append("Pacifismo")
	if a[HONOUR]+a[FIDELITY]<82 and a[AMBITION]>45: types.append("Oportunismo")
	if a[ADMIN]+a[STRATEGY]<60: types.append("Incompetencia")
	if types.is_empty(): types.append("Moderación")
	return types

func cabinet(r,t) -> PackedByteArray:
	var h:Dictionary=houses[t.number]
	var id:int=r.seats[t.number].leader
	if id<0:
		var vacant:=PackedByteArray()
		vacant.resize(TRAITS.size())
		return vacant
	var a:PackedByteArray=nobles[id].traits.duplicate()
	if t.people[id].age<18 and h.regent>=0 and t.people[h.regent].alive:
		a=nobles[h.regent].traits.duplicate()
	for k in 3:
		var who:int=h.council[k]
		if who<0 or not t.people[who].alive or t.people[who].village!=t.number: continue
		var attribute:int=[DIPLOMACY,STRATEGY,ADMIN][k]
		var v:PackedByteArray=nobles[who].traits
		a[attribute]=clampi((a[attribute]*2+v[attribute]+v[HONOUR]/3-12)/3,0,100)
	return a

func _eligible(t,id:int) -> bool:
	var p=t.people[id]
	return p.alive and p.village==t.number and not p.booked and not p.service.alert and p.partner<0 and not p.due and p.age>=18 and p.age<60

func arrange(net,i:int,j:int) -> bool:
	if net.mode!=net.IDLE or net.road(i,j)<0: return false
	var r=net.realms
	var a=net.towns[i]
	var b=net.towns[j]
	var x:int=r.seats[i].leader
	var y:int=r.seats[j].leader
	if x<0 or y<0 or a.lodge<0 or b.lodge<0 or r.seats[i].capital==r.seats[j].capital: return false
	if not net.migration_room(i,j): return false
	if net.campaign.hostile(r,i,j) or b.family.beds(b)<=b.family.expected(b): return false
	for p in _kin(a,x):
		if not _eligible(a,p.id) or p.service.unit or net._household(a,p).size()!=1: continue
		for id in [y]+_kin(b,y).map(func(q):return q.id):
			var q=b.people[id]
			if not _eligible(b,id) or p.female==q.female or a.family.related(a,p.id,id): continue
			if absi(p.age-q.age)>19: continue
			_identity(a,p.id,houses[i].dynasty,i)
			_identity(b,id,houses[j].dynasty,j)
			nobles[p.id].dynasty=houses[i].dynasty
			nobles[id].dynasty=houses[j].dynasty
			promise=Vector2i(p.id,id)
			b.promised=id
			var party:Array[int]=[p.id]
			net._plan(net.MOVE,i,j,party)
			record(r,a,"Boda pactada · %s viaja a %s"%[p.first_name,r.place_name(j)])
			return true
	return false

func finish_marriage(net,arrived:bool):
	if promise.x<0: return
	var i:int=net.origin
	var j:int=net.dest
	var t=net.towns[j]
	var r=net.realms
	var p=t.people[promise.x]
	var q=t.people[promise.y]
	t.promised=-1
	promise=Vector2i(-1,-1)
	if not arrived or not p.alive or p.partner>=0 or not _eligible(t,q.id) or net.campaign.hostile(r,i,j):
		record(r,t,"Se cancela la boda de "+p.first_name)
		return
	t.family._pair(t,p,q)
	var key:Vector2i=r.pair(i,j)
	r._change(key,t.family.clock,22,"boda")
	r.ties[key].contact=t.family.clock
	accords[key]={"kind":WEDDING,"until":0,"payer":i,"couple":Vector2i(p.id,q.id)}
	var text:="Boda de %s y %s · lazos con "%[p.first_name,q.first_name]
	record(r,t,text+r.place_name(i))
	record(r,net.towns[i],text+r.place_name(j),false)

func capture() -> Dictionary:
	return {"version":1,"houses":houses.duplicate(true),"nobles":nobles.duplicate(true),
		"accords":accords.duplicate(true),"claims":claims.duplicate(true),"promise":promise}

func _pair(k,n:int) -> bool:
	return k is Vector2i and k.x>=0 and k.y>k.x and k.y<n

func restore(data,net,r) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	for key in ["nobles","accords","claims"]:
		if not data.get(key) is Dictionary: return false
	var n:int=r.seats.size()
	if not data.get("houses") is Array or data.houses.size()!=n: return false
	var people=net.towns[0].people
	var count:int=people.size()
	for id in data.nobles:
		var entry=data.nobles[id]
		if not id is int or id<0 or id>=count or not entry is Dictionary: return false
		if not entry.get("traits") is PackedByteArray or entry.traits.size()!=TRAITS.size(): return false
		for v in entry.traits:
			if v>100: return false
		if not entry.get("origin") is int or entry.origin<0 or entry.origin>=n: return false
		if not entry.get("dynasty") is int or not data.nobles.has(entry.dynasty): return false
	for i in n:
		var h=data.houses[i]
		if not h is Dictionary: return false
		var defaults:=_house(i)
		for k in defaults:
			if typeof(h.get(k))!=typeof(defaults[k]): return false
		if h.seat!=i or h.law<0 or h.law>=LAWS.size() or h.goal<0 or h.goal>=GOALS.size(): return false
		if h.lord<0 or h.lord>=n or h.council.size()!=3: return false
		for k in ["power","support","wealth","land","paid","wins","losses","strain"]:
			if h[k]<0: return false
		for key in ["legitimacy","prestige","stability","approval","authority","influence","tax"]:
			if h[key]<0 or h[key]>100: return false
		for who in h.council+[h.regent,h.heir,h.rival,h.memory]:
			if not who is int or who< -1 or who>=count: return false
		for who in h.council+[h.regent,h.dynasty,r.seats[i].leader]:
			if who>=0 and not data.nobles.has(who): return false
		for row in h.reigns:
			if not row is Dictionary: return false
			for k in ["id","start","end","dynasty","prestige","legitimacy"]:
				if not row.get(k) is int: return false
			if not data.nobles.has(row.id) or not data.nobles.has(row.dynasty): return false
			if row.end>net.towns[i].family.clock: return false
			if row.start<0 or row.start>net.towns[i].family.clock or (row.end!=-1 and row.end<row.start): return false
		for row in h.log:
			if not row is Array or row.size()!=3 or not row[0] is int or not row[1] is int or not row[2] is String: return false
			if row[1]< -1 or row[1]>=count or row[0]<0 or row[0]>net.towns[i].family.clock: return false
	for k in data.accords:
		var pact=data.accords[k]
		if not _pair(k,n) or not pact is Dictionary or not pact.get("kind") is String: return false
		if pact.kind not in [MILITARY,SHIELD,SAFE,MARKET,PROTECT,TAX,WEDDING]: return false
		if not pact.get("until") is int or not pact.get("payer") is int or pact.payer not in [k.x,k.y]: return false
		if pact.kind==WEDDING:
			if not pact.get("couple") is Vector2i or not data.nobles.has(pact.couple.x) or not data.nobles.has(pact.couple.y): return false
	for k in data.claims:
		if not k is Vector2i or mini(k.x,k.y)<0 or maxi(k.x,k.y)>=n or not data.claims[k] is String: return false
	if not data.get("promise") is Vector2i: return false
	promise=data.promise
	if promise!=Vector2i(-1,-1):
		if net.mode!=net.MOVE or net.dest<0 or net.dest>=n or not data.nobles.has(promise.x) or promise.x==promise.y or promise.x not in net.party or not data.nobles.has(promise.y): return false
		net.towns[net.dest].promised=promise.y
	houses=data.houses.duplicate(true)
	nobles=data.nobles.duplicate(true)
	claims=data.claims.duplicate(true)
	accords=data.accords.duplicate(true)
	for i in n: net.towns[i].priority=houses[i].goal
	active=true
	return true
