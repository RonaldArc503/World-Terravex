extends "res://simulation/conflicts.gd"

const Combat=preload("res://simulation/skirmish.gd")
const Army=Town.Army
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

func mobilize(net,i:int,j:int,quota:int) -> bool:
	var a:Town=net.towns[i]
	var b:Town=net.towns[j]
	var x:int=net.realms.seats[i].capital
	var y:int=net.realms.seats[j].capital
	var k:Vector2i=net.realms.pair(x,y)
	var edge:int=net.road(i,j)
	if edge<0 or not enemies.has(k) or siege(j) or a.lodge<0 or b.lodge<0: return false
	var ids:Array=net.campaign.recruits(a,mini(quota,_food(a)))
	if ids.size()<2: return false
	var w:Dictionary=wars[enemies[k]]
	var f:={"war":w.id,"pair":k,"crown":x,"origin":i,"dest":j,"party":ids,"defenders":[],
		"phase":ASSEMBLE,"since":a.tick,"battle_at":-1,"BATTLE":200,"shots":[],"control":0,
		"autonomy":net.campaign.autonomy,"round":0,"spent":0}
	fronts.append(f)
	_call(a,ids,f)
	net.protect_roads(false)
	w.mustered+=ids.size()
	_event(net,w,"%s reúne %d soldados hacia %s"%[Realms.place_name(i),ids.size(),Realms.place_name(j)])
	return true

func _stage(f:Dictionary,phase:int,tick:int):
	f.phase=phase
	f.since=tick

func _march(net,f:Dictionary):
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	if _food(a)<f.party.size():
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
	b.works.close_road(approach,a.tick)
	if b.works.alarm>=0:
		var gate:Vector2i=b.works.gates[b.works.alarm].cell
		var stop:=path.find(Vector2(gate))
		if stop>=2: path=path.slice(0,stop-1)
		b.works.shut(b.nav)
		Town.Evac.rehouse(net,b)
	b.guard.roster(b,net,true)
	f.defenders=net.campaign.recruits(b,b.living.size())
	_call(b,f.defenders,f)
	wars[f.war].mustered+=f.defenders.size()
	net.uses[edge]+=f.party.size()
	for idx in f.party.size():
		var p:=a.people[f.party[idx]]
		var prefix:=a.nav.expedition(p.cell,Vector2i(path[0]))
		if prefix.is_empty():
			withdraw(net,f,"Camino cortado")
			return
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

func withdraw(net,f:Dictionary,reason:String):
	if f.phase==RETURN: return
	var w:Dictionary=wars[f.war]
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	f.shots.clear()
	f.battle_at=-1
	var before:=a.living.size()+b.living.size()
	for id in f.defenders: _demob(net,b,b.people[id],w)
	f.defenders=[]
	for p in b.living.duplicate():
		if not p.service.unit and p.service.alert: _demob(net,b,p,w)
	for id in f.party.duplicate():
		var p:=a.people[id]
		_demob(net,a,p,w)
		if not p.alive or f.phase==ASSEMBLE or not a._plan(p,Town.WITHDRAW,a.site.store,0):
			f.party.erase(id)
			continue
		p.booked=true
		deployed[id]=f
	var lost:=before-a.living.size()-b.living.size()
	if lost:
		for t in [a,b]: t.family.house(t)
		net.realms.sync(net.towns)
	_event(net,w,"%s · %s · bajas %d"%[Realms.place_name(f.dest),reason,lost])
	if b.works.alarm>=0:
		var g:Dictionary=b.works.gates[b.works.alarm]
		for j in range(-1,2): b.nav.barred.erase(g.cell+b.works.side(g)*j)
		b.works.alarm=-1
		b.works.closed_at=-1
	w.fatigue[f.crown]+=8+lost*2
	_stage(f,RETURN,a.tick)
	if f.party.is_empty(): fronts.erase(f)
	net.protect_roads(false)

func _reinforce(net,f:Dictionary,b:Town):
	# Local relief must physically reach the defensive line before taking part.
	if f.party.size()<=f.defenders.size(): return
	var relief:Array=net.campaign.recruits(b,f.party.size()-f.defenders.size())
	if relief.is_empty(): return
	_call(b,relief,f)
	f.defenders.append_array(relief)
	net.protect_roads(false)
	wars[f.war].mustered+=relief.size()
	_event(net,wars[f.war],"%s envía refuerzos · %d"%[Realms.place_name(f.dest),relief.size()])

func _strength(t,ids:Array) -> int:
	var total:=0
	for id in ids:
		var p=t.people[id]
		var s=p.service
		if p.walking() or s.joined<0 or s.alert in [Army.DOWN,Army.RALLY] or s.health<23: continue
		total+=1+int(s.health*.045+s.morale*.04+s.rank+p.energy*2.)+int((p.gear&13)>0)*2
	return total

func _assault(net,f:Dictionary,elapsed:int):
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	var w:Dictionary=wars[f.war]
	var attack:=_strength(a,f.party)
	var guard:=_strength(b,f.defenders)
	var defense:=guard
	for p in b.living:
		if p.service.alert==Army.RESIST: defense+=3
	for i in b.wards.towers.size():
		if guard and b.damage.available(b.Damage.TOWER,i): defense+=4
	if f.phase!=OCCUPY and b.works.alarm>=0 and b.damage.available(b.Damage.GATE,b.works.alarm):
		defense+=b.works.strength(f.defenders.size())
	if attack<5 or (elapsed>=80 and attack*2<defense):
		withdraw(net,f,"Repliegue por pérdidas")
		return
	if f.phase==BATTLE:
		w.battles+=1
		f.round+=1
		if attack<=defense:
			withdraw(net,f,"Resistencia victoriosa")
			return
		if guard>0 and attack<guard*2:
			# A new engagement, not the end of the war.
			if _food(a)<f.party.size() or f.round>=3:
				withdraw(net,f,"Reorganización")
				return
			for id in f.party: _serve(a,a.people[id])
			f.spent+=f.party.size()
			f.battle_at=a.tick
			f.since=a.tick
			return
		_stage(f,SIEGE,a.tick)
		_event(net,w,"Cede la resistencia en "+Realms.place_name(b.number))
	elif f.phase==SIEGE:
		if b.works.alarm>=0:
			var gate:=Vector2i(b.Damage.GATE,b.works.alarm)
			b.damage.strike(b,gate,12+attack/3,false)
			if b.damage.available(gate.x,gate.y): return
			b.works.impact(true,attack,defense)
			w.damage+=1
		for id in f.defenders:
			var s=b.people[id].service
			if s.health>0:
				s.alert=Army.RALLY
				s.target=-1
				s.strike=-100
		f.shots.clear()
		if b.works.alarm>=0:
			var door:Dictionary=b.works.gates[b.works.alarm]
			for j in range(-1,2): b.nav.barred.erase(door.cell+b.works.side(door)*j)
		_stage(f,OCCUPY,a.tick)
		_event(net,w,"Capitulación de "+Realms.place_name(b.number))
	else:
		if attack<=defense or (elapsed>=100 and _food(a)==0):
			withdraw(net,f,"Ocupación sin apoyo")
			return
		f.control=mini(100,f.control+clampi((attack-defense)/3,9,25))
		if f.control>=100:
			transfer(net,w,f.dest,f.crown)

func _occupy(net,f:Dictionary,elapsed:int):
	var b:Town=net.towns[f.dest]
	for id in f.party+f.defenders:
		var p:=b.people[id]
		var s:=p.service
		if p.walking() or s.alert==Army.DOWN: continue
		var holding:=p.village!=b.number
		if s.joined<0:
			s.joined=b.tick
			s.position=p.current
		s.alert=Army.ENGAGE if holding else Army.RALLY
		s.previous=s.position
		s.strike=-100
		s.target=-1
		var post:=b.site.store if holding or b.wards.yard==b.Site.NONE else b.wards.yard
		var angle:float=TAU*(id%12)/12.+(elapsed/50)*.52
		var c:=post+Vector2i((Vector2.from_angle(angle)*(3.+id%3)).round())
		if not b.nav.walkable(c): c=post
		var goal:=b.point(c)
		if goal.distance_squared_to(s.position)>.4:
			s.face=(goal-s.position).normalized()
			Combat._approach(b,p,goal,.16)

func _tick(net,f:Dictionary):
	var a:Town=net.towns[f.origin]
	var b:Town=net.towns[f.dest]
	var elapsed:int=a.tick-f.since
	if f.phase!=RETURN:
		if not enemies.has(f.pair) or net.realms.seats[f.origin].capital!=f.crown or net.realms.pair(f.crown,net.realms.seats[f.dest].capital)!=f.pair:
			withdraw(net,f,"Cambio político")
			return
		if f.phase!=ASSEMBLE: Town.Evac.update(Theatre.new(net,f))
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
			_event(net,wars[f.war],"Batalla de "+Realms.place_name(f.dest))
		return
	if f.phase==BATTLE:
		if elapsed<f.BATTLE:
			if elapsed==90: _reinforce(net,f,b)
			f.autonomy=net.campaign.autonomy
			Combat.advance(Theatre.new(net,f),elapsed)
			if elapsed%50==0 and b.damage.raid(b,f.party.size()):
				wars[f.war].damage+=1
				Town.Evac.rehouse(net,b)
			return
		f.shots.clear()
	elif f.phase==SIEGE:
		Combat.advance(Theatre.new(net,f),a.tick-f.battle_at)
		if elapsed%20!=0: return
	elif f.phase==OCCUPY:
		_occupy(net,f,elapsed)
		if elapsed%20!=0: return
	_assault(net,f,elapsed)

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
			"walls":t.works.gates.size()+t.wards.towers.size(),"busy":not siege(i).is_empty()})
	return info

func _council(net,info:Array):
	var r=net.realms
	var clock:=_now(net)
	for k in treaties.keys():
		if treaties[k]<=clock: treaties.erase(k)
	for i in occupations.keys():
		var t=net.towns[i]
		if r.seats[i].capital!=occupations[i][1]:
			occupations.erase(i)
			_event(net,{},"Fin de la ocupación de "+Realms.place_name(i))
			continue
		var pressure:int=mini(6,t.damage.sites.size())+(3 if info[i].grain==0 else -3)-mini(5,info[i].free)
		net.campaign.autonomy[i]=clampi(net.campaign.autonomy[i]+pressure,0,100)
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
		if mini(r.ties[edge].score,r.ties[k].score)>Realms.RIVAL: continue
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
		declare(net,x.cap,y.cap,"Control de frontera",existing)
	# Defensive treaties never imply enmity with every other participant.
	for k:Vector2i in enemies.keys():
		if not enemies.has(k): continue
		var w:Dictionary=wars[enemies[k]]
		for who in [k.x,k.y]:
			var other:int=k.y if who==k.x else k.x
			for i in info.size():
				if i in [who,other] or info[i].cap!=i or info[i].free<3 or info[i].grain<2: continue
				var tie:Dictionary=r.ties[r.pair(i,who)]
				if tie.score<(Realms.ALLY if w.attacks[k]==who else 28): continue
				if r.ties[r.pair(i,other)].score>=18 or net.road(i,other)<0: continue
				if at_war(i) and info[i].free<5: continue
				declare(net,i,other,"Auxilio a "+Realms.place_name(who),w.id)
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
		if not linked or potential.max()<3:
			w.fatigue[k.x]+=12
			w.fatigue[k.y]+=12
		if mini(w.fatigue[k.x],w.fatigue[k.y])>=42: peace(net,k.x,k.y,"Agotamiento mutuo")
		elif maxi(w.fatigue[k.x],w.fatigue[k.y])>=75: peace(net,k.x,k.y,"Retirada negociada")

func _orders(net,info:Array):
	var assigned:={}
	for f in fronts: assigned[Vector2i(f.origin,f.dest)]=true
	for i in info.size():
		var a:Dictionary=info[i]
		if a.busy or a.free<3 or a.grain<2 or not at_war(a.cap): continue
		if occupations.has(i) and _now(net)-occupations[i][2]<YEAR: continue
		var choices:=[]
		for j in info.size():
			var b:Dictionary=info[j]
			var pair:Vector2i=net.realms.pair(a.cap,b.cap)
			if not enemies.has(pair) or b.busy or net.road(i,j)<0 or assigned.has(Vector2i(i,j)): continue
			var w:Dictionary=wars[enemies[pair]]
			var cost:float=net.towns[i].site.store.distance_to(net.towns[j].site.store)*.035
			cost+=b.force*.7+b.walls*.42+w.fatigue[a.cap]*.025
			if w.attacks[pair]==a.cap: cost-=3.
			elif a.force<=b.force and w.battles==0: continue
			choices.append([cost,j])
		choices.sort_custom(func(x,y): return x[0]<y[0])
		var reserve:=maxi(1,a.free/5)
		var left:=mini(a.free-reserve,a.grain)
		var count:=mini(left/2,choices.size())
		for option in choices:
			if count<=0: break
			var quota:=left/count
			var j:int=option[1]
			if mobilize(net,i,j,quota):
				info[j].busy=true
				left-=quota
				count-=1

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
	for f in fronts.duplicate():
		if f not in fronts: continue
		_tick(net,f)
		if f.phase==BATTLE:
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
	for f in data.fronts.duplicate(true):
		if not f is Dictionary: return false
		for field in ["war","origin","dest","crown","phase","since","battle_at","BATTLE","control","round","spent"]:
			if not f.get(field) is int: return false
		if not _pair_ok(f.get("pair"),n) or f.phase<0 or f.phase>RETURN or f.since>tick: return false
		if not ids.has(f.war) or f.BATTLE!=200 or f.control<0 or f.control>100: return false
		if mini(f.origin,f.dest)<0 or maxi(f.origin,f.dest)>=n or net.road(f.origin,f.dest)<0: return false
		if f.phase!=RETURN:
			if siege(f.dest) or enemies.get(f.pair)!=f.war or f.crown!=net.realms.seats[f.origin].capital: return false
			if net.realms.pair(f.crown,net.realms.seats[f.dest].capital)!=f.pair: return false
		if (f.battle_at>=0)!=(f.phase in [BATTLE,SIEGE,OCCUPY]) or f.battle_at>tick: return false
		if not f.get("party") is Array or f.party.is_empty() or not f.get("defenders") is Array or not f.get("shots") is Array: return false
		if f.phase==RETURN and not f.defenders.is_empty(): return false
		var sides:={}
		for side in [f.origin,f.dest]:
			for id in (f.party if side==f.origin else f.defenders):
				if not id is int or id<0 or id>=people.size() or deployed.has(id): return false
				var p=people[id]
				if p.village!=side or not p.alive or p.booked or p.age<18: return false
				if p.task not in [Town.MEET,Town.MARCH,Town.WITHDRAW,Town.IDLE]: return false
				sides[id]=side
				p.booked=true
				deployed[id]=f
		for shot in f.shots:
			if f.phase not in [BATTLE,SIEGE] or not shot is Array or shot.size()!=8: return false
			for j in [0,1,4,5,7]:
				if not shot[j] is int: return false
			for j in [0,1]:
				if shot[j]<0 or shot[j]>=people.size() or not people[shot[j]].alive: return false
				if not shot[j+2] is Vector3 or not shot[j+2].is_finite(): return false
			if shot[4]<f.battle_at or shot[4]>tick or shot[5]<3 or shot[5]>6: return false
			if not shot[6] is float or not is_finite(shot[6]) or shot[6]<=0 or shot[6]>1 or shot[7] not in [3,4]: return false
			var x=people[shot[0]]
			var y=people[shot[1]]
			if x.village==y.village or x.village not in [f.origin,f.dest] or y.village not in [f.origin,f.dest]: return false
			if not sides.has(x.id if x.village==f.origin else y.id): return false
		f.autonomy=net.campaign.autonomy
		fronts.append(f)
	return true

func engaged(p) -> bool:
	var f:Dictionary=deployed.get(p.id,{}) if p.service.unit else siege(p.village)
	return not f.is_empty() and f.battle_at>=0
