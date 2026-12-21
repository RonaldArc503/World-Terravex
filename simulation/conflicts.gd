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
var serial:=0
var chronicle:Array=[]
var fronts:Array=[]
var deployed:Dictionary={}

func _now(net) -> int:
	return net.towns[0].family.clock

func _event(net,w:Dictionary,msg:String):
	var date:=_now(net)
	net.realms.record(date,msg.left(108))
	chronicle.append([date,w.get("id",0),msg])
	if not w.is_empty(): w.news=msg

func at_war(a:int) -> bool:
	for k:Vector2i in enemies:
		if a==k.x or a==k.y: return true
	return false

func relation(net,a:int,b:int) -> String:
	var r=net.realms
	a=r.seats[a].capital
	b=r.seats[b].capital
	if a==b: return "Mismo reino"
	var k:Vector2i=r.pair(a,b)
	if enemies.has(k): return "Guerra activa"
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
	if enemies.has(key) or treaties.get(key,0)>_now(net) or r.ties[key].score>=28: return 0
	if id==0:
		serial+=1
		id=serial
		wars[id]={"id":id,"name":"Guerra de "+Realms.place_name(a)+" y "+Realms.place_name(b),
			"start":_now(net),"end":-1,"objective":reason,"pairs":[],"participants":[],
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
	w.pairs.append(key)
	w.attacks[key]=a
	enemies[key]=id
	r.enemies=enemies
	treaties.erase(key)
	r._change(key,_now(net),-55-r.ties[key].score,"guerra")
	_event(net,w,"%s contra %s · %s"%[Realms.place_name(a),Realms.place_name(b),reason])
	return id

func peace(net,a:int,b:int,reason:="Acuerdo bilateral"):
	var r=net.realms
	var k:Vector2i=r.pair(a,b)
	if not enemies.has(k): return
	var w:Dictionary=wars[enemies[k]]
	# Withdraw before archiving so casualties and projectiles settle exactly once.
	for f in fronts.duplicate():
		if f.pair==k: net.strategy.withdraw(net,f,reason)
	w.pairs.erase(k)
	w.attacks.erase(k)
	enemies.erase(k)
	treaties[k]=_now(net)+8*YEAR
	r._change(k,_now(net),-r.ties[k].score,"paz")
	r.ties[k].contact=_now(net)
	_event(net,w,"%s y %s · %s"%[Realms.place_name(a),Realms.place_name(b),reason])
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
	var successor:=-1
	if loser==b:
		for i in r.seats.size():
			if i==b or r.seats[i].capital!=b: continue
			if successor<0 or net.towns[i].living.size()>net.towns[successor].living.size(): successor=i
		if successor>=0:
			for seat in r.seats:
				if seat.capital==b: seat.capital=successor
			_event(net,w,"La corte de %s se traslada a %s"%[Realms.place_name(b),Realms.place_name(successor)])
	# Settle losses against the original flags before changing uniforms.
	for f in fronts.duplicate():
		if f.origin==b or f.dest==b: net.strategy.withdraw(net,f,"Cambio de bandera")
	r.seats[b].capital=winner
	# The settlement and its entire ledger retain their permanent IDs.
	r.seats[b].since=clock
	net.campaign.autonomy[b]=36
	net.campaign.truce[b]=clock+3*YEAR
	net.campaign.conquests+=1
	occupations[b]=[loser,winner,clock]
	var count:=0
	for village in net.towns:
		if village.number>=r.seats.size(): continue
		for p in village.living:
			if not p.service.unit: continue
			p.service.army=r.seats[village.number].capital
			if village==t:
				p.service.morale=clampi(p.service.morale-12,25,60)
				count+=1
	t.guard.unrest=mini(100,t.guard.unrest+18)
	w.captures.append([clock,b,loser,winner])
	_event(net,w,"%s ocupa %s · tropas incorporadas %d"%[Realms.place_name(winner),Realms.place_name(b),count])
	net.territory._politics(net)
	if loser==b:
		if successor<0: _event(net,w,"Desaparece el reino de "+Realms.place_name(b))
		for k:Vector2i in enemies.keys():
			if b not in [k.x,k.y]: continue
			var other:=k.y if k.x==b else k.x
			var original:int=enemies[k]
			if successor>=0:
				declare(net,successor,other,"Continuidad de la corona",original)
			peace(net,k.x,k.y,"Rendición total" if successor<0 else "Caída de la capital")
	elif w.fatigue.get(winner,0)>=75:
		peace(net,loser,winner,"Objetivo territorial alcanzado")
	r.sync(net.towns)
