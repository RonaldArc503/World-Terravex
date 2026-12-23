extends "res://simulation/lineages.gd"

const Rules=preload("res://simulation/civic_rules.gd")

func _has_ally(r,i:int) -> bool:
	for j in r.seats.size():
		if i==j or r.crown_of(j)!=j: continue
		var k:Vector2i=r.pair(i,j)
		if not r.enemies.has(k) and r.ties[k].score>=r.ALLY: return true
	return false

func may_ally(r,i:int,j:int) -> bool:
	if i>=houses.size() or j>=houses.size() or r.enemies.has(r.pair(i,j)): return false
	if r.ties[r.pair(i,j)].score>=r.ALLY: return true
	# A member can invite a new crown without refounding its alliance.
	var left:=_has_ally(r,i)
	var right:=_has_ally(r,j)
	if left and not right: return houses[j].prestige>=Rules.PRESTIGE_JOIN
	if right and not left: return houses[i].prestige>=Rules.PRESTIGE_JOIN
	var minimum:=Rules.PRESTIGE_JOIN if left else Rules.PRESTIGE_CREATE
	return houses[i].prestige>=minimum and houses[j].prestige>=Rules.PRESTIGE_JOIN

func trades(key:Vector2i) -> bool:
	return accords.get(key,{}).get("kind","") in [MARKET,WEDDING,PROTECT]

func protected(key:Vector2i) -> bool:
	return accords.get(key,{}).get("kind","") in [SAFE,SHIELD,MILITARY,PROTECT,TAX,WEDDING]

func pact_name(key:Vector2i) -> String:
	return accords.get(key,{}).get("kind","")

func _pay(net,from:int,to:int,amount:int) -> int:
	var a=net.towns[from]
	var b=net.towns[to]
	if net.road(from,to)<0 or not net.strategy.siege(from).is_empty(): return 0
	var supply:int=a.grain-a.held_grain-maxi(3,a.living.size()/4)
	if supply<=0: return 0
	var paid:=maxi(0,mini(amount,mini(supply,net._space(b,b.GRAIN)-b.imports[b.GRAIN])))
	a.grain-=paid
	b.grain+=paid
	houses[from].paid+=paid
	return paid

func _join(net,i:int,j:int,why:String) -> bool:
	var r=net.realms
	if i==j or r.seats[i].capital!=i or r.seats[j].capital!=j: return false
	if net.towns[i].lodge<0 or net.towns[j].lodge<0 or net.strategy.at_war(i) or net.strategy.at_war(j): return false
	if r.seats[i].leader<0 or r.seats[j].leader<0: return false
	var group:Array=r.branch(i)
	if not r.pledge(i,j): return false
	net.strategy._realign(net,group)
	net.campaign.autonomy[i]=24
	net.campaign.truce[i]=net.towns[i].family.clock+3*YEAR
	houses[i].lord=j
	var k:Vector2i=r.pair(i,j)
	accords.erase(k)
	record(r,net.towns[i],why+" · sirve a "+r.place_name(j))
	record(r,net.towns[j],why+" · recibe a "+r.place_name(i),false)
	return true

# A player-brokered alliance can precede the first road between islands.
# A zero end date keeps it active while the two crowns remain independent.
func standing_alliance(key:Vector2i) -> bool:
	return accords.has(key) and accords[key].kind==MILITARY and accords[key].until==0

func agree(net,i:int,j:int,kind:String,by_player:=false) -> bool:
	var r=net.realms
	if i==j or r.seats[i].capital!=i or r.seats[j].capital!=j: return false
	var key:Vector2i=r.pair(i,j)
	if net.strategy.enemies.has(key) or standing_alliance(key): return false
	if by_player:
		if kind!=MILITARY: return false
	elif kind==pact_name(key) or r.seats[i].leader<0 or r.seats[j].leader<0: return false
	elif kind==MILITARY:
		if not may_ally(r,i,j) or not net.strategy.reachable(net,i,j): return false
	elif net.road(i,j)<0: return false
	if kind==OATH: return _join(net,i,j,OATH)
	if kind==WEDDING: return arrange(net,i,j)
	if kind not in [MILITARY,SHIELD,SAFE,MARKET,PROTECT,TAX]: return false
	if pact_name(key)==WEDDING and not by_player: return false
	var clock:int=net.towns[i].family.clock
	if accords.has(key) and pact_name(key)!=kind: cancel(net,key)
	var target:int=42 if kind==MILITARY else (30 if kind in [SHIELD,PROTECT] else (20 if kind==MARKET else 8))
	r._change(key,clock,maxi(0,target-r.ties[key].score),kind,by_player)
	r.ties[key].contact=clock
	accords[key]={"kind":kind,"until":0 if by_player else clock+(8 if kind==MILITARY else 5)*YEAR,"payer":i}
	for side in [i,j]:
		record(r,net.towns[side],kind+" con "+r.place_name(j if side==i else i),side==i)
		houses[side].next=maxi(houses[side].next,clock+2*YEAR)
	return true

func cancel(net,key:Vector2i,breaker:=-1):
	if not accords.has(key): return
	var r=net.realms
	var kind:=pact_name(key)
	accords.erase(key)
	var clock:int=net.towns[0].family.clock
	if breaker>=0:
		var other:int=key.x if key.y==breaker else key.y
		claims[Vector2i(other,breaker)]="Conflicto comercial" if kind==MARKET else "Tratado incumplido"
		houses[breaker].prestige=maxi(0,houses[breaker].prestige-Rules.PRESTIGE_BREAK)
		r._change(key,clock,-25-r.ties[key].score,"ruptura")
	elif kind in [MILITARY,SHIELD,PROTECT] and r.ties[key].score>=28:
		r._change(key,clock,23-r.ties[key].score,"fin del pacto")
	for side in [key.x,key.y]:
		record(r,net.towns[side],("Ruptura · " if breaker>=0 else "Fin · ")+kind+" con "+r.place_name(key.x if side==key.y else key.y),side==key.x)

func treaties(net):
	var r=net.realms
	var clock:int=net.towns[0].family.clock
	for key:Vector2i in accords.keys():
		var pact:Dictionary=accords[key]
		if pact.kind==WEDDING:
			var p=net.towns[0].people[pact.couple.x]
			if p.partner!=pact.couple.y: cancel(net,key)
			continue
		if r.seats[key.x].capital!=key.x or r.seats[key.y].capital!=key.y or (pact.until<=clock and not standing_alliance(key)):
			cancel(net,key)
			continue
		if pact.kind in [PROTECT,TAX]:
			var to:=key.x if key.y==pact.payer else key.y
			if not _pay(net,pact.payer,to,2):
				r._change(key,clock,-6,"tributo atrasado")
				if r.ties[key].score<0: cancel(net,key,pact.payer)

func start(net):
	active=true
	var first:=houses.size()
	while houses.size()<net.realms.seats.size(): found(net.realms,net.towns[houses.size()])
	for i in range(first,houses.size()): measure(net,i)

func measure(net,i:int):
	var r=net.realms
	var h:Dictionary=houses[i]
	var row:Dictionary=net.census(i)
	var a:=cabinet(r,net.towns[i])
	var quality:=0
	var wealth:=0
	var food:=0
	var land:=0
	var support:=0
	var members:Array=r.branch(i) if row.houses else [i]
	for j in members:
		var t=net.towns[j]
		var loyalty:int=net.campaign.loyalty(j)
		if loyalty>=55 and i!=j: support+=1
		if j<net.territory.sizes.size(): land+=net.territory.sizes[j]
		wealth+=t.stock.x+t.stock.y*2+t.mill.bread+t.port.fish
		food+=maxi(0,t.grain-t.held_grain)+maxi(0,t.pantry-t.held_meals)
		if not net.campaign.willing(r,j): continue
		for id in net.soldiers[j]:
			var p=t.people[id]
			quality+=(60+10*p.service.rank+12*int(p.gear!=0)+p.service.morale/4)*p.service.health/100
	h.wealth=wealth+food
	h.land=land
	h.recognized=support
	h.strain=maxi(0,row.houses*9+land/900-a[ADMIN]/2-5)
	var allies:=0
	h.support=0
	for j in r.seats.size():
		if j==i or r.seats[j].capital!=j: continue
		var score:int=r.ties[r.pair(i,j)].score
		if score>=r.ALLY: allies+=1
		if score>=28 and net.strategy.reachable(net,i,j): h.support+=houses[j].power/2
	var supply:=minf(1.,float(food+1)/maxi(1,row.army))
	h.power=roundi(quality*.01*(.35+.65*supply)*(.50+.003*h.stability+.002*a[LEAD]))
	var civil:=sqrt(float(row.own))*.85+sqrt(float(row.total-row.own))*.55+sqrt(float(wealth+food))*.65
	var seat=net.towns[i]
	var patronage:=4 if seat.mill.active(seat,seat.mill.MANOR) else 0
	var standing:float=patronage+h.stability*.12+h.prestige*.14+mini(10,allies*3)+clampi((h.wins-h.losses)*2,-10,10)
	var scale:float=mini(10,land/550)+mini(12,row.cities*3+row.houses)
	h.influence=clampi(roundi(civil+standing+scale+sqrt(float(h.power))*4.-h.strain*.25),0,100) if row.total else 0

func govern(net,i:int):
	var r=net.realms
	var t=net.towns[i]
	var h:Dictionary=houses[i]
	var a:=cabinet(r,t)
	var cap:int=r.seats[i].capital
	var scarce:bool=r._scarce(t)
	var war:bool=net.strategy.at_war(cap)
	var threat:=false
	for j in houses.size():
		if j==cap or r.seats[j].capital!=j or not net.strategy.reachable(net,i,j): continue
		var key:Vector2i=r.pair(j,cap)
		if houses[j].influence>h.influence+10 and r.ties[key].score<18: threat=true
	var old:int=h.goal
	if old==GOVERN and h.strain>0: h.strain=maxi(0,h.strain-a[ADMIN]/10)
	h.tax=clampi(10+(a[GREED]+a[CONTROL]-a[GIVING]-60)/5,2,34)
	var burden:int=h.tax
	if i!=cap:
		var lord:int=r.lord(i)
		burden=houses[lord].tax
		var levy:=maxi(1,t.living.size()*burden/200)
		var paid:=_pay(net,i,lord,levy)
		if paid>0 and (h.paid==paid or t.family.clock/YEAR%6==0):
			record(r,t,"Tributo a %s · %d de grano"%[r.place_name(lord),paid])
	# The extended court feeds its officers from unreserved grain. Short
	# rations increase unrest without inventing a second resource ledger.
	var shortfall:int=mini(3,h.strain/10)
	for officer in h.council:
		if shortfall==0 or t.grain-t.held_grain<=maxi(3,t.living.size()/4): break
		if officer<0: continue
		var advisor=t.people[officer]
		if advisor.booked or advisor.service.alert or advisor.task in [t.EAT,t.EAT_GRAIN]: continue
		net.strategy._serve(t,advisor)
		shortfall-=1
	var stress:int=shortfall*2+int(scarce)*12+int(war)*6+burden/3+mini(16,h.strain/2)
	h.approval=clampi(h.approval+4+a[GIVING]/22+a[ADMIN]/34-stress,0,100)
	h.authority=clampi((a[CONTROL]+a[LEAD]+h.legitimacy)/3-h.strain/3,0,100)
	h.legitimacy=clampi(h.legitimacy+(1 if h.approval>=48 else -2)+int(a[HONOUR]>=75)-int(h.rival>=0),0,100)
	h.stability=clampi(h.stability+clampi((h.legitimacy+h.approval+h.authority-3*h.stability)/5,-9,7)-int(war)*2-mini(8,h.strain/4),0,100)
	# A peaceful, stable kingdom can reach the thresholds without having
	# to win a war it lacks the prestige to declare.
	if i==cap and not war and h.stability>=Rules.PRESTIGE_STABILITY and r.king(i)>=0:
		h.prestige=mini(100,h.prestige+Rules.PRESTIGE_YEAR)
	if h.rival>=0 and (not t.people[h.rival].alive or t.people[h.rival].village!=i or h.stability>=75 or t.family.clock-r.seats[i].since>8*YEAR):
		h.rival=-1
	if war or threat: h.goal=FORTIFY if a[CAUTION]+a[STRATEGY]>a[AGGRESSION]+a[COURAGE] else RECRUIT
	elif scarce: h.goal=FOOD
	elif t.family.expected(t)>=t.family.beds(t): h.goal=HOUSING
	elif h.strain>0: h.goal=GOVERN
	elif a[EXPANSION]+a[AMBITION]+a[AGGRESSION]>190: h.goal=RECRUIT
	elif a[DIPLOMACY]>68: h.goal=TRADE
	elif a[EXPANSION]>50: h.goal=COLONY if t.port.ready() else EXPLORE
	else: h.goal=WORKS if a[ADMIN]>45 else GOVERN
	t.priority=h.goal
	if h.goal!=old or (not war and h.aim.begins_with("Campaña")):
		h.aim=GOALS[h.goal]
		record(r,t,"Prioridad · "+h.aim,false)
	if i!=cap and h.empire: _collapse(net,i)
	if i!=cap: return
	if h.empire and (h.recognized<1 or h.stability<27 or h.legitimacy<20 or h.land<1200):
		_collapse(net,i)
	elif not h.empire and h.recognized>=2 and h.land>=2400 and h.influence>=62 and h.legitimacy>=55 and h.stability>=55 and a[ADMIN]>=50 and a[AMBITION]+a[EXPANSION]>=112:
		h.empire=true
		h.prestige=mini(100,h.prestige+Rules.PRESTIGE_EMPIRE)
		record(r,t,"Proclamación del imperio · %d casas lo reconocen"%h.recognized)

func _collapse(net,i:int):
	var r=net.realms
	var h:Dictionary=houses[i]
	h.empire=false
	record(r,net.towns[i],"Cae el imperio · se fractura la autoridad")
	if r.seats[i].capital!=i: return
	for j in r.branch(i):
		if j==i or net.campaign.loyalty(j)>45: continue
		net.campaign.autonomy[j]=mini(net.campaign.MAX_AUTONOMY,net.campaign.autonomy[j]+24)
	net.refresh_loyalty()

func discontent(net,i:int) -> int:
	if not active or i>=houses.size(): return 0
	var r=net.realms
	var king:Dictionary=houses[r.seats[i].capital]
	var local:Dictionary=houses[i]
	var a:=cabinet(r,net.towns[i])
	var value:int=(king.tax-12)/3+(55-king.legitimacy)/9+(50-local.approval)/10
	value+=(a[AMBITION]-a[FIDELITY])/14+(king.authority-75)/9+king.strain/4
	if king.rival>=0: value+=Rules.LOYALTY_RIVAL
	return clampi(value,-Rules.COURT_RELIEF,Rules.COURT_DISCONTENT)

func _heritage(net,i:int):
	var r=net.realms
	var h:Dictionary=houses[i]
	if h.memory<0: return
	var id:int=r.seats[i].leader
	if id>=0 and net.towns[i].people[id].age<18: return
	h.memory=-1
	if id<0 or r.seats[i].capital!=i: return
	var t=net.towns[i]
	for parent in [t.people[id].mother,t.people[id].father]:
		if not nobles.has(parent): continue
		var j:int=nobles[parent].origin
		if i==j or r.seats[j].capital!=j or houses[j].dynasty!=nobles[parent].dynasty: continue
		var key:Vector2i=r.pair(i,j)
		var other:Dictionary=houses[j]
		if other.heir<0 and h.law!=2 and other.law!=2 and h.legitimacy>=65 and other.stability>=55 and r.ties[key].score>=r.ALLY:
			if _join(net,j,i,"Unión por herencia"): return
		claims[Vector2i(i,j)]="Reclamación hereditaria"
		record(r,t,"Reclama la herencia de "+r.place_name(j))

func _reason(net,i:int,j:int,a:PackedByteArray) -> String:
	var key:=Vector2i(i,j)
	var r=net.realms
	var h:Dictionary=houses[i]
	if claims.has(key): return claims[key]
	if houses[j].rival>=0: return "Disputa por la sucesión"
	if h.empire or (h.recognized>=1 and a[AMBITION]>75): return "Expansión imperial"
	if r.ties[r.pair(i,j)].score<=-30: return "Rivalidad histórica"
	if r._scarce(net.towns[i]) or h.wealth*2<houses[j].wealth: return "Competencia por recursos"
	if a[AMBITION]>a[EXPANSION] and h.prestige<40: return "Prestigio de la corona"
	return "Ambición territorial"

func _offensive(net,i:int,j:int,a:PackedByteArray) -> float:
	var r=net.realms
	var s=net.strategy
	var t=net.towns[i]
	var k:Vector2i=r.pair(i,j)
	var h:Dictionary=houses[i]
	var target:Dictionary=houses[j]
	if h.prestige<Rules.PRESTIGE_WAR or r.ties[k].score>Rules.BAD_OPINION: return 0.
	if protected(k) or s.treaties.get(k,0)>t.family.clock or not s.reachable(net,i,j): return 0.
	if t.family.clock<maxi(net.campaign.truce[i],net.campaign.truce[j]): return 0.
	if h.stability<25 or h.power<2 or s._food(t)<2 or s.at_war(i) and h.power<10: return 0.
	var relative:float=h.power/maxf(1.,target.power+target.support*(.35+a[STRATEGY]*.009))
	var risk:float=(a[COURAGE]+a[AGGRESSION]-a[CAUTION])*.15
	var gain:float=clampf(relative-1.,-1.,1.5)*(8.+a[STRATEGY]*.18)
	gain+=minf(9.,target.wealth*.07)+minf(6.,target.land/450.)
	var distraction:bool=s.at_war(j) or target.rival>=0
	if distraction: gain+=(110-a[HONOUR]+a[STRATEGY])*.09
	var motive:float=.22*a[AMBITION]+.25*a[EXPANSION]+.32*a[AGGRESSION]+risk
	motive+=gain-.32*r.ties[k].score+.13*(h.influence-target.influence)
	motive+=20. if claims.has(Vector2i(i,j)) else 0.
	var distance:int=s._distance(net,i,j)
	motive-=a[DIPLOMACY]*.18+a[CAUTION]*.17+distance*.08
	motive-=maxi(0,65-h.stability)*.45+int(s.at_war(i))*22
	return clampf(motive-39.,0.,93.)

func decide(net,i:int):
	var r=net.realms
	var s=net.strategy
	var h:Dictionary=houses[i]
	var t=net.towns[i]
	var now:int=t.family.clock
	var id:int=r.seats[i].leader
	if id<0 or t.lodge<0 or now<h.next: return
	var a:=cabinet(r,t)
	var rng:=dice(t,id,now)
	h.next=now+YEAR*(2+a[PATIENCE]/32)
	var cap:int=r.seats[i].capital
	if cap!=i:
		var liege:Dictionary=houses[cap]
		if net.campaign.loyalty(i)<55 and a[AMBITION]>40:
			var granted:bool=cabinet(r,net.towns[cap])[CONTROL]<55
			net.campaign.autonomy[i]=clampi(net.campaign.autonomy[i]+(-12 if granted else 8),0,net.campaign.MAX_AUTONOMY)
			net.refresh_loyalty()
			record(r,t,"Autonomía concedida" if granted else "Petición rechazada · crece el descontento")
		if liege.rival>=0 or net.campaign.loyalty(i)<40:
			for j in houses.size():
				if j==i or r.seats[j].capital!=cap or net.campaign.loyalty(j)>55: continue
				var key:Vector2i=r.pair(i,j)
				if r.ties[key].score<28:
					r._change(key,now,35,"liga de casas")
					record(r,t,"Liga con "+r.place_name(j)+" · presión sobre la corona")
				break
		return
	var target:=-1
	var danger:=-1
	var attack:=0.
	var partner:=-1
	var affinity:=-INF
	for j in houses.size():
		if j==i or r.seats[j].capital!=j or r.seats[j].leader<0: continue
		var other:Dictionary=houses[j]
		var k:Vector2i=r.pair(i,j)
		var score:int=r.ties[k].score
		if s.enemies.has(k):
			var war:Dictionary=s.wars[s.enemies[k]]
			if war.has("target"): continue
			if now-war.start>=Rules.NEGOTIATE_YEARS*YEAR and (h.stability<Rules.PEACE_STABILITY or h.power*2<other.power or war.fatigue[i]>Rules.PEACE_FATIGUE):
				var b:=cabinet(r,net.towns[j])
				if rng.randi_range(0,199)<a[DIPLOMACY]+a[CAUTION]+b[DIPLOMACY]-b[AMBITION]:
					s.peace(net,i,j,"Paz negociada por "+name_of(t,id))
					h.aim="Reconstrucción"
					return
			continue
		if not s.reachable(net,i,j): continue
		if other.influence>h.influence+9 and score<18 and (danger<0 or houses[danger].power<other.power):
			danger=j
		var value:=_offensive(net,i,j,a)
		if value>attack:
			attack=value
			target=j
		if standing_alliance(k): continue
		if protected(k) and a[FIDELITY]+a[HONOUR]<55 and other.power<h.power/2 and a[AMBITION]>68 and rng.randf()<.25:
			cancel(net,k,i)
			return
		if score< -20 or pact_name(k) in [MILITARY,WEDDING]: continue
		var potential:float=score*.55+other.influence*.25+cabinet(r,net.towns[j])[DIPLOMACY]*.12+rng.randf()*12.
		if potential>affinity:
			partner=j
			affinity=potential
	if target>=0 and rng.randf()*100.<attack:
		var why:=_reason(net,i,target,a)
		# The existing order checks army, roads, granaries and defenders.
		s._open_front(net,i,target,s._assess(net),why,0)
		if s.enemies.has(r.pair(i,target)):
			claims.erase(Vector2i(i,target))
			h.aim="Campaña en "+r.place_name(target)
			return
	if danger>=0:
		h.aim="Contener a "+r.place_name(danger)
		# A mutual threat outweighs commercial preferences. A large
		# neighbour may protect a small court or decline the request.
		for j in houses.size():
			if j==i or j==danger or r.seats[j].capital!=j or not s.reachable(net,i,j): continue
			if r.seats[j].leader<0 or not s.reachable(net,j,danger): continue
			var k:Vector2i=r.pair(i,j)
			if r.ties[k].score<0 or protected(k) or r.ties[r.pair(j,danger)].score>=18: continue
			var friend:=cabinet(r,net.towns[j])
			if rng.randi_range(0,159)>friend[DIPLOMACY]+friend[HONOUR]/2+a[CAUTION]/2+30: continue
			var kind:=SHIELD
			if houses[j].power>maxi(3,h.power*2):
				kind=PROTECT if friend[GREED]>=45 else MILITARY
				if h.stability<42 and a[AMBITION]<42 and r.ties[k].score>=15: kind=OATH
			if agree(net,i,j,kind): return
		if a[CAUTION]>65 and a[AMBITION]<45 and not protected(r.pair(i,danger)):
			if agree(net,i,danger,TAX): return
	if partner<0: return
	var key:Vector2i=r.pair(i,partner)
	var score:int=r.ties[key].score
	if rng.randi_range(0,139)>a[DIPLOMACY]+a[GIVING]/3+maxi(0,score)/2+15: return
	if score>=18 and not protected(key) and agree(net,i,partner,WEDDING): return
	if score>=30 and a[FIDELITY]>45: agree(net,i,partner,MILITARY)
	elif score>=18: agree(net,i,partner,SHIELD)
	elif score>=0: agree(net,i,partner,MARKET)
	else: agree(net,i,partner,SAFE)

func advance(net):
	var r=net.realms
	var now:int=net.towns[0].family.clock
	if now%YEAR==0: treaties(net)
	# 137 and 360 are coprime. Each seat has one audience per year.
	for i in range((now*137)%YEAR,houses.size(),YEAR):
		var h:Dictionary=houses[i]
		if h.last==now: continue
		h.last=now
		councillors(r,net.towns[i])
		_heritage(net,i)
		measure(net,i)
		govern(net,i)
		decide(net,i)

func war_event(net,w:Dictionary,event:String):
	if not active: return
	for i in w.participants:
		if i<houses.size(): record(net.realms,net.towns[i],event,false)

func victory(net,winner:int,loser:int):
	if not active: return
	houses[winner].wins+=1
	houses[loser].losses+=1
	houses[winner].prestige=mini(100,houses[winner].prestige+Rules.PRESTIGE_VICTORY)
	houses[loser].prestige=maxi(0,houses[loser].prestige-Rules.PRESTIGE_DEFEAT)
	houses[loser].stability=maxi(0,houses[loser].stability-9)
	claims[Vector2i(loser,winner)]="Recuperación de tierras"

func honours(net,i:int,ally:int,rival:int) -> bool:
	var a:=cabinet(net.realms,net.towns[i])
	var danger:int=houses[rival].power-houses[i].power-houses[ally].power
	var trust:int=net.realms.ties[net.realms.pair(i,ally)].score
	return a[FIDELITY]+a[HONOUR]+a[COURAGE]/2+maxi(0,trust-36)>=40+maxi(0,danger)
