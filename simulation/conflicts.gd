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
var victory_notice:=""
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
		if occupations.has(i) and occupations[i][1]!=cap and not pending_annexations.has(i): occupations.erase(i)
		net.strategy.counters.erase(i)
	net.territory._politics(net)

func _release_oaths(net,group:Array):
	for f in fronts.duplicate():
		if f.phase==net.strategy.RETURN: continue
		if f.origin in group or f.dest in group:
			net.strategy.withdraw(net,f,"Cambio de bandera")
		else:
			net.strategy.recall_relief(net,f,group)

# A rebellious chief leads one new kingdom. Joining villages sever only
# their own oath, so a loyal descendant is never carried along by a parent.
func _rebel_group(net,candidates:Array,cap:int,first:int) -> Array[int]:
	var group:Array[int]=[first]
	var residents:int=net.towns[first].living.size()
	var cursor:=0
	while cursor<group.size():
		var t:Town=net.towns[group[cursor]]
		cursor+=1
		for j:int in candidates:
			if j in group or net.realms.crown_of(j)!=cap: continue
			var other:Town=net.towns[j]
			if t.site.store.distance_squared_to(other.site.store)>Rules.REBEL_RADIUS*Rules.REBEL_RADIUS: continue
			if residents+other.living.size()>Rules.HUMAN_LIMIT: continue
			group.append(j)
			residents+=other.living.size()
	return group

func _renounce(net,i:int,clock:int):
	var r=net.realms
	for j in r.seats.size():
		if j==i: continue
		var key:Vector2i=r.pair(i,j)
		r.court.accords.erase(key)
		treaties.erase(key)
		if r.ties[key].score>=r.ALLY: r._change(key,clock,-r.ties[key].score,"independencia")
	occupations.erase(i)
	net.sovereignty.detach(net,i)

func uprisings(net,candidates:Array):
	if candidates.is_empty() or net.mode==net.WAR: return
	var r=net.realms
	var clock:=_now(net)
	var eligible:Array[int]=[]
	for i:int in candidates:
		if i<0 or i>=r.seats.size() or r.crown_of(i)==i or rebellions.has(r.crown_of(i)): continue
		if net.campaign.loyalty(i)>=Rules.REBEL_BELOW or clock<net.campaign.truce[i]: continue
		if pending_annexations.has(i) or not net.strategy.siege(i).is_empty(): continue
		var head:int=r.chief(i)
		if head<0 or not r.Offices.available(net.towns[i],net.towns[i].people[head]): continue
		eligible.append(i)
	var started:={}
	for first:int in eligible:
		var cap:int=r.crown_of(first)
		if cap==first or started.has(cap) or rebellions.has(cap): continue
		var group:=_rebel_group(net,eligible,cap,first)
		var chief:int=r.chief(first)
		_release_oaths(net,group)
		for i in group:
			var head:int=r.chief(i)
			_renounce(net,i,clock)
			if i==first:
				# The local chief takes the crown and must pick a replacement.
				r.seats[i].leader=-1
				r.coronate(i,chief)
				net.campaign.autonomy[i]=0
			else:
				r.chiefs[i]=head
				r.pledge(i,first)
				net.campaign.autonomy[i]=100-Rules.REBEL_LOYALTY
			if r.court.active: r.court.houses[i].lord=first
			net.campaign.truce[i]=0
		_realign(net,group)
		net.refresh_loyalty()
		net.heraldry.reborn(net,first)
		var cause:="Independencia de "+Realms.place_name(first)
		var civil:=declare(net,first,cap,cause,0,true,false)
		var war:Dictionary=wars[civil]
		war.name="Guerra civil de "+Realms.place_name(cap)
		rebellions[first]=[cap,clock,civil]
		net.heraldry.sync(net)
		started[cap]=true
		net.campaign.revolts+=1
		for i in group:
			var t:Town=net.towns[i]
			t.guard.roster(t,net,true)
			net.strategy.mobilize(net,i,cap,net.strategy._food(t))
			_event(net,war,Realms.place_name(i)+" se alza bajo la corona de "+Realms.place_name(first))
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

func allied(net,a:int,b:int) -> bool:
	var r=net.realms
	if mini(a,b)<0 or maxi(a,b)>=r.seats.size(): return false
	a=r.seats[a].capital
	b=r.seats[b].capital
	if a==b: return false
	var key:Vector2i=r.pair(a,b)
	if enemies.has(key): return false
	if r.ties[key].score>=Realms.ALLY: return true
	net.heraldry.sync(net)
	return net.heraldry.same_alliance(a,b)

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

const Rules=preload("res://simulation/civic_rules.gd")
# Village -> war id. occupations keeps the original sovereign, claimant
# and date for both temporary military control and recent annexations.
var pending_annexations:Dictionary={}

func strength_with_allies(net,a:int,b:int) -> int:
	var r=net.realms
	var total:int=net.census(a).army
	for j in r.seats.size():
		if j in [a,b] or r.crown_of(j)!=j: continue
		if not allied(net,a,j) or allied(net,b,j): continue
		if r.court.active and r.court.houses[j].prestige<Rules.PRESTIGE_JOIN: continue
		total+=net.census(j).army
	return total

func can_conquer(net,a:int,b:int) -> bool:
	var r=net.realms
	if not r.court.active or a==b or mini(a,b)<0 or maxi(a,b)>=r.seats.size(): return false
	if r.crown_of(a)!=a or r.crown_of(b)!=b or r.king(a)<0: return false
	if pending_annexations.has(a) or pending_annexations.has(b): return false
	if not net.inhabited(a,true) or not net.inhabited(b,true): return false
	var k:Vector2i=r.pair(a,b)
	if enemies.has(k) or treaties.get(k,0)>_now(net) or r.court.protected(k): return false
	if r.ties[k].score>Rules.BAD_OPINION or r.court.houses[a].prestige<Rules.PRESTIGE_WAR: return false
	var force:=strength_with_allies(net,a,b)
	return force>0 and force>=strength_with_allies(net,b,a) and net.strategy.reachable(net,a,b)

func restore_occupations(net,saved) -> bool:
	if not saved is Dictionary: return false
	for i in saved:
		if not i is int or not occupations.has(i) or not saved[i] is int or not wars.has(saved[i]): return false
		var row:Array=occupations[i]
		if row[0]!=net.realms.crown_of(i) or row[1]!=net.realms.crown_of(row[1]): return false
		if enemies.get(net.realms.pair(row[0],row[1]))!=saved[i]: return false
	pending_annexations=saved.duplicate()
	return true

func _lift(i:int):
	pending_annexations.erase(i)
	occupations.erase(i)

func review(net):
	var r=net.realms
	var now:=_now(net)
	for i in pending_annexations.keys():
		var id:int=pending_annexations[i]
		if not wars.has(id) or not occupations.has(i) or net.towns[i].living.is_empty():
			_lift(i)
			continue
		var row:Array=occupations[i]
		if r.crown_of(i)!=row[0] or r.crown_of(row[1])!=row[1] or enemies.get(r.pair(row[0],row[1]))!=id:
			_lift(i)
			continue
		if net.growth_room(row[1])>=net.towns[i].living.size():
			transfer(net,wars[id],i,row[1])
	if now%Rules.MONTH!=0: return
	for w in wars.values():
		if not wars.has(w.id): continue
		var casualties:=0
		for loss in w.losses.values(): casualties+=loss
		var advance:=Vector2i(casualties,w.captures.size())
		if w.get("progress",Vector2i.ZERO)!=advance:
			w.progress=advance
			w.progress_at=now
		if w.id in pending_annexations.values(): continue
		var stalled:bool=now-w.get("progress_at",w.start)>=Rules.STALEMATE_YEARS*YEAR
		for k:Vector2i in w.pairs.duplicate():
			var weary:=mini(w.losses[k.x],w.losses[k.y])>=Rules.MUTUAL_LOSSES
			if stalled or weary:
				peace(net,k.x,k.y,"Bajas en ambos bandos" if weary else "Guerra estancada",true)

func declare(net,a:int,b:int,reason:String,id:=0,forced:=false,call_defense:=true) -> int:
	var r=net.realms
	if a==b or r.seats[a].capital!=a or r.seats[b].capital!=b: return 0
	var key:Vector2i=r.pair(a,b)
	if enemies.has(key): return 0
	if not forced and (treaties.get(key,0)>_now(net) or r.ties[key].score>=28 or r.court.protected(key)): return 0
	var opening:=id==0
	if not forced:
		if opening and not can_conquer(net,a,b): return 0
		if not opening and (not r.court.active or r.court.houses[a].prestige<Rules.PRESTIGE_JOIN): return 0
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
	if opening and call_defense:
		if forced:
			w.target=b
			w.name=Realms.place_name(a)+" → "+Realms.place_name(b)
		var help:=false
		for i in r.seats.size():
			if i in [a,b] or r.seats[i].capital!=i: continue
			if not _defense_pact(r,i,b) and not allied(net,i,b): continue
			if not forced and r.court.active and r.court.houses[i].prestige<Rules.PRESTIGE_JOIN: continue
			if not forced and allied(net,i,a): continue
			var hostile:Vector2i=r.pair(i,a)
			if enemies.has(hostile):
				help=true
				net.strategy.dispatch(net,i,a)
				continue
			if declare(net,i,a,"Auxilio a "+Realms.place_name(b),id,true,false):
				w.defended=b
				help=true
				net.strategy.dispatch(net,i,a)
		if forced: net.strategy.campaign_orders(net,true)
		elif help: net.strategy.dispatch(net,b,a)
	return id

func _defense_pact(r,i:int,b:int) -> bool:
	var k:Vector2i=r.pair(i,b)
	if enemies.has(k): return false
	var kind:String=r.court.pact_name(k)
	if kind==r.court.PROTECT: return r.court.accords[k].payer==b
	return kind in [r.court.MILITARY,r.court.SHIELD] or r.ties[k].score>=Realms.ALLY

func partners(r,a:int,b:int) -> bool:
	for w in wars.values():
		if not w.has("defended") or w.initiator in [a,b]: continue
		var left:Vector2i=r.pair(a,w.initiator)
		var right:Vector2i=r.pair(b,w.initiator)
		if w.attacks.has(left) and w.attacks.has(right) and (w.defended==a or w.attacks[left]==a) and (w.defended==b or w.attacks[right]==b): return true
	return false

func victory(net,w:Dictionary,who:int,why:String):
	if w.has("winner") or who not in [w.initiator,w.target]: return
	var loser:int=w.target if who==w.initiator else w.initiator
	if net.realms.seats[loser].capital!=who: return
	w.winner=who
	settle(net,w.id,-1,"Vence "+Realms.place_name(who)+" · "+why)
	victory_notice=net.campaign.last_result

func peace(net,a:int,b:int,reason:="Acuerdo bilateral",by_player:=false):
	var r=net.realms
	var k:Vector2i=r.pair(a,b)
	if not enemies.has(k): return
	var w:Dictionary=wars[enemies[k]]
	if not by_player and w.id in pending_annexations.values() and not w.has("winner"): return
	if w.has("target") and not w.has("winner") and not w.has("merged"):
		if not by_player and r.crown_of(a)==a and r.crown_of(b)==b: return
		# Manual peace and extinction by a third party both end the duel
		# without a winner. Preserve independently engaged allies.
		if r.pair(w.initiator,w.target)==k:
			w.erase("target")
			w.erase("defended")
	# Withdraw before archiving so casualties and projectiles settle exactly once.
	for f in fronts.duplicate():
		if f.pair==k: net.strategy.withdraw(net,f,reason)
	for i in net.strategy.counters.keys():
		var target:int=net.strategy.counters[i][0]
		if r.pair(r.seats[i].capital,r.seats[target].capital)==k: net.strategy.counters.erase(i)
	for i in [a,b]:
		if not rebellions.has(i) or rebellions[i][0] not in [a,b]: continue
		rebellions.erase(i)
		if r.seats[i].capital==i:
			net.campaign.truce[i]=_now(net)+3*YEAR
			_event(net,w,Realms.place_name(i)+" afianza su independencia")
	net.territory.ceasefire(k)
	w.pairs.erase(k)
	w.attacks.erase(k)
	enemies.erase(k)
	net.strategy.normalize_orders(net)
	diplomacy_revision+=1
	transitions[k]=false
	_update_belligerents()
	treaties[k]=_now(net)+Rules.PEACE_YEARS*YEAR
	for i in pending_annexations.keys():
		if not occupations.has(i) or r.pair(occupations[i][0],occupations[i][1])==k: _lift(i)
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
	var t:Town=net.towns[b]
	var loser:int=r.crown_of(b)
	var clock:=_now(net)
	if winner==loser or r.crown_of(winner)!=winner or not wars.has(w.id): return
	if enemies.get(r.pair(winner,loser))!=w.id: return
	var group:=[b]
	_release_oaths(net,group)
	if net.growth_room(winner)<t.living.size():
		if not pending_annexations.has(b):
			occupations[b]=[loser,winner,clock]
			pending_annexations[b]=w.id
			_event(net,w,Realms.place_name(b)+" ocupada · sin plazas para la anexión")
		return
	var raze:bool=Rules.RAZE_FOREIGN and r.species(winner)!=r.species(b)
	pending_annexations.erase(b)
	# A capital is a location, not a claim on every other village.
	var next:=-1
	var head:int=r.chief(b)
	if loser==b:
		next=net.sovereignty.successor(net,b)
		if next>=0: net.sovereignty.relocate(net,b,next)
	else:
		net.sovereignty.detach(net,b)
	if head>=0 and t.people[head].village==b and t.people[head].alive: r.chiefs[b]=head
	if not r.pledge(b,winner): return
	net.campaign.autonomy[b]=100-Rules.CONQUEST_LOYALTY
	net.campaign.truce[b]=clock+Rules.CONQUEST_GRACE*YEAR
	net.campaign.conquests+=1
	r.court.victory(net,winner,next if next>=0 else loser)
	occupations[b]=[loser,winner,clock]
	_realign(net,group)
	if raze:
		for site in t.damage.targets(t,true,true):
			if site.x!=t.Damage.BRIDGE: t.damage.level(t,site)
		_event(net,w,"La aldea de "+Realms.place_name(b)+" queda en ruinas")
	t.guard.enforce(t,net,true)
	var count:=0
	for p in t.living:
		if p.service.unit:
			p.service.morale=clampi(p.service.morale-12,25,60)
			count+=1
	t.guard.unrest=mini(100,t.guard.unrest+18)
	w.captures.append([clock,b,loser,winner])
	_event(net,w,"%s conquista %s · %d tropas"%[Realms.place_name(winner),Realms.place_name(b),count])
	if loser==b and next<0:
		for conflict in wars.values():
			if not conflict.has("target") or b not in [conflict.initiator,conflict.target]: continue
			if winner in [conflict.initiator,conflict.target]:
				victory(net,conflict,winner,"Conquista de "+Realms.place_name(b))
			else:
				# The defeated realm leaves this other war too. The
				# conqueror has no automatic claim against its opponents.
				for k:Vector2i in conflict.pairs.duplicate():
					if b in [k.x,k.y]: peace(net,k.x,k.y,"Extinción de la corona",true)
		for k:Vector2i in enemies.keys():
			if b in [k.x,k.y]: peace(net,k.x,k.y,"Rendición total",true)
		for k:Vector2i in r.court.accords.keys():
			if b in [k.x,k.y]: r.court.accords.erase(k)
	r.sync(net.towns)
	net.refresh_loyalty()

# A third crown took one side. Its successor inherits that front without
# receiving credit for another conquest.
func _succeed(net,w:Dictionary,fallen:int,successor:int):
	var r=net.realms
	var a:int=successor if w.initiator==fallen else w.initiator
	var b:int=successor if w.target==fallen else w.target
	var key:Vector2i=r.pair(a,b)
	var reason:=Realms.place_name(successor)+" hereda el frente de "+Realms.place_name(fallen)
	if enemies.has(key) and enemies[key]!=w.id:
		var merged:Dictionary=wars[enemies[key]]
		if not merged.has("target"):
			merged.initiator=merged.attacks[key]
			merged.target=b if merged.initiator==a else a
		w["merged"]=merged.id
		settle(net,w.id,-1,"Frente unido a la guerra #"+str(merged.id))
		_event(net,merged,reason)
		return
	if not enemies.has(key): declare(net,a,b,reason,w.id,true,false)
	w.initiator=a
	w.target=b
	w.name=Realms.place_name(a)+" → "+Realms.place_name(b)
	w.attacks[key]=a
	if w.has("defended"): w.defended=b
	_event(net,w,reason)
