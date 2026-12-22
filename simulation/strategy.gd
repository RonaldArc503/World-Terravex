extends "res://simulation/conflicts.gd"

const Combat=preload("res://simulation/skirmish.gd")
const Army=Town.Army
const Invasion=preload("res://simulation/invasion.gd")
var districts:Dictionary={}
var counters:Dictionary={}
enum {ASSEMBLE, MARCH, BATTLE, SIEGE, OCCUPY, RETURN}
const PHASE:=["Reunión","Marcha","Combate","Asedio","Ocupación","Retirada"]
var timings:=Vector3i.ZERO # Microseconds, diagnostic only.
var crest:=Vector3i.ZERO

# Reuse the same tactical simulation for each theatre and legacy saves.
class Theatre:
	const WAR:=4
	const OUT:=1
	const BACK:=2
	var towns
	var realms
	var territory
	var mode:=WAR
	var leg:=OUT
	var origin:int
	var dest:int
	var campaign:Dictionary
	var party:Array
	var network
	var coalition:=false
	var orders:Dictionary={}
	func _init(net,f):
		network=net
		towns=net.towns
		realms=net.realms
		territory=net.territory
		origin=f.origin
		dest=f.dest
		party=f.party
		campaign=f
	func road(a:int,b:int) -> int:
		return network.road(a,b)

func siege(i:int) -> Dictionary:
	for f in fronts:
		if f.dest==i and f.battle_at>=0: return f
	for f in fronts:
		if f.dest==i and f.phase!=RETURN: return f
	return {}

func _ready(t) -> Array:
	return t.living.filter(func(p): return p.service.unit and not p.service.alert and p.service.health>=55 and (not p.booked or p.task==Town.TRAIN))

func _food(t) -> int:
	if not t.damage.available(t.Damage.HOUSE,t.granary): return 0
	return maxi(0,t.grain-t.held_grain-t.living.size()/5)

func _serve(t,p):
	t.grain-=1
	t.grain_meals+=1
	t.meals+=1
	p.meals+=1
	p.appetite=maxf(0.,p.appetite-.74)

func _call(t,ids:Array,f:Dictionary):
	for i in ids.size():
		var p=t.people[ids[i]]
		Army.interrupt(t,p)
		p.booked=true
		deployed[p.id]=f
		var goal:Vector2i=t.site.store
		if t.works.alarm>=0 and t.number==f.dest:
			var g:Dictionary=t.works.gates[t.works.alarm]
			# The guard sallies out before taking its post. The archer
			# approaches the stairs from the protected side.
			goal=g.cell-g.face if p.gear&4 and g.level==2 and i<2 and t.works.portal(t.works.alarm) else g.cell+g.face*2
		elif t.wards.yard!=t.Site.NONE and t.damage.available(t.Damage.BARRACKS): goal=t.wards.post(i%6)
		var offset:Vector2i=t.wards._neighbour(t,goal,p.id)
		if offset!=t.Site.NONE: goal=offset
		if not t._plan(p,Town.MEET,goal,0): t._plan(p,Town.MEET,t.site.store,0)

func mobilize(net,i:int,j:int,quota:int,relief:=false) -> bool:
	var a:Town=net.towns[i]
	var b:Town=net.towns[j]
	var x:int=net.realms.seats[i].capital
	var y:int=net.realms.seats[j].capital
	var k:Vector2i=net.realms.pair(x,y)
	var edge:int=net.road(i,j)
	if edge<0 or not enemies.has(k) or a.lodge<0 or b.lodge<0: return false
	for column in fronts:
		if column.origin==i and column.dest==j and column.phase!=RETURN:
			if not relief or column.battle_at<0 or a.tick-column.battle_at<135: return false
	if not net.campaign.willing(net.realms,i): return false
	var ids:Array=net.campaign.recruits(a,mini(quota,_food(a)))
	if ids.size()<2: return false
	var w:Dictionary=wars[enemies[k]]
	var f:={"war":w.id,"banner":ids[0],"pair":k,"crown":x,"origin":i,"dest":j,"party":ids,"defenders":[],
		"phase":ASSEMBLE,"since":a.tick,"battle_at":-1,"BATTLE":200,"shots":[],"control":0,
		"autonomy":net.campaign.autonomy,"round":0,"spent":0}
	fronts.append(f)
	_call(a,ids,f)
	# Issue rations at muster. A meal eaten in the village cannot cancel
	# a prepared column or be charged again when it reaches the road.
	for id in ids: _serve(a,a.people[id])
	f.spent=ids.size()
	net.protect_roads(false)
	w.mustered+=ids.size()
	var purpose:="refuerza" if relief else "moviliza"
	_event(net,w,"Casa %s %s · %d hacia %s"%[Realms.place_name(i),purpose,ids.size(),Realms.place_name(j)])
	return true

func _stage(f:Dictionary,phase:int,tick:int):
	f.phase=phase
	f.since=tick

func _march(net,f:Dictionary):
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	if f.spent==0 and _food(a)<f.party.size():
		withdraw(net,f,"Faltan provisiones")
		return
	var edge:int=net.road(f.origin,f.dest)
	var path:PackedVector2Array=net.roads[edge].duplicate()
	for town in net.towns:
		if town.damage.available(Town.Damage.BRIDGE): continue
		if path.has(Vector2(town.crossing.span.x,town.crossing.row)):
			withdraw(net,f,"Puente intransitable")
			return
	if f.origin>f.dest: path.reverse()
	var approach:=path.duplicate()
	approach.reverse()
	var first:=true
	for other in fronts:
		if other.dest==f.dest and not is_same(f,other) and other.phase not in [ASSEMBLE,RETURN]: first=false
	if first: b.works.close_road(approach,a.tick)
	if b.works.alarm>=0 and not b.works.gates[b.works.alarm].damaged:
		var gate:Vector2i=b.works.gates[b.works.alarm].cell
		var stop:=path.find(Vector2(gate))
		if stop>=2: path=path.slice(0,stop-1)
		b.works.shut(b.nav)
		Town.Evac.rehouse(net,b)
	if first:
		b.guard.roster(b,net,true)
		f.defenders=net.campaign.recruits(b,b.living.size())
		_call(b,f.defenders,f)
	wars[f.war].mustered+=f.defenders.size()
	net.uses[edge]+=f.party.size()
	var prefixes:Dictionary[Vector2i,PackedVector2Array]={}
	for idx in f.party.size():
		var p:=a.people[f.party[idx]]
		if not prefixes.has(p.cell): prefixes[p.cell]=a.nav.expedition(p.cell,Vector2i(path[0]))
		var prefix:=prefixes[p.cell].duplicate()
		if prefix.is_empty():
			withdraw(net,f,"Camino cortado")
			return
		if idx>=f.spent:
			_serve(a,p)
			f.spent+=1
		prefix.append_array(path.slice(1,maxi(2,path.size()-mini(6,idx/3))))
		p.path=prefix
		p.waypoint=1
		p.task=Town.MARCH
		p.remaining=(idx/3)*2 if f.party.size()>12 else 0
		p.objective=Vector2i(prefix[-1])
	_stage(f,MARCH,a.tick)
	net.protect_roads(false)

func _demob(net,t,p,w:Dictionary):
	var s=p.service
	var fallen:bool=s.alert==Army.DOWN
	deployed.erase(p.id)
	if not fallen: Combat.land(t,p)
	if s.unit or fallen:
		p.booked=false
		Army.interrupt(t,p)
		if fallen:
			if s.unit:
				t.tech.release(t,p.id,true)
				t.tech.fallen.append(p.id)
				w.losses[s.army]=int(w.losses.get(s.army,0))+1
			else:
				t.guard.casualties+=1
				w.civil+=1
			s.reset()
			t.retire(p)
			t.family.deaths+=1
			t.guard.log_event(t,"Bajas militares" if s.unit else "Bajas civiles")
			t.family.record(t,"%s cayó en combate · %d años"%[p.first_name,p.age])
		else:
			t.guard.specialize(p)
			s.reset()
	elif s.alert:
		s.until=t.tick+10+p.id%38
		s.target=-1
		s.joined=-1
		s.strike=-100
		if s.alert in [Army.RESIST,Army.RALLY]: s.alert=Army.FLEE

func _release_guard(net,f:Dictionary,id:int):
	var p=net.towns[f.dest].people[id]
	var home:Town=net.towns[p.village]
	_demob(net,home,p,wars[f.war])
	if home.number==f.dest: return
	if p.alive: home._plan(p,Town.ROAM,home.site.store,1)
	else: home.family.house(home)

func recall_relief(net,f:Dictionary,group:Array):
	var recalled:={}
	for id in f.defenders.duplicate():
		if net.towns[f.dest].people[id].village not in group: continue
		_release_guard(net,f,id)
		f.defenders.erase(id)
		recalled[id]=true
	if recalled.is_empty(): return
	f.shots=f.shots.filter(func(shot): return not recalled.has(shot[0]) and not recalled.has(shot[1]))
	for other in fronts:
		if other.dest!=f.dest: continue
		for id in other.party:
			var s=net.towns[0].people[id].service
			if recalled.has(s.target): s.target=-1

# Relief uses the donor's actual roster and walks from its current cell.
func _aid(net,i:int,f:Dictionary,quota:int) -> int:
	var home:Town=net.towns[i]
	var t:Town=net.towns[f.dest]
	if i==f.dest or net.road(i,f.dest)<0 or net.realms.seats[i].capital!=net.realms.seats[f.dest].capital: return 0
	if not net.campaign.willing(net.realms,i): return 0
	var ids:Array=net.campaign.recruits(home,mini(quota,_food(home)))
	if ids.size()<2: return 0
	var sent:=0
	for id in ids:
		var p=home.people[id]
		Army.interrupt(home,p)
		if not home._plan(p,Town.MEET,t.site.store,0): continue
		_serve(home,p)
		p.booked=true
		deployed[id]=f
		f.defenders.append(id)
		sent+=1
	if sent:
		net.protect_roads(false)
		wars[f.war].mustered+=sent
		_event(net,wars[f.war],"Casa %s socorre a %s · %d"%[Realms.place_name(i),Realms.place_name(f.dest),sent])
	return sent

func withdraw(net,f:Dictionary,reason:String):
	if f.phase==RETURN: return
	var w:Dictionary=wars[f.war]
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	var replacement:Dictionary={}
	for other in fronts:
		if other.dest!=f.dest or is_same(other,f) or other.phase in [RETURN,ASSEMBLE]: continue
		replacement=other
		if other.battle_at>=0: break
	if replacement.get("battle_at",-1)>=0:
		replacement.defenders.append_array(f.defenders)
		for id in f.defenders: deployed[id]=replacement
		f.defenders=[]
		var leaving:={}
		for id in f.party: leaving[id]=true
		for shot in f.shots:
			if not leaving.has(shot[0]) and not leaving.has(shot[1]): replacement.shots.append(shot)
		for other in fronts:
			if other.dest!=f.dest or is_same(f,other): continue
			other.shots=other.shots.filter(func(shot): return not leaving.has(shot[0]) and not leaving.has(shot[1]))
			for id in other.party+other.defenders:
				var s=b.people[id].service
				if leaving.has(s.target):
					s.target=-1
					s.strike=-100
		for p in b.living:
			if leaving.has(p.service.target):
				p.service.target=-1
				p.service.strike=-100
	if replacement.get("battle_at",-1)<0 and districts.has(f.dest):
		Invasion.paint(net,f.dest,districts[f.dest],true)
		districts.erase(f.dest)
	f.shots.clear()
	f.control=0
	f.battle_at=-1
	var before:=a.living.size()+b.living.size()
	for id in f.defenders: _release_guard(net,f,id)
	f.defenders=[]
	if replacement.get("battle_at",-1)<0:
		for p in b.living.duplicate():
			if not p.service.unit and p.service.alert: _demob(net,b,p,w)
	var returning:Array[int]=[]
	var routes:Dictionary[Vector2i,PackedVector2Array]={}
	for id in f.party:
		var p:=a.people[id]
		_demob(net,a,p,w)
		if not p.alive or f.phase==ASSEMBLE: continue
		if not a._plan(p,Town.WITHDRAW,a.site.store,0,routes): continue
		returning.append(id)
		p.booked=true
		deployed[id]=f
	f.party=returning
	var lost:=before-a.living.size()-b.living.size()
	net.realms.sync(net.towns)
	if lost:
		for t in [a,b]:
			t.family.house(t)
			t.guard.unrest=mini(100,t.guard.unrest+lost*2)
	lost+=f.get("fallen",0)
	_event(net,w,"%s · %s · bajas %d"%[Realms.place_name(f.dest),reason,lost])
	if b.works.alarm>=0 and replacement.is_empty():
		var g:Dictionary=b.works.gates[b.works.alarm]
		for j in range(-1,2): b.nav.barred.erase(g.cell+b.works.side(g)*j)
		b.works.alarm=-1
		b.works.closed_at=-1
	w.fatigue[f.crown]+=8+(lost-f.get("fallen",0))*2
	_stage(f,RETURN,a.tick)
	if f.party.is_empty(): fronts.erase(f)
	net.protect_roads(false)

func _reinforce(net,f:Dictionary,b:Town,incoming:int):
	# Local relief must physically reach the defensive line before taking part.
	var standing:=0
	for id in f.defenders:
		if b.people[id].service.health>=32: standing+=1
	if incoming<=standing: return
	var relief:Array=net.campaign.recruits(b,incoming-standing)
	if relief.is_empty(): return
	_call(b,relief,f)
	f.defenders.append_array(relief)
	net.protect_roads(false)
	wars[f.war].mustered+=relief.size()
	_event(net,wars[f.war],"%s envía refuerzos · %d"%[Realms.place_name(f.dest),relief.size()])

func _strength(t:Town,ids:Array) -> int:
	var total:=0
	for id in ids:
		var p:=t.people[id]
		var s:=p.service
		if p.walking() or s.joined<0 or s.alert==Army.DOWN or s.health<=0: continue
		total+=1+int(s.health*.045+s.morale*.04+s.rank+p.energy*2.)+int((p.gear&13)>0)*2
	return total

# Resolve casualties after both wings have finished the current contact.
# No changes to lists while pathfinding or resolving a simultaneous attack.
func _casualties(net,t:Town,columns:Array,f:Dictionary):
	if t.guard.fallen_now.is_empty(): return
	var lost:={}
	var homes:={}
	for id in t.guard.fallen_now:
		var p:=t.people[id]
		if not p.alive or p.service.alert!=Army.DOWN: continue
		var column:Dictionary=deployed.get(id,f)
		var home:Town=net.towns[p.village]
		lost[id]=true
		if p.home>=0: homes[home.number]=true
		column["fallen"]=column.get("fallen",0)+1
		if p.service.unit:
			var war:Dictionary=wars[column.war]
			war.fatigue[p.service.army]=war.fatigue.get(p.service.army,0)+2
		_demob(net,home,p,wars[column.war])
		home.guard.unrest=mini(100,home.guard.unrest+2)
	t.guard.fallen_now.clear()
	for column in columns:
		column.party=column.party.filter(func(id): return not lost.has(id))
		column.defenders=column.defenders.filter(func(id): return not lost.has(id))
		column.shots=column.shots.filter(func(shot): return not lost.has(shot[0]) and not lost.has(shot[1]))
	for i in homes:
		var home:Town=net.towns[i]
		if home.family.expected(home)>=home.family.beds(home): home.family.house(home)
	net.realms.sync(net.towns)

func _battle(net,f:Dictionary):
	var t:Town=net.towns[f.dest]
	var columns:=[]
	for other in fronts:
		if other.dest==f.dest and other.battle_at>=0: columns.append(other)
	if columns.is_empty() or not is_same(columns[0],f): return
	var field:=Theatre.new(net,f)
	if columns.size()>1:
		field.party=f.party.duplicate()
		for other in columns.slice(1):
			field.party.append_array(other.party)
			if not other.defenders.is_empty():
				f.defenders.append_array(other.defenders)
				for id in other.defenders: deployed[id]=f
				other.defenders=[]
			for shot in other.shots: f.shots.append(shot)
			other.shots.clear()
			if other.crown!=f.crown: field.coalition=true
	for other in fronts:
		if other.dest==f.dest and other.phase==MARCH and not other.defenders.is_empty():
			f.defenders.append_array(other.defenders)
			for id in other.defenders: deployed[id]=f
			other.defenders=[]
	if not districts.has(t.number): districts[t.number]=Invasion.plan(t)
	var d:Dictionary=districts[t.number]
	field.orders=d.orders
	f.autonomy=net.campaign.autonomy
	var elapsed:int=t.tick-f.battle_at
	Town.Evac.update(field)
	if elapsed%90==0: _reinforce(net,f,t,field.party.size())
	Combat.advance(field,elapsed)
	# Melee contacts are evaluated on the acting wing's town, shots on the target.
	var other_wing:Town=net.towns[f.origin]
	if not other_wing.guard.fallen_now.is_empty():
		t.guard.fallen_now.append_array(other_wing.guard.fallen_now)
		other_wing.guard.fallen_now.clear()
	_casualties(net,t,columns,f)
	var defeated:=columns.any(func(col): return col.party.is_empty())
	if not defeated and d.last>=0 and t.tick-d.last<Invasion.PERIOD: return
	var winner:=Invasion.evaluate(net,t,d,columns,f)
	if winner>=0:
		for column in columns:
			if column.crown!=winner: continue
			var war:Dictionary=wars[column.war]
			_event(net,war,"%s · Conquista 100 %% · %s"%[Realms.place_name(t.number),"rendición" if d.yielded else "plaza asegurada"])
			transfer(net,war,t.number,winner)
			return
	var guard:=_strength(t,f.defenders)
	for column in columns:
		var war:Dictionary=wars[column.war]
		var age:int=t.tick-column.battle_at
		var standing:=0
		for id in column.party:
			if t.people[id].service.health>0: standing+=1
		if not column.round:
			war.battles+=1
			column.round=1
		var closed:bool=t.works.alarm>=0 and not t.works.gates[t.works.alarm].damaged
		var phase:=SIEGE if closed else (OCCUPY if guard==0 else BATTLE)
		if phase!=column.phase: _stage(column,phase,t.tick)
		var home:Town=net.towns[column.origin]
		if not standing:
			net.realms.court.victory(net,net.realms.seats[t.number].capital,column.crown)
			withdraw(net,column,"Invasores derrotados")
			if siege(t.number).is_empty() and enemies.has(column.pair):
				counters[t.number]=[column.origin,t.tick+45,t.tick+YEAR]
				_event(net,war,Realms.place_name(t.number)+" prepara la contraofensiva")
			continue
		if age>=column.BATTLE*column.round:
			# Short rations affect morale but never cancel a battle.
			var grain:=_food(home)
			for id in column.party:
				var p=t.people[id]
				if p.service.health<=0: continue
				if grain>0:
					_serve(home,p)
					grain-=1
					column.spent+=1
				else: p.service.morale=maxi(0,p.service.morale-5)
			column.round+=1

func _tick(net,f:Dictionary):
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	var elapsed:int=a.tick-f.since
	if f.phase!=RETURN:
		if not enemies.has(f.pair) or net.realms.seats[f.origin].capital!=f.crown or net.realms.pair(f.crown,net.realms.seats[f.dest].capital)!=f.pair:
			withdraw(net,f,"Cambio político")
			return
		if f.phase==MARCH: Town.Evac.update(Theatre.new(net,f))
	if f.phase in [ASSEMBLE,MARCH,RETURN]:
		var arrived:=0
		for id in f.party:
			var p:=a.people[id]
			if not p.walking(): arrived+=1
		# The vanguard can fight while the rest of the column is en route.
		if arrived<(1 if f.phase==MARCH else f.party.size()):
			if elapsed<6*YEAR: return
			if f.phase!=RETURN:
				withdraw(net,f,"Ruta interrumpida")
				return
		if f.phase==RETURN:
			for id in f.party:
				var p:=a.people[id]
				Army.interrupt(a,p)
				p.booked=false
				deployed.erase(id)
			fronts.erase(f)
			net.protect_roads(false)
		elif f.phase==ASSEMBLE: _march(net,f)
		else:
			for id in f.party:
				if a.people[id].task!=Town.MARCH:
					withdraw(net,f,"Columna dispersa")
					return
			_stage(f,BATTLE,a.tick)
			f.battle_at=a.tick
			_event(net,wars[f.war],"Batalla de %s · %s contra %s"%[Realms.place_name(f.dest),Realms.place_name(f.crown),Realms.place_name(net.realms.seats[f.dest].capital)])
		return
	_battle(net,f)

# Establish the hostile pair immediately, even without a road to the
# aggressor. Local guards can reach their own frontier independently.
func patrol(net,i:int,id:int,k:int):
	var land=net.territory
	var key:Vector2i=net.realms.pair(land.crowns[i],land.crowns[land.incursions[k]])
	if not enemies.has(key): return
	var w:Dictionary=wars[enemies[key]]
	if not w.has("patrols"):
		w.patrols={}
		_event(net,w,Realms.place_name(i)+" envía patrullas a recuperar la frontera")
	if not w.patrols.has(id):
		w.patrols[id]=true
		w.mustered+=1

func encroach(net,attacker:int,defender:int,cell:Vector2i) -> bool:
	if net.mode==net.WAR or net.towns[attacker].living.is_empty(): return false
	var a:int=net.realms.seats[attacker].capital
	var b:int=net.realms.seats[defender].capital
	var key:Vector2i=net.realms.pair(a,b)
	if not enemies.has(key):
		for i in [attacker,defender,a,b]:
			if _now(net)<net.campaign.truce[i]: return false
		var village:Town=net.towns[defender]
		if net.census(defender).own_army==0:
			village.guard.roster(village,net,true)
			if net.census(defender).own_army==0: return false
		var reason:="Incursión en %s %s"%[Realms.place_name(defender),cell]
		if not declare(net,a,b,reason): return false
	if not net.territory.patrols.has(defender):
		var home:Town=net.towns[defender]
		home.guard.roster(home,net,true)
		if not counters.has(defender) and net.road(defender,attacker)>=0:
			counters[defender]=[attacker,home.tick+45,home.tick+YEAR]
	return true

# One assessment per settlement, shared by all diplomatic and military decisions.
func _assess(net) -> Array:
	var info:=[]
	for i in net.realms.seats.size():
		var t:Town=net.towns[i]
		var ready:=_ready(t)
		var power:=0.
		for p in ready:
			power+=(.55+.2*p.service.rank+.1*int((p.gear&13)!=0)+.35*p.service.morale/100.)*p.service.health*.01
		var supplies:float=minf(1.,float(t.stock.x+t.stock.y)/maxi(1,t.living.size()))
		power*=.94+.04*t.tech.era()+.06*supplies
		info.append({"force":power,"free":ready.size(),"grain":_food(t),"cap":net.realms.seats[i].capital,
			"army":net.census(i).own_army,"walls":t.works.gates.size()+t.wards.towers.size(),"busy":not siege(i).is_empty()})
	return info

# Autonomous diplomacy must be able to send an actual first column.
# Use the same food, loyalty, route and roster checks as mobilize.
func _open_front(net,i:int,j:int,info:Array,reason:String,war:int):
	var home:Town=net.towns[i]
	var dest:Town=net.towns[j]
	if home.lodge<0 or dest.lodge<0 or info[i].busy or net.road(i,j)<0: return
	if not net.campaign.willing(net.realms,i): return
	var route:PackedVector2Array=net.roads[net.road(i,j)]
	for t in net.towns:
		if not t.damage.available(Town.Damage.BRIDGE) and route.has(Vector2(t.crossing.span.x,t.crossing.row)): return
	var reserve:=maxi(1,ceili(info[i].army*.21))
	var available:int=net.campaign.recruits(home,_food(home)).size()
	var quota:=mini(available,info[i].free-reserve)
	var need:=maxi(2,ceili(info[j].force*.55+info[j].walls*.28+route.size()*.007))
	if quota<(need if war==0 else 2): return
	if not declare(net,info[i].cap,info[j].cap,reason,war): return
	if mobilize(net,i,j,quota):
		info[i].free-=quota
		info[i].grain-=quota
		info[j].busy=true

func _council(net,info:Array):
	var r=net.realms
	var clock:=_now(net)
	for k in treaties.keys():
		if treaties[k]<=clock:
			treaties.erase(k)
			r.relations_revision+=1
	for i in occupations.keys():
		if r.seats[i].capital!=occupations[i][1]:
			occupations.erase(i)
			_event(net,{},"Fin de la ocupación de "+Realms.place_name(i))
			continue
		if net.campaign.autonomy[i]==0:
			occupations.erase(i)
			_event(net,{},Realms.place_name(i)+" se integra en la corona")
	for edge:Vector2i in net.links:
		if edge.y>=info.size(): continue
		var a:Dictionary=info[edge.x]
		var b:Dictionary=info[edge.y]
		if a.cap==b.cap or clock<maxi(net.campaign.truce[edge.x],net.campaign.truce[edge.y]): continue
		var k:Vector2i=r.pair(a.cap,b.cap)
		if enemies.has(k) or treaties.has(k): continue
		if (r.court.active and clock%YEAR==0) or mini(r.ties[edge].score,r.ties[k].score)>Realms.RIVAL: continue
		var x:Dictionary=a if a.force+a.grain*.08>=b.force+b.grain*.08 else b
		var y:Dictionary=b if x==a else a
		if x.grain<3 or x.free<3 or x.force<.7*y.force+.25*y.walls: continue
		var allies:=0
		for i in info.size():
			if info[i].cap==i and i!=y.cap and r.ties[r.pair(i,y.cap)].score>=28: allies+=info[i].free
		if x.force*1.6<y.force+.35*allies: continue
		if at_war(x.cap) and x.free<6: continue
		var existing:int=0
		for w in wars.values():
			if y.cap in members(w) and x.cap not in members(w):
				existing=w.id
				break
		var start:=edge.x if x==a else edge.y
		var goal:=edge.y if x==a else edge.x
		_open_front(net,start,goal,info,"Control de frontera",existing)
	# Defensive treaties never imply enmity with every other participant.
	for k:Vector2i in enemies.keys():
		if not enemies.has(k): continue
		var w:Dictionary=wars[enemies[k]]
		for who in [k.x,k.y]:
			var other:int=k.y if who==k.x else k.x
			for i in info.size():
				if i in [who,other] or info[i].cap!=i or info[i].free<3 or info[i].grain<2: continue
				var tie:Dictionary=r.ties[r.pair(i,who)]
				var kind:=r.court.pact_name(r.pair(i,who)) as String
				if w.attacks[k]==who and kind in [r.court.SHIELD,r.court.PROTECT]: continue
				if kind==r.court.PROTECT and r.court.accords[r.pair(i,who)].payer!=who: continue
				if kind in [r.court.SAFE,r.court.TAX,r.court.MARKET]: continue
				if r.court.active and kind.is_empty() and not r.court.honours(net,i,who,other): continue
				if kind not in [r.court.SHIELD,r.court.MILITARY,r.court.PROTECT] and tie.score<(Realms.ALLY if w.attacks[k]==who else 28): continue
				if r.ties[r.pair(i,other)].score>=18 or net.road(i,other)<0: continue
				if at_war(i) and info[i].free<5: continue
				_open_front(net,i,other,info,"Auxilio a "+Realms.place_name(who),w.id)
		var active:=false
		for f in fronts:
			if f.pair==k and f.phase!=RETURN: active=true
		if active: continue
		var potential:=[0,0]
		var linked:=false
		for edge:Vector2i in net.links:
			if edge.y<info.size() and r.pair(info[edge.x].cap,info[edge.y].cap)==k:
				linked=true
				break
		for i in info.size():
			if info[i].cap in [k.x,k.y]:
				potential[int(info[i].cap==k.y)]+=mini(info[i].grain,info[i].free)
		if not linked or potential.max()<3 or (clock-w.start>=3*YEAR and w.battles==0):
			w.fatigue[k.x]+=12
			w.fatigue[k.y]+=12
		var rebel:int=k.x if rebellions.has(k.x) else k.y
		if rebellions.has(rebel) and rebellions[rebel][0] in [k.x,k.y] and clock-rebellions[rebel][1]>=3*YEAR and info[rebel].force>=info[rebellions[rebel][0]].force:
			peace(net,k.x,k.y,"Independencia reconocida")
		elif mini(w.fatigue[k.x],w.fatigue[k.y])>=42: peace(net,k.x,k.y,"Agotamiento mutuo")
		elif maxi(w.fatigue[k.x],w.fatigue[k.y])>=75: peace(net,k.x,k.y,"Retirada negociada")

func _orders(net,info:Array):
	var r=net.realms
	var tick:int=net.towns[0].tick
	var pressure:={}
	for k:Vector2i in enemies:
		for ruler in [k.x,k.y]: pressure[ruler]=pressure.get(ruler,0)+1
	for i in counters.keys():
		var order:Array=counters[i]
		if not enemies.has(r.pair(info[i].cap,info[order[0]].cap)):
			counters.erase(i)
		elif tick>=order[2]:
			# A failed assessment schedules another muster, never a suicide wave.
			net.towns[i].guard.roster(net.towns[i],net,true)
			info[i].free=_ready(net.towns[i]).size()
			order[2]=tick+YEAR
	var marching:={}
	var committed:={}
	var defending_force:={}
	for f in fronts:
		if f.phase==RETURN: continue
		marching[Vector2i(f.origin,f.dest)]=true
		for id in f.defenders:
			var s=net.towns[f.dest].people[id].service
			if s.health>0: defending_force[f.dest]=defending_force.get(f.dest,0.)+.5+.005*s.health
		var key:=Vector2i(f.crown,f.dest)
		for id in f.party:
			if net.towns[0].people[id].service.health>0: committed[key]=committed.get(key,0)+1
	var pools:={}
	for i in info.size():
		var a:Dictionary=info[i]
		if a.busy or not pressure.has(a.cap) or not net.campaign.willing(r,i): continue
		if occupations.has(i) and _now(net)-occupations[i][2]<YEAR: continue
		var reserve:=maxi(1,ceili(a.army*.21))+mini(2,pressure[a.cap]-1)
		if r.court.active: reserve+=r.court.houses[a.cap].strain/12
		if counters.has(i) and pressure[a.cap]==1: reserve=maxi(1,reserve-(a.army-a.free))
		var available:=mini(a.free-reserve,a.grain)
		if available>=2: pools[i]=available
	# Protect a besieged member before allocating troops abroad.
	for i:int in pools.keys():
		for j in info.size():
			if not info[j].busy or info[j].cap!=info[i].cap: continue
			var front:=siege(j)
			if front.is_empty() or front.phase==ASSEMBLE: continue
			var hostile:int=committed.get(Vector2i(front.crown,j),0)
			var defending:=0
			for id in front.defenders:
				if net.towns[0].people[id].service.health>0: defending+=1
			if defending>hostile and not rebellions.has(front.crown): continue
			if _aid(net,i,front,mini(pools[i],maxi(2,hostile-defending+2)))>0:
				pools.erase(i)
				break
	var options:=[]
	for edge:Vector2i in net.links:
		if edge.y>=info.size(): continue
		for i in [edge.x,edge.y]:
			if not pools.has(i): continue
			var j:int=edge.y if i==edge.x else edge.x
			var a:Dictionary=info[i]
			var b:Dictionary=info[j]
			var pair:Vector2i=r.pair(a.cap,b.cap)
			if not enemies.has(pair): continue
			var w:Dictionary=wars[enemies[pair]]
			var distance:float=net.roads[net.road(i,j)].size()
			var cost:float=distance*.04+b.force*.7+b.walls*.42+w.fatigue[a.cap]*.025
			var counter:bool=counters.has(i) and counters[i][0]==j
			if counters.has(i) and tick<counters[i][1]: continue
			if counter: cost-=30.
			elif w.attacks[pair]==a.cap: cost-=3.
			elif w.battles==0 and a.force<=b.force: continue
			var key:=Vector2i(a.cap,j)
			if committed.has(key): cost-=7.
			if b.busy and not committed.has(key): cost+=2.
			var border:float=1. if net.territory.at(net.towns[j].site.store)==j else .8
			var need:=ceili((b.force+defending_force.get(j,0.))*.55+border*b.walls*.28+distance*.007)
			if counter: need=ceili(need*(.74 if b.grain<2 else .88))
			options.append([cost,i,j,key,maxi(2,need)])
	options.sort_custom(func(a,b): return a[0]<b[0])
	# Pool columns by banner and objective. Every house contributes from
	# its own road, stockpile and register. No fighter can be booked twice.
	for entry in options:
		var i:int=entry[1]
		if not pools.has(i): continue
		var j:int=entry[2]
		var key:Vector2i=entry[3]
		var allies:=[]
		var strength:int=committed.get(key,0)
		for donor:int in pools:
			if info[donor].cap!=key.x or net.road(donor,j)<0: continue
			if counters.has(donor) and (tick<counters[donor][1] or counters[donor][0]!=j): continue
			var minimum:=2 if info[donor].army<=5 and net.towns[donor].living.size()<24 else maxi(3,ceili(info[donor].army*.14))
			if pools[donor]<minimum: continue
			if marching.has(Vector2i(donor,j)):
				var can_send:=true
				for f in fronts:
					if f.origin==donor and f.dest==j and f.phase!=RETURN and (f.battle_at<0 or tick-f.battle_at<135): can_send=false
				if not can_send: continue
			allies.append(donor)
			strength+=pools[donor]
		if strength<entry[4]: continue
		var relief:=committed.has(key)
		for donor:int in allies:
			var amount:int=pools[donor]
			if amount>=9 and pressure[key.x]>1 and strength-amount/3>=entry[4]: amount-=amount/3
			if not mobilize(net,donor,j,amount,relief): continue
			var sent:int=fronts.back().party.size()
			committed[key]=committed.get(key,0)+sent
			marching[Vector2i(donor,j)]=true
			pools[donor]-=sent
			if pools[donor]<3: pools.erase(donor)
			info[j].busy=true
			pools.erase(j)
			if counters.has(donor) and counters[donor][0]==j:
				fronts.back()["counter"]=true
				_event(net,wars[fronts.back().war],"Contraofensiva de "+Realms.place_name(donor)+" hacia "+Realms.place_name(j))
				counters.erase(donor)

func advance(net):
	var tick:int=net.towns[0].tick
	var start:=Time.get_ticks_usec()
	if tick%90==0 and net.realms.seats.size()>1:
		var info:=_assess(net)
		if tick%YEAR==0: _council(net,info)
		if not enemies.is_empty(): _orders(net,info)
	var middle:=Time.get_ticks_usec()
	var combat:=0
	var shots:=0
	var processed:Dictionary[int,bool]={}
	for f in fronts.duplicate():
		if f not in fronts: continue
		if f.battle_at<0 or not processed.has(f.dest):
			if f.battle_at>=0: processed[f.dest]=true
			_tick(net,f)
		if f.battle_at>=0:
			combat+=f.party.size()+f.defenders.size()
			shots+=f.shots.size()
	for t in net.towns:
		if t.damage.sites.is_empty(): continue
		t.damage.advance(t,not siege(t.number).is_empty())
	crest=Vector3i(maxi(crest.x,deployed.size()),maxi(crest.y,combat),maxi(crest.z,shots))
	timings.x+=middle-start
	timings.y+=Time.get_ticks_usec()-middle


func capture(net) -> Dictionary:
	var data:={"version":1,"serial":serial,"wars":wars,"archive":archive,"treaties":treaties,
		"occupations":occupations,"chronicle":chronicle,"fronts":fronts,"towns":[]}
	for t in net.towns: data.towns.append([t.damage.sites,t.damage.spent,t.damage.repaired])
	if not districts.is_empty(): data.districts=districts
	if not counters.is_empty(): data.counters=counters
	if not rebellions.is_empty(): data.rebellions=rebellions
	var copy:=data.duplicate(true)
	for f in copy.fronts: f.erase("autonomy")
	return copy

func _pair_ok(k,n:int) -> bool:
	return k is Vector2i and k.x>=0 and k.x<k.y and k.y<n

func restore(net,data) -> bool:
	if not data is Dictionary or data.get("version")!=1 or not data.get("serial") is int: return false
	for field in ["wars","occupations","treaties"]:
		if not data.get(field) is Dictionary: return false
	for field in ["archive","fronts","towns","chronicle"]:
		if not data.get(field) is Array: return false
	if net.mode==net.WAR or data.towns.size()!=net.towns.size(): return false
	var n:int=net.realms.seats.size()
	var tick:int=net.towns[0].tick
	var people=net.towns[0].people
	if data.serial!=data.wars.size()+data.archive.size(): return false
	var ids:={}
	for w in data.wars.values()+data.archive:
		if not w is Dictionary: return false
		for field in ["id","start","end","battles","civil","mustered","damage"]:
			if not w.get(field) is int or (field!="end" and w[field]<0): return false
		if ids.has(w.id) or w.id<1 or w.id>data.serial or w.start>_now(net): return false
		ids[w.id]=true
		for field in ["name","result","objective","news"]:
			if not w.get(field) is String: return false
		for field in ["participants","pairs","captures"]:
			if not w.get(field) is Array: return false
		for field in ["fatigue","losses","attacks"]:
			if not w.get(field) is Dictionary: return false
		if w.participants.size()<2 or (w.has("initiator") and w.initiator not in w.participants): return false
		if not w.get("patrols",{}) is Dictionary: return false
		for id in w.get("patrols",{}):
			if not id is int or id<0 or id>=people.size(): return false
		for i in w.participants:
			if not i is int or i<0 or i>=n or not w.losses.get(i) is int or not w.fatigue.get(i) is int: return false
		for c in w.captures:
			if not c is Array or c.size()!=4: return false
			for j in 4:
				if not c[j] is int or c[j]<0 or (j>0 and c[j]>=n): return false
		if w.pairs.is_empty():
			if w.end<w.start or w.end>_now(net) or data.wars.has(w.id): return false
		elif w.end!=-1 or data.wars.get(w.id)!=w: return false
		for k in w.pairs:
			if not _pair_ok(k,n) or enemies.has(k) or data.treaties.has(k): return false
			if k.x not in w.participants or k.y not in w.participants or w.attacks.get(k) not in [k.x,k.y]: return false
			if net.realms.seats[k.x].capital!=k.x or net.realms.seats[k.y].capital!=k.y: return false
			if net.realms.ties[k].score>=28: return false
			enemies[k]=w.id
	if not data.get("rebellions",{}) is Dictionary: return false
	for i in data.get("rebellions",{}):
		var row=data.rebellions[i]
		if not i is int or i<0 or i>=n or not row is Array or row.size()!=3: return false
		for value in row:
			if not value is int or value<0: return false
		if row[0]>=n or row[1]>_now(net) or enemies.get(net.realms.pair(i,row[0]),-1)!=row[2]: return false
		if data.rebellions.has(row[0]): return false
	rebellions=data.get("rebellions",{}).duplicate(true)
	for k in data.treaties:
		if not _pair_ok(k,n) or not data.treaties[k] is int: return false
	for i in data.occupations:
		var row=data.occupations[i]
		if not i is int or i<0 or i>=n or not row is Array or row.size()!=3: return false
		for v in row:
			if not v is int or v<0: return false
		if row[0]>=n or row[1]>=n or row[2]>_now(net): return false
	for e in data.chronicle:
		if not e is Array or e.size()!=3 or not e[0] is int or not e[1] is int or not e[2] is String: return false
	for t in net.towns:
		var row=data.towns[t.number]
		if not row is Array or row.size()!=3 or not row[0] is Dictionary or not row[1] is Vector2i or not row[2] is int: return false
		t.damage.sites=row[0].duplicate(true)
		t.damage.spent=row[1]
		t.damage.repaired=row[2]
	serial=data.serial
	treaties=data.treaties.duplicate(true)
	occupations=data.occupations.duplicate(true)
	chronicle=data.chronicle.duplicate(true)
	wars=data.wars.duplicate(true)
	archive=data.archive.duplicate(true)
	net.realms.enemies=enemies
	_update_belligerents()
	for f in data.fronts.duplicate(true):
		if not f is Dictionary: return false
		for field in ["war","origin","dest","crown","phase","since","battle_at","BATTLE","control","round","spent"]:
			if not f.get(field) is int: return false
		if f.has("banner") and (not f.banner is int or f.banner<0 or f.banner>=people.size()): return false
		if not f.get("counter",false) is bool: return false
		if not f.get("fallen",0) is int or f.get("fallen",0)<0: return false
		if not _pair_ok(f.get("pair"),n) or f.phase<0 or f.phase>RETURN or f.since>tick: return false
		if not ids.has(f.war) or f.BATTLE!=200 or f.control<0 or f.control>100: return false
		if mini(f.origin,f.dest)<0 or maxi(f.origin,f.dest)>=n or net.road(f.origin,f.dest)<0: return false
		if f.phase!=RETURN:
			if enemies.get(f.pair)!=f.war or f.crown!=net.realms.seats[f.origin].capital: return false
			if net.realms.pair(f.crown,net.realms.seats[f.dest].capital)!=f.pair: return false
		if (f.battle_at>=0)!=(f.phase in [BATTLE,SIEGE,OCCUPY]) or f.battle_at>tick: return false
		if not f.get("party") is Array or f.party.is_empty() or not f.get("defenders") is Array or not f.get("shots") is Array: return false
		if f.phase==RETURN and not f.defenders.is_empty(): return false
		var sides:={}
		for side in [f.origin,f.dest]:
			for id in (f.party if side==f.origin else f.defenders):
				if not id is int or id<0 or id>=people.size() or deployed.has(id): return false
				var p=people[id]
				if not p.alive or p.booked or p.age<18: return false
				if p.village!=side:
					if side!=f.dest or p.task!=Town.MEET or p.village>=n or net.road(p.village,side)<0: return false
					if net.realms.seats[p.village].capital!=net.realms.seats[side].capital: return false
				if p.task not in [Town.MEET,Town.MARCH,Town.WITHDRAW,Town.IDLE]: return false
				sides[id]=side
				p.booked=true
				deployed[id]=f
		for shot in f.shots:
			if f.phase not in [BATTLE,SIEGE,OCCUPY] or not shot is Array or shot.size()!=8: return false
			for j in [0,1,4,5,7]:
				if not shot[j] is int: return false
			for j in [0,1]:
				if shot[j]<0 or shot[j]>=people.size() or not people[shot[j]].alive: return false
				if not shot[j+2] is Vector3 or not shot[j+2].is_finite(): return false
			if shot[4]<mini(f.battle_at,tick-6) or shot[4]>tick or shot[5]<3 or shot[5]>6: return false
			if not shot[6] is float or not is_finite(shot[6]) or shot[6]<=0 or shot[6]>1 or shot[7] not in [3,4]: return false
			var x=people[shot[0]]
			var y=people[shot[1]]
			if x.village==y.village: return false
			for p in [x,y]:
				if p.village==f.dest or sides.has(p.id): continue
				var involved:=false
				for other in data.fronts:
					if other is Dictionary and other.get("dest")==f.dest and other.get("party") is Array and p.id in other.party: involved=true
				if not involved: return false
		f.autonomy=net.campaign.autonomy
		fronts.append(f)
	if not data.get("districts",{}) is Dictionary or not data.get("counters",{}) is Dictionary: return false
	districts=data.get("districts",{}).duplicate(true)
	counters=data.get("counters",{}).duplicate(true)
	for i in counters:
		var row=counters[i]
		if not i is int or i<0 or i>=n or not row is Array or row.size()!=3: return false
		for v in row:
			if not v is int or v<0: return false
		if row[0]>=n or row[1]>row[2]: return false
	return true

func restore_districts(net) -> bool:
	for i in districts:
		if not i is int or i<0 or i>=net.realms.seats.size() or siege(i).get("battle_at",-1)<0: return false
		if not districts[i] is Dictionary or not Invasion.valid(net.towns[i],districts[i],net.realms.seats.size()): return false
		Invasion.paint(net,i,districts[i])
	return true

func engaged(p) -> bool:
	var f:Dictionary=deployed.get(p.id,{}) if p.service.unit else siege(p.village)
	return not f.is_empty() and f.battle_at>=0
