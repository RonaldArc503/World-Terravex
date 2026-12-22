extends RefCounted

# Stable indices into the existing settlement. Assets are not removed on ruin.
enum {HOUSE, CROP, MILL, TOWER, BARRACKS, BRIDGE, GATE}
const LABELS:=["Edificio","Cultivo","Taller","Torre","Cuartel","Puente","Muralla"]
var sites:Dictionary={}
var spent:=Vector2i.ZERO
var repaired:=0
var revision:=0

func available(kind:int,i:=0) -> bool:
	if sites.is_empty(): return true
	var d=sites.get(Vector2i(kind,i))
	return not d or (d.hp>35 and d.fire==0 and not d.rebuilding)

func state(d:Dictionary) -> String:
	if d.fire>0: return "Incendio"
	if d.rebuilding: return "Reconstrucción"
	if d.repair: return "En reparación"
	if d.hp==0: return "Ruinas"
	return "Daño grave" if d.hp<=35 else "Daño leve"

func targets(t) -> Array:
	var all:=[]
	for i in t.huts.size():
		if t.huts[i].stage==4: all.append(Vector2i(HOUSE,i))
	for i in t.fields.size(): all.append(Vector2i(CROP,i))
	for i in t.mill.completed: all.append(Vector2i(MILL,i))
	for i in t.wards.towers.size(): all.append(Vector2i(TOWER,i))
	if t.wards.yard!=t.Site.NONE: all.append(Vector2i(BARRACKS,0))
	if t.crossing.span!=Vector2i.ZERO: all.append(Vector2i(BRIDGE,0))
	for i in t.works.gates.size():
		if t.works.gates[i].level: all.append(Vector2i(GATE,i))
	return all

func point(t,k:Vector2i) -> Vector3:
	match k.x:
		HOUSE: return t.huts[k.y].base
		CROP: return t.fields[k.y].base
		MILL: return t.mill.base(t,k.y)
		TOWER: return t.point(t.wards.towers[k.y])
		BARRACKS: return t.point(t.wards.yard)
		BRIDGE: return t.crossing.center(t)
		_: return t.point(t.works.gates[k.y].cell)

func strike(t,k:Vector2i,force:int,ignite:bool):
	var d:Dictionary=sites.get(k,{"hp":100,"fire":0,"repair":false,"rebuilding":false,"since":0})
	d.hp=maxi(0,d.hp-force)
	d.since=t.tick
	d.repair=false
	if ignite and d.hp>0: d.fire=90
	if not d.hp: d.fire=0
	sites[k]=d
	revision+=1

func quench(t,k:Vector2i):
	sites[k].fire=0
	sites[k].damp_until=t.tick+180
	revision+=1

func raid(t,force:int) -> bool:
	var all:=targets(t)
	if all.is_empty(): return false
	var start:=hash(Vector2i(t.number,t.tick))%all.size()
	for i in all.size():
		var k:Vector2i=all[(start+i)%all.size()]
		if sites.has(k) and sites[k].hp==0: continue
		strike(t,k,clampi(20+force*3,25,68),(start+i+t.tick/10)%3==0)
		return true
	return false

func advance(t,danger:bool):
	if sites.is_empty() or t.tick%10!=0: return
	var workers:=0
	for p in t.living:
		if p.age>=18 and not p.service.unit and not p.booked and not p.service.alert: workers+=1
	for k:Vector2i in sites.keys():
		var d:Dictionary=sites[k]
		if d.fire>0:
			d.hp=maxi(0,d.hp-(5 if danger else 2))
			d.fire=maxi(0,d.fire-(10 if danger else 4)) if d.hp>0 else 0
			revision+=1
			continue
		if danger or workers<1 or t.tick-d.since<180 or t.tick%60!=0: continue
		if not d.repair:
			var cost:=Vector2i(3,2) if d.hp==0 else Vector2i(1,int(d.hp<40))
			var free:Vector2i=t.trades._free(t)
			if free.x<cost.x or free.y<cost.y: continue
			spent+=cost
			t.stock-=cost
			d.rebuilding=d.hp==0
			d.repair=true
		workers-=1
		d.hp+=12
		revision+=1
		if d.hp>=100:
			sites.erase(k)
			repaired+=1
			t._event("Restauración · "+LABELS[k.x])

func restore(row) -> bool:
	if not row is Array or row.size()!=3 or not row[0] is Dictionary or not row[1] is Vector2i or not row[2] is int: return false
	sites=row[0].duplicate(true)
	spent=row[1]
	repaired=row[2]
	return true

func valid(t) -> bool:
	if spent.x<0 or spent.y<0 or repaired<0: return false
	var all:=targets(t)
	for k in sites:
		var d=sites[k]
		if k not in all or not d is Dictionary or not d.get("repair") is bool or not d.get("rebuilding") is bool: return false
		for field in ["hp","fire","since"]:
			if not d.get(field) is int or d[field]<0: return false
		if d.hp>=100 or d.fire>90 or d.since>t.tick: return false
		if not d.get("damp_until",0) is int or d.get("damp_until",0)>t.tick+180: return false
	return true
