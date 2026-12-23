extends RefCounted

# Stable indices into the existing settlement. Assets are not removed on ruin.
enum {HOUSE, CROP, MILL, TOWER, BARRACKS, BRIDGE, GATE, WELL, HEARTH, STATUE, DOCK}
const LABELS:=["Edificio","Cultivo","Taller","Torre","Cuartel","Puente","Muralla","Pozo","Hoguera","Monumento","Muelle"]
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

func leveled(kind:int,i:=0) -> bool:
	if sites.is_empty(): return false
	var d=sites.get(Vector2i(kind,i))
	return d!=null and d.get("leveled",false)

func targets(t,civic:=false,construction:=false) -> Array:
	var all:=[]
	for i in t.huts.size():
		if construction or t.huts[i].stage==4: all.append(Vector2i(HOUSE,i))
	for i in t.fields.size(): all.append(Vector2i(CROP,i))
	for i in (t.mill.sites.size() if construction else t.mill.completed): all.append(Vector2i(MILL,i))
	for i in t.wards.towers.size(): all.append(Vector2i(TOWER,i))
	if t.wards.yard!=t.Site.NONE: all.append(Vector2i(BARRACKS,0))
	if t.crossing.exists(): all.append(Vector2i(BRIDGE,0))
	for i in t.works.gates.size():
		if construction or t.works.gates[i].level: all.append(Vector2i(GATE,i))
	if civic:
		for i in t.wards.wells.size(): all.append(Vector2i(WELL,i))
		if t.culture.fire!=t.Site.NONE: all.append(Vector2i(HEARTH,0))
		if t.culture.statue!=t.Site.NONE: all.append(Vector2i(STATUE,0))
		if t.culture.dock!=t.Site.NONE: all.append(Vector2i(DOCK,0))
	return all

func point(t,k:Vector2i) -> Vector3:
	match k.x:
		HOUSE: return t.huts[k.y].base
		CROP: return t.fields[k.y].base
		MILL: return t.mill.base(t,k.y)
		TOWER: return t.point(t.wards.towers[k.y])
		BARRACKS: return t.point(t.wards.yard)
		WELL: return t.point(t.wards.wells[k.y])
		HEARTH: return t.point(t.culture.fire)
		STATUE: return t.point(t.culture.statue)
		DOCK: return t.point(t.culture.dock)
		BRIDGE: return t.crossing.center(t)
		_: return t.point(t.works.gates[k.y].cell)

func footprint(t,k:Vector2i) -> Rect2i:
	match k.x:
		HOUSE:
			var h=t.huts[k.y]
			return Rect2i(h.origin,t.Plan.SIZES[h.kind])
		CROP: return Rect2i(t.fields[k.y].origin,t.Plan.SIZES[t.Plan.FIELD])
		MILL: return Rect2i(t.mill.sites[k.y],t.Plan.SIZES[t.Plan.MILL+k.y])
		BARRACKS: return Rect2i(t.wards.yard-Vector2i(2,1),Vector2i(5,3))
		BRIDGE:
			if t.crossing.seaway: return t.crossing.seaway.bounds.grow(-1)
			var span:Vector2i=t.crossing.span
			return Rect2i(span.x,t.crossing.row,span.y-span.x+1,1)
		GATE:
			var g:Dictionary=t.works.gates[k.y]
			var side:Vector2i=t.works.side(g)
			var rect:=Rect2i(g.cell,Vector2i.ONE)
			for cell in t.works.wall(g)+[g.cell-side,g.cell+side]: rect=rect.expand(cell)
			return rect
	var p:=point(t,k)
	return Rect2i(roundi(p.x),roundi(p.z),1,1)

# Distance to the first occupied cell. A bridge or curtain may cross the
# blast even when its centre is outside the circle.
func blast_distance(t,k:Vector2i,c:Vector2i) -> float:
	match k.x:
		BRIDGE:
			var project=t.crossing.seaway
			if project:
				var distance:=INF
				for i in project.line.size():
					if i<=project.laid.x or i>=project.line.size()-1-project.laid.y:
						distance=minf(distance,c.distance_to(project.line[i]))
				return distance
			var span:Vector2i=t.crossing.span
			return c.distance_to(Vector2i(clampi(c.x,span.x,span.y),t.crossing.row))
		GATE:
			var g:Dictionary=t.works.gates[k.y]
			var side:Vector2i=t.works.side(g)
			var nearest:=c.distance_to(g.cell)
			for cell in t.works.wall(g)+[g.cell-side,g.cell+side]:
				nearest=minf(nearest,c.distance_to(cell))
			return nearest
		DOCK:
			var dock:Vector2i=t.culture.dock
			var end:Vector2=t.port.berth(t)
			return Vector2(c).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(c),Vector2(dock),end))
	var rect:=footprint(t,k)
	return c.distance_to(c.clamp(rect.position,rect.end-Vector2i.ONE))

func exposure(t,k:Vector2i,patch:Dictionary) -> float:
	if k.x==BRIDGE and t.crossing.seaway:
		return 0. if t.crossing.seaway.suitable(t) else 1.
	var lot:=footprint(t,k)
	var worst:=0.
	for y in range(lot.position.y,lot.end.y):
		for x in range(lot.position.x,lot.end.x):
			var c:=Vector2i(x,y)
			if not patch.has(c) or not t.nav.area.has_point(c): continue
			if k.x==BRIDGE and x!=lot.position.x and x!=lot.end.x-1:
				if not t.eco.map.edits.cells.has(c): continue
				if t.eco.map.edits.depth_at(t.eco.map,c)>0.: continue
			if k.x==GATE and blast_distance(t,k,c)>.01: continue
			var depth:float=t.eco.map.edits.depth_at(t.eco.map,c)
			if depth>0.: worst=maxf(worst,depth)
			elif t.nav.costs[t.nav.index(c)]==0.: return 1.
	return worst

# Keep the lot and its accounting for reconstruction. A second blast can
# clear a pre-existing ruin without counting another destroyed building.
func level(t,k:Vector2i):
	if k.x==BRIDGE: t.crossing.forget_gaps(t)
	if leveled(k.x,k.y) and sites[k].hp==0: return
	strike(t,k,100,false)
	sites[k].leveled=true
	sites[k].rebuilding=false
	if k.x==GATE and t.works.alarm==k.y:
		var gate:Dictionary=t.works.gates[k.y]
		for j in range(-1,2): t.nav.barred.erase(gate.cell+t.works.side(gate)*j)
		t.works.alarm=-1
		t.works.closed_at=-1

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

func collapse_bridge(t,sim):
	var work=t.crossing.seaway
	if not work or work.broken: return
	var damage=sites.get(Vector2i(BRIDGE,0))
	if not damage or damage.hp>0: return
	work.ruin(t)
	var patch:={}
	for c in work.line: patch[c]=true
	load("res://simulation/terrain_response.gd").apply(sim,patch)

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
		if not t.nav.altered.is_empty() and exposure(t,k,t.nav.altered)>0.: continue
		if d.get("leveled",false) and not t.eco.map.craters.depth.is_empty():
			var at:=point(t,k)
			if t.eco.map.craters.depth.has(Vector2i(roundi(at.x),roundi(at.z))): continue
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
	var all:=targets(t,true,true)
	for k in sites:
		var d=sites[k]
		if k not in all or not d is Dictionary or not d.get("repair") is bool or not d.get("rebuilding") is bool: return false
		for field in ["hp","fire","since"]:
			if not d.get(field) is int or d[field]<0: return false
		if d.hp>=100 or d.fire>90 or d.since>t.tick: return false
		if not d.get("leveled",false) is bool or not d.get("scattered",false) is bool: return false
		if not d.get("damp_until",0) is int or d.get("damp_until",0)>t.tick+180: return false
	return true
