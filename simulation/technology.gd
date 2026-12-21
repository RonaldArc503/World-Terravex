extends RefCounted

const Trades=preload("res://simulation/trades.gd")
enum {FLINT, LAMELLAR, FARMING, PULLEY, DRILL}
const NAMES:=["Talla de sílex","Ensamblaje","Surcos de riego","Poleas","Formaciones"]
const EFFECTS:=["Lanzas","Corazas","Labranza +20 %","Acarreo +25 %","Defensa en grupo"]
const ITEMS:=["Lanza","Coraza","Arco","Espada"]
const ERAS:=["Fundación","Sílex","Artesanía","Fortificación"]
const EXTRA:=[&"forged",&"broken",&"bows",&"swords"]
var forged:=Vector2i.ZERO
var broken:=Vector2i.ZERO
var bows:=PackedInt32Array()
var swords:=PackedInt32Array()
const COST:=[Vector2i(2,1),Vector2i(4,0),Vector2i(3,1),Vector2i(2,3)]
const CAP:=6
const FIELDS:=[&"progress",&"project",&"order",&"made",&"lost",&"spears",&"armor",&"fallen"]
var progress:=PackedInt32Array([0,0,0,0,0])
var project:=-1
var order:=-1
var made:=Vector2i.ZERO
var lost:=Vector2i.ZERO
# Issued pieces remain part of the village total until lost in battle.
var spears:=PackedInt32Array()
var armor:=PackedInt32Array()
var fallen:=PackedInt32Array()

func known(k:int) -> bool:
	return progress[k]==100

func total(k:int) -> int:
	return made[k]-lost[k] if k<2 else forged[k-2]-broken[k-2]

func era() -> int:
	return 3 if known(DRILL) else (2 if known(LAMELLAR) else int(known(FLINT)))

func unlocked(k:int) -> bool:
	return known(k) if k<2 else known(LAMELLAR if k==2 else DRILL)

func holders(k:int) -> PackedInt32Array:
	return [spears,armor,bows,swords][k]

func role(gear:int) -> String:
	if gear&4: return "Arquero"
	if gear&8: return "Caballero"
	return "Lancero" if gear&1 else "Milicia"

func materials() -> Vector2i:
	return COST[0]*made.x+COST[1]*made.y+COST[2]*forged.x+COST[3]*forged.y

func research(t,realms):
	if t.lodge<0 or t.living.is_empty(): return
	var skills:=[0,0,0,0,0,0]
	var adults:=0
	for p in t.living:
		if p.service.unit or p.service.alert or p.age<18: continue
		adults+=1
		for k in skills.size(): skills[k]+=p.skill[k]
	if adults==0: return
	var craft:int=skills[Trades.BUILD]+skills[Trades.WOOD]
	var frontier:=false
	for key:Vector2i in realms.ties:
		if t.number in [key.x,key.y] and realms.ties[key].score<0: frontier=true
	var expertise:=[skills[Trades.STONE]+skills[Trades.WOOD],craft,skills[Trades.FARM],skills[Trades.HAUL],craft+adults*5]
	if project<0:
		var best:=-1
		for k in progress.size():
			if known(k): continue
			if k==LAMELLAR and not known(FLINT): continue
			if k==DRILL and (not known(LAMELLAR) or made.x<2 or made.y<2): continue
			var priority:=mini(40,expertise[k]/5)
			if k==FARMING and t.grain<t.living.size(): priority+=45
			if k in [FLINT,LAMELLAR,DRILL] and frontier: priority+=60
			if k==FLINT and t.stock.y>0: priority+=20
			if priority>best:
				best=priority
				project=k
	if project<0: return
	if t.guard.unrest>=25: return
	progress[project]=mini(100,progress[project]+8+mini(16,expertise[project]/10)+mini(4,t.trades.lessons/4))
	if known(project):
		realms.record(t.family.clock,"%s · %s"%[realms.place_name(t.number),NAMES[project]])
		t._event("Avance · "+NAMES[project])
		project=-1

func bonus(kind:int) -> int:
	if kind==Trades.FARM and known(FARMING): return 20
	if kind==Trades.HAUL and known(PULLEY): return 25
	return 0

func try_order(t,p) -> bool:
	if not t.damage.available(t.Damage.HOUSE,t.depot): return false
	if t.trades.crafter>=0 or not known(FLINT) or t.lodge<0: return false
	var free:Vector2i=t.trades._free(t)
	var first:=1 if total(1)<total(0) else 0
	var queue:=[first,1-first]
	if t.wards.yard!=t.Site.NONE and total(0)>=2 and total(1)>=2:
		queue=[2,3,first,1-first]
	for k:int in queue:
		if not unlocked(k) or total(k)>=maxi(CAP,t.living.size()/4+1)/(1 if k<2 else 2): continue
		if free.x<COST[k].x+4 or free.y<COST[k].y: continue
		if not t._plan(p,t.CRAFT,t.huts[t.depot].door,[44,60,54,78][k]): return false
		order=k
		t.trades.crafter=p.id
		return true
	return false

func finish(t,p):
	# Recheck reservations on arrival. No debit for a cancelled or unfunded job.
	var free:Vector2i=t.trades._free(t)
	var cost:Vector2i=COST[order]
	if not t.damage.available(t.Damage.HOUSE,t.depot): return
	if free.x<cost.x or free.y<cost.y: return
	t.stock-=cost
	if order<2: made[order]+=1
	else: forged[order-2]+=1
	t.trades.learn(t,p,Trades.BUILD,4)
	t.trades.report(t,p.first_name+" fabricó "+("un " if order==2 else "una ")+ITEMS[order].to_lower())

func issue(t,group,start:=0):
	var slot:=start
	for id in group:
		var choice:=slot%3
		# A suit includes a helmet and a buckler. The latter stays slung
		# when both hands are busy with a bow. Only swap for an upgrade.
		if id not in armor and armor.size()<total(1): armor.append(id)
		if id not in bows and id not in swords:
			if choice==0 and bows.size()<total(2):
				if id in spears: spears.remove_at(spears.find(id))
				bows.append(id)
			elif choice!=2 and swords.size()<total(3) and id in armor:
				if id in spears: spears.remove_at(spears.find(id))
				swords.append(id)
			elif id not in spears and spears.size()<total(0): spears.append(id)
			elif id not in spears and bows.size()<total(2): bows.append(id)
		t.people[id].gear=kit(id)
		slot+=1

func kit(id:int) -> int:
	return (1 if id in spears else 0)+(18 if id in armor else 0)+(4 if id in bows else 0)+(8 if id in swords else 0)

func release(t,id:int,destroyed:=false):
	for k in 4:
		var group:=holders(k)
		var index:=group.find(id)
		if index<0: continue
		group.remove_at(index)
		if destroyed:
			if k<2: lost[k]+=1
			else: broken[k-2]+=1
	t.people[id].gear=0

func valid(t,net) -> bool:
	if progress.size()!=NAMES.size() or project< -1 or project>=progress.size(): return false
	for k in progress.size():
		if progress[k]<0 or progress[k]>100 or (progress[k]>0 and progress[k]<100)!=(project==k): return false
	if progress[LAMELLAR]>0 and not known(FLINT): return false
	if progress[DRILL]>0 and (not known(LAMELLAR) or made.x<2 or made.y<2): return false
	if order< -1 or order>3: return false
	if order>=0 and (not unlocked(order) or t.trades.crafter<0): return false
	var weapons:={}
	for k in 4:
		var missing:=lost[k] if k<2 else broken[k-2]
		if total(k)<0 or total(k)>maxi(CAP,t.people.size()) or missing<0 or missing>fallen.size(): return false
		if total(k)+missing>0 and not unlocked(k): return false
		if k>=2 and (total(k)+missing>0 or order==k) and t.wards.yard==t.Site.NONE: return false
		var ids:=holders(k)
		if ids.size()>total(k): return false
		for i in ids.size():
			var id:=ids[i]
			if ids.find(id)!=i: return false
			if id<0 or id>=t.people.size() or t.people[id].village!=t.number: return false
			if not t.people[id].alive: return false
			if k!=1:
				if weapons.has(id): return false
				weapons[id]=true
			if k==3 and id not in armor: return false
			if t.people[id].service.unit or t.people[id].task==t.TRAIN: continue
			if net.mode!=net.WAR or net.leg==net.GATHER: return false
			if id not in net.party and id not in net.campaign.defenders: return false
	if fallen.size()>t.family.deaths: return false
	for i in fallen.size():
		var id:=fallen[i]
		if id<0 or id>=t.people.size() or fallen.find(id)!=i: return false
		var p=t.people[id]
		if p.village!=t.number or p.alive or p.age<18 or p.age>=p.lifespan: return false
	return true
