extends RefCounted

# One board per destination. Each banner has its own garrison strength,
# losses, orders and percentage. Civil ownership stays intact until transfer.
const Town=preload("res://simulation/settlement.gd")
const Army=Town.Army
const Damage=Town.Damage
const Combat=preload("res://simulation/skirmish.gd")
const PERIOD:=10
const RADIUS:=6

static func _post(t:Town,d:Dictionary,cell:Vector2i,key:Vector2i,weight:int):
	if not t.wards._reachable(t,cell): cell=t.wards._neighbour(t,cell,key.y)
	if cell==t.Site.NONE or not t.wards._reachable(t,cell): return
	for c:Vector2i in d.posts:
		if c.distance_squared_to(cell)<25 and key.x!=Damage.GATE: return
	d.posts.append(cell)
	d.keys.append(key)
	d.weights.append(weight)
	d.holders.append(-1)
	d.contested.append(false)

static func plan(t:Town) -> Dictionary:
	var d:={"posts":[],"keys":[],"weights":[],"holders":[],"contested":[],
		"shares":{},"orders":{},"leading":-1,"change":0,"pct":0,"last":-1,"yielded":false}
	_post(t,d,t.site.store,Vector2i(Damage.HOUSE,t.depot),4)
	if t.works.alarm>=0:
		var g:Dictionary=t.works.gates[t.works.alarm]
		_post(t,d,g.cell+g.face*2,Vector2i(Damage.GATE,t.works.alarm),2)
	if t.wards.yard!=t.Site.NONE: _post(t,d,t.wards.yard,Vector2i(Damage.BARRACKS,0),3)
	for i in [t.lodge,t.granary,t.depot]:
		if i>=0: _post(t,d,t.huts[i].door,Vector2i(Damage.HOUSE,i),3)
	for i in t.wards.towers.size(): _post(t,d,t.wards.towers[i],Vector2i(Damage.TOWER,i),2)
	# One outer residential district per quadrant, even in very large cities.
	var outer:={}
	for i in t.huts.size():
		var h:=t.huts[i]
		if h.stage!=4 or h.kind!=t.HOUSE: continue
		var delta:=h.door-t.site.store
		var q:=Vector2i(int(delta.x<0),int(delta.y<0))
		if not outer.has(q) or t.huts[outer[q]].door.distance_squared_to(t.site.store)<delta.length_squared(): outer[q]=i
	for i in outer.values(): _post(t,d,t.huts[i].door,Vector2i(Damage.HOUSE,i),1)
	return d

static func paint(net,dest:int,d:Dictionary,clear:=false):
	var land=net.territory
	if not land.n: return
	# A cell belongs to the nearest post. Only changed tiles are uploaded.
	for i in d.posts.size():
		var c:Vector2i=d.posts[i]
		for y in range(-RADIUS,RADIUS+1):
			for x in range(-RADIUS,RADIUS+1):
				var dist:=x*x+y*y
				if dist>RADIUS*RADIUS: continue
				var cell:=c+Vector2i(x,y)
				if land.at(cell)!=dest: continue
				var nearest:=true
				for j in d.posts.size():
					if i==j: continue
					var other:=cell.distance_squared_to(d.posts[j])
					if other<dist or (other==dist and j<i):
						nearest=false
						break
				if nearest: land.claim(land.n.index(cell),-1 if clear else d.holders[i],not clear and d.contested[i])

static func allied(net,a:int,b:int) -> bool:
	if a==b: return true
	if a<0 or b<0: return false
	var k:Vector2i=net.realms.pair(a,b)
	return not net.strategy.enemies.has(k) and (net.strategy.allied(net,a,b) or net.strategy.partners(net.realms,a,b))

static func _count(p:Town.Person,flag:int,d:Dictionary,forces:Dictionary,posts:Array):
	var s:=p.service
	if s.joined<0 or s.health<=0 or (s.alert!=Army.ENGAGE and s.alert!=Army.RESIST): return
	var power:=maxi(1,int(s.health*.05+s.morale*.035+s.rank)+(2 if p.gear&13 else 0)) if s.unit else 3
	var nearest:=-1
	var dist:=49.
	var at:=Vector2(s.position.x,s.position.z)
	var points:Array=d.posts
	for i in points.size():
		var squared:=at.distance_squared_to(Vector2(points[i]))
		if squared<dist:
			nearest=i
			dist=squared
	if nearest<0: return
	forces[flag]=forces.get(flag,0)+power
	var near:Dictionary=posts[nearest]
	near[flag]=near.get(flag,0)+power

static func _raid(net,t:Town,host:Dictionary,d:Dictionary,posts:Array):
	# Only strike a structure within an occupied district. A closed gate
	# must be breached locally before the column can claim the city.
	var choices:=[]
	for i in posts.size():
		var key:Vector2i=d.keys[i]
		if key.y<0 or d.holders[i]<0 or posts[i].get(d.holders[i],0)<=0: continue
		if t.damage.sites.get(key,{}).get("hp",100)<=0: continue
		choices.append(i)
	if choices.is_empty(): return
	var j:int=choices[(t.tick/30)%choices.size()]
	for i in choices:
		if d.keys[i].x==Damage.GATE: j=i
	var target:Vector2i=d.keys[j]
	var strength:int=posts[j][d.holders[j]]
	var impact:=clampi(13+strength/4,16,37)
	t.damage.strike(t,target,impact,target.x!=Damage.GATE and hash(Vector2i(t.tick,j))%3==0)
	for column in net.strategy.fronts:
		if column.dest==t.number and column.crown==d.holders[j] and column.battle_at>=0:
			host=column
			break
	net.strategy.wars[host.war].damage+=1
	if target.x==Damage.GATE and not t.damage.available(target.x,target.y) and t.works.alarm==target.y and not t.works.gates[target.y].damaged:
		t.works.impact(true,strength,0)
		var gate:Dictionary=t.works.gates[target.y]
		for k in range(-1,2): t.nav.barred.erase(gate.cell+t.works.side(gate)*k)
	Town.Evac.rehouse(net,t)

# A flag counts at its bearer's current position, never at the planned
# destination or at the position of an unrelated scout. Include settlements
# with no territorial survey yet and the plazas of a recently reduced town.
static func _inside(net,t:Town,d:Dictionary,p:Town.Person) -> bool:
	var c:=Combat.cell_at(p.service.position) if p.service.joined>=0 else p.cell
	if net.territory.at(c)==t.number: return true
	for post:Vector2i in d.posts:
		if c.distance_squared_to(post)<=RADIUS*RADIUS: return true
	return c.distance_squared_to(t.site.store)<=RADIUS*RADIUS

static func _present(net,t:Town,d:Dictionary,f:Dictionary) -> bool:
	var id:int=f.get("banner",-1)
	if id<0 or id>=t.people.size() or id not in f.party: return false
	var p:=t.people[id]
	var s:=p.service
	if not p.alive or not s.unit or s.army!=f.crown or s.health<=0 or s.alert!=Army.ENGAGE: return false
	return s.joined>=0 and not p.walking() and _inside(net,t,d,p)

static func evaluate(net,t:Town,d:Dictionary,fronts:Array,host:Dictionary) -> int:
	var owner:int=net.realms.seats[t.number].capital
	var forces:={}
	var posts:=[]
	for i in d.posts.size(): posts.append({})
	for f:Dictionary in fronts:
		forces[f.crown]=0
	for f:Dictionary in fronts:
		for id in f.party: _count(t.people[id],f.crown,d,forces,posts)
	var guards:=0
	var civil:=false
	for p in t.living:
		var s:=p.service
		if s.unit or s.alert!=Army.RESIST: continue
		civil=true
		_count(p,owner,d,forces,posts)
	# Strategy consolidates the defending army and all reinforcements in
	# the host front. A relief column crossing another island is not here.
	for id in host.defenders:
		var p:=t.people[id]
		var s:=p.service
		if not p.alive or not s.unit or s.health<=0 or s.alert in [Army.DOWN,Army.SURRENDER]: continue
		if p.task!=Town.MEET and s.joined<0: continue
		if p.village!=t.number and s.joined<0 and not _inside(net,t,d,p): continue
		guards+=1
		_count(p,owner,d,forces,posts)
	var flags:={}
	if guards==0:
		for f:Dictionary in fronts:
			if _present(net,t,d,f): flags[f.crown]=true
	var total:=0
	var hostile:=0
	for flag in forces:
		if flag!=owner: hostile+=forces[flag]
	var changed:=false
	var closed:bool=t.works.alarm>=0 and not t.works.gates[t.works.alarm].damaged
	for i in posts.size():
		var weight:int=d.weights[i]
		total+=weight
		var tile:Dictionary=posts[i]
		var old:int=d.holders[i]
		var lead:=old
		var top:=0
		var disputed:=false
		if forces.get(old,0)==0: lead=-1
		for flag:int in tile:
			var power:int=tile[flag]
			if power>top or (power==top and flag==owner):
				top=power
				lead=flag
		if top>0:
			var support:=0
			var resistance:=0
			for flag:int in tile:
				if allied(net,flag,lead): support+=tile[flag]
				else: resistance+=tile[flag]
			disputed=resistance>0
			if resistance>=support: lead=-1
		if lead==owner or (closed and d.keys[i].x!=Damage.GATE): lead=-1
		if lead!=old or d.contested[i]!=disputed: changed=true
		d.holders[i]=lead
		d.contested[i]=disputed
	if changed: paint(net,t.number,d)
	if d.last>=0 and t.tick/30>d.last/30: _raid(net,t,host,d,posts)
	var best:=0
	var winner:=-1
	var strongest:=0
	var defending:int=forces.get(owner,0)
	d.shares.clear()
	d.orders.clear()
	for flag:int in forces:
		if flag==owner: continue
		var held:=0
		var solo:=0
		var side:=0
		var goals:=[]
		for other:int in forces:
			if other!=owner and allied(net,flag,other): side+=forces[other]
		for i in d.posts.size():
			if allied(net,flag,d.holders[i]) and not d.contested[i]:
				held+=d.weights[i]
				if flag==d.holders[i]: solo+=d.weights[i]
			else: goals.append(d.posts[i])
		if closed:
			var gate:Dictionary=t.works.gates[t.works.alarm]
			goals=[gate.cell+gate.face*2]
		if goals.is_empty(): goals.append(t.site.store)
		d.orders[flag]=goals
		var pct:=0
		if forces[flag]>0:
			var influence:=float(side)/maxi(1,hostile+defending)
			pct=clampi(roundi((61.*held+15.*solo)/maxi(1,total)+18.*influence+5.*forces[flag]/maxi(1,hostile+defending)),1,99)
		# Outposts still determine raids, tactical orders and partial progress.
		# Only a present standard and the defeat of the defenders can finish it.
		if flags.has(flag): pct=100
		d.shares[flag]=pct
		var tie:int=solo*100+forces[flag]
		if pct>best or (pct==best and pct>0 and tie>strongest):
			best=pct
			strongest=tie
			winner=flag
	d.change=signi(best-d.pct)
	d.pct=best
	d.leading=winner
	d.last=t.tick
	var defend:=[]
	for i in d.posts.size():
		if d.holders[i]>=0 or d.contested[i]: defend.append(d.posts[i])
	d.orders[owner]=defend if defend.size() else [t.site.store]
	for f in fronts: f.control=d.shares.get(f.crown,0)
	if best==100:
		d.yielded=civil or not host.defenders.is_empty()
		return winner
	return -1

static func valid(t:Town,d:Dictionary,n:int) -> bool:
	for field in ["posts","keys","weights","holders","contested"]:
		if not d.get(field) is Array or d[field].is_empty() or d[field].size()!=d.posts.size(): return false
	if d.posts.size()>t.huts.size()+t.wards.towers.size()+4: return false
	var sites:=t.damage.targets(t)
	for i in d.posts.size():
		if not d.posts[i] is Vector2i or not t.nav.area.has_point(d.posts[i]): return false
		if not d.keys[i] is Vector2i or (d.keys[i] not in sites and d.keys[i]!=Vector2i(Damage.HOUSE,-1)): return false
		if not d.weights[i] is int or d.weights[i]<1 or d.weights[i]>4: return false
		if not d.contested[i] is bool or not d.holders[i] is int or d.holders[i]<-1 or d.holders[i]>=n: return false
	for field in ["leading","pct","change","last"]:
		if not d.get(field) is int: return false
	if d.pct<0 or d.pct>=100 or d.leading< -1 or d.leading>=n or absi(d.change)>1 or d.last>t.tick: return false
	if not d.get("orders") is Dictionary or not d.get("shares") is Dictionary or not d.get("yielded") is bool: return false
	for i in d.orders:
		if not i is int or i<0 or i>=n or not d.orders[i] is Array or d.orders[i].is_empty(): return false
		for c in d.orders[i]:
			if not c is Vector2i or not t.nav.area.has_point(c): return false
	for i in d.shares:
		if not i is int or i<0 or i>=n or not d.shares[i] is int or d.shares[i]<0 or d.shares[i]>99: return false
	return true
