extends RefCounted

# A war is a history of explicit hostile pairs. Membership alone never
# authorises a strike, including against a partner of another belligerent.
const Realms=preload("res://simulation/realms.gd")
const Town=Realms.Town
const YEAR=Realms.YEAR
var wars:Dictionary={}
var archive:Array=[]
var enemies:Dictionary={}
var treaties:Dictionary={}
var occupations:Dictionary={}
# A rebel commands its own banner while the old crown contests its oath.
# Each record names the former crown, declaration clock and associated war.
var rebellions:Dictionary={}
var serial:=0
# Transient transitions are consumed by the HUD. Loading a war never
# replays its declaration. Only the authoritative pair table persists.
var transitions:Dictionary={}
var diplomacy_revision:=0
var chronicle:Array=[]
var fronts:Array=[]
var deployed:Dictionary={}
var _belligerents:Dictionary={}

func _update_belligerents():
	_belligerents.clear()
	for pair:Vector2i in enemies:
		_belligerents[pair.x]=true
		_belligerents[pair.y]=true

func _realign(net,group:Array):
	for i in group:
		var cap:int=net.realms.seats[i].capital
		for p in net.towns[i].living:
			if p.service.unit: p.service.army=cap
		if occupations.has(i) and occupations[i][1]!=cap: occupations.erase(i)
		net.strategy.counters.erase(i)
	net.territory._politics(net)

func _release_oaths(net,group:Array):
	for f in fronts.duplicate():
		if f.phase==net.strategy.RETURN: continue
		if f.origin in group or f.dest in group:
			net.strategy.withdraw(net,f,"Cambio de bandera")
		else:
			net.strategy.recall_relief(net,f,group)

func uprisings(net,candidates:Array):
	var r=net.realms
	var clock:=_now(net)
	for i:int in candidates:
		var cap:int=r.seats[i].capital
		if cap==i or rebellions.has(cap): continue
		var home=net.towns[i]
		var court=net.towns[cap]
		if home.lodge<0 or court.lodge<0 or not net.strategy.siege(i).is_empty(): continue
		var available:int=net.campaign.recruits(home,net.strategy._food(home)).size()
		if net.road(i,cap)<0 or available<3:
			if net.campaign.loyalty(i)==0 and not at_war(cap) and net.strategy._ready(court).size()==0:
				var peaceful:Array=r.branch(i)
				_release_oaths(net,peaceful)
				net.campaign._breakaway(r,i,clock)
				if r.court.active:
					r.court.record(r,home,"Independencia de "+Realms.place_name(cap),false)
					r.court.record(r,court,Realms.place_name(i)+" recupera su independencia",false)
				_realign(net,peaceful)
				net.note(r.history[-1])
			continue
		var partners:=[]
		var branch:Array=r.branch(i)
		var force:=available
		for j:int in candidates:
			if j==i or r.seats[j].capital!=cap or j in branch or i in r.branch(j): continue
			var other=net.towns[j]
			if net.road(j,cap)<0 or other.lodge<0: continue
			var allies:int=mini(net.strategy._ready(other).size(),net.strategy._food(other))
			if allies>=3:
				force+=allies
				partners.append(j)
		var guard:int=net.strategy._ready(court).size()
		if force<(guard*.55 if at_war(cap) else guard*.8) and net.campaign.loyalty(i)>5: continue
		var key:Vector2i=r.pair(i,cap)
		var civil:=0
		for rebel in rebellions:
			if rebellions[rebel][0]==cap:
				civil=rebellions[rebel][2]
				partners.append(rebel)
		_release_oaths(net,branch)
		r.pledge(i,i)
		net.campaign.autonomy[i]=0
		_realign(net,branch)
		treaties.erase(key)
		r._change(key,clock,-65-r.ties[key].score,"ruptura del juramento")
		if r.court.active: r.court.accords.erase(key)
		var cause:="Independencia de "+Realms.place_name(i)
		if r.court.active and r.court.houses[cap].rival>=0:
			cause="Sucesión · apoya a "+r.court.name_of(court,r.court.houses[cap].rival)
		civil=declare(net,i,cap,cause,civil)
		var war:Dictionary=wars[civil]
		war.name="Guerra civil de "+Realms.place_name(cap)
		rebellions[i]=[cap,clock,civil]
		net.campaign.revolts+=1
		if r.court.active: net.strategy.mobilize(net,i,cap,maxi(2,available-1))
		for ally in partners:
			var k:Vector2i=r.pair(i,ally)
			if not enemies.has(k): r._change(k,clock,48-r.ties[k].score,"pacto rebelde")
		_event(net,war,"Se alza la casa "+Realms.place_name(i))
		net.note(war.name)

func _now(net) -> int:
	return net.towns[0].family.clock

func _event(net,w:Dictionary,msg:String):
	var date:=_now(net)
	net.realms.record(date,msg.left(108))
	chronicle.append([date,w.get("id",0),msg])
	if not w.is_empty():
		w.news=msg
		net.realms.court.war_event(net,w,msg)

func at_war(a:int) -> bool:
	return _belligerents.has(a)

func relation(net,a:int,b:int) -> String:
	var r=net.realms
	a=r.seats[a].capital
	b=r.seats[b].capital
	if a==b: return "Mismo reino"
	var k:Vector2i=r.pair(a,b)
	if enemies.has(k): return "Guerra activa"
	if r.court.accords.has(k): return r.court.pact_name(k)
	var score:int=r.ties[k].score
	if score>=Realms.ALLY: return "Alianza"
	if treaties.get(k,0)>_now(net):
		return "Tregua" if treaties[k]-_now(net)>5*YEAR else "Tratado de paz"
	if score>=28: return "Pacto defensivo"
	if score>=10: return "Amistad"
	if score<=-35: return "Hostilidad"
	return "Rivalidad" if score<=Realms.RIVAL else "Neutralidad"

func members(w:Dictionary) -> Array:
	var current:=[]
	for k:Vector2i in w.pairs:
		if k.x not in current: current.append(k.x)
		if k.y not in current: current.append(k.y)
	return current

func declare(net,a:int,b:int,reason:String,id:=0) -> int:
	var r=net.realms
	if a==b or r.seats[a].capital!=a or r.seats[b].capital!=b: return 0
	var key:Vector2i=r.pair(a,b)
	if enemies.has(key) or treaties.get(key,0)>_now(net) or r.ties[key].score>=28 or r.court.protected(key): return 0
	if id==0:
		serial+=1
		id=serial
		wars[id]={"id":id,"name":"Guerra de "+Realms.place_name(a)+" y "+Realms.place_name(b),
			"start":_now(net),"end":-1,"initiator":a,"objective":reason,"pairs":[],"participants":[],
			"captures":[],"losses":{},"civil":0,"battles":0,"damage":0,"mustered":0,
			"fatigue":{},"news":"","result":"","attacks":{}}
		net.campaign.wars+=1
		net.note(wars[id].name)
	if not wars.has(id) or (not wars[id].pairs.is_empty() and a not in members(wars[id]) and b not in members(wars[id])): return 0
	var w:Dictionary=wars[id]
	for i in [a,b]:
		if i not in w.participants:
			w.participants.append(i)
			w.losses[i]=0
			w.fatigue[i]=0
	if r.court.accords.has(key): r.court.cancel(net,key,a)
	w.pairs.append(key)
	w.attacks[key]=a
	enemies[key]=id
	_update_belligerents()
	r.enemies=enemies
	diplomacy_revision+=1
	transitions[key]=true
	treaties.erase(key)
	r._change(key,_now(net),-55-r.ties[key].score,"guerra")
	_event(net,w,"%s declara la guerra a %s · %s"%[Realms.place_name(a),Realms.place_name(b),reason])
	return id

func peace(net,a:int,b:int,reason:="Acuerdo bilateral"):
	var r=net.realms
	var k:Vector2i=r.pair(a,b)
	if not enemies.has(k): return
	var w:Dictionary=wars[enemies[k]]
	# Withdraw before archiving so casualties and projectiles settle exactly once.
	for f in fronts.duplicate():
		if f.pair==k: net.strategy.withdraw(net,f,reason)
	for i in [a,b]:
		net.strategy.counters.erase(i)
		if not rebellions.has(i) or rebellions[i][0] not in [a,b]: continue
		rebellions.erase(i)
		if r.seats[i].capital==i:
			net.campaign.truce[i]=_now(net)+3*YEAR
			_event(net,w,Realms.place_name(i)+" afianza su independencia")
	net.territory.ceasefire(k)
	w.pairs.erase(k)
	w.attacks.erase(k)
	enemies.erase(k)
	diplomacy_revision+=1
	transitions[k]=false
	_update_belligerents()
	treaties[k]=_now(net)+8*YEAR
	r._change(k,_now(net),-r.ties[k].score,"paz")
	r.ties[k].contact=_now(net)
	_event(net,w,"Paz · %s y %s · %s"%[Realms.place_name(a),Realms.place_name(b),reason])
	if w.pairs.is_empty():
		w.end=_now(net)
		w.result=reason
		wars.erase(w.id)
		archive.append(w)
		net.campaign.last_result=("%s · %s"%[w.name,reason]).left(99)
		net.note(net.campaign.last_result)

func settle(net,id:int,who:=-1,reason:="Paz colectiva"):
	if not wars.has(id): return
	for k:Vector2i in wars[id].pairs.duplicate():
		if who in [-1,k.x,k.y]: peace(net,k.x,k.y,reason)

func transfer(net,w:Dictionary,b:int,winner:int):
	var r=net.realms
	var t=net.towns[b]
	var loser:int=r.seats[b].capital
	var clock:=_now(net)
	if winner==loser or r.seats[winner].capital!=winner: return
	var group:Array=r.branch(b)
	var throne:bool=rebellions.has(winner) and rebellions[winner][0]==b
	var subdued:bool=rebellions.has(b) and rebellions[b][0]==winner
	if throne and r.court.active:
		var h:Dictionary=r.court.houses[b]
		var rival:int=h.rival
		if rival>=0 and t.people[rival].alive and t.people[rival].village==b:
			var old:int=r.seats[b].leader
			h.rival=-1
			r.seats[b].leader=rival
			r.seats[b].since=clock
			r.court.install(r,t,old,"victoria de los partidarios")
			r.court.victory(net,winner,loser)
			_event(net,w,"Los rebeldes coronan a "+r.court.name_of(t,rival))
			settle(net,w.id,-1,"Nuevo soberano")
			return
	# Settle old flags first. When a capital falls its subordinate houses
	# retain their oaths to it, under the new sovereign.
	_release_oaths(net,group)
	r.pledge(b,winner)
	net.campaign.autonomy[b]=58 if not subdued else 54
	net.campaign.truce[b]=clock+3*YEAR
	net.campaign.conquests+=1
	r.court.victory(net,winner,loser)
	occupations[b]=[loser,winner,clock]
	_realign(net,group)
	var count:=0
	for p in t.living:
		if p.service.unit:
			p.service.morale=clampi(p.service.morale-12,25,60)
			count+=1
	t.guard.unrest=mini(100,t.guard.unrest+18)
	w.captures.append([clock,b,loser,winner])
	_event(net,w,"%s somete a la casa %s · %d tropas"%[Realms.place_name(winner),Realms.place_name(b),count])
	if throne: _event(net,w,Realms.place_name(winner)+" gana la corona")
	if loser==b:
		for k:Vector2i in enemies.keys():
			if b in [k.x,k.y]:
				peace(net,k.x,k.y,"Cambio de dinastía" if throne else ("Rebelión sofocada" if subdued else "Rendición total"))
	elif w.fatigue.get(winner,0)>=75:
		peace(net,loser,winner,"Objetivo territorial alcanzado")
	r.sync(net.towns)
