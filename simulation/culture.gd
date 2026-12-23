extends RefCounted

const Trades=preload("res://simulation/trades.gd")
const Coast=preload("res://simulation/coast.gd")
const NONE:=Vector2i(999,999)
const GROUPS:=["Espigas de oro","Gente del aliso","Manos de roca","Pueblo del junco"]
const FAITHS:=["Sol de la siega","Árbol de la vida","Ancestros de piedra","Espíritu del río"]
const RITES:=["Danza del grano","Noche de las brasas","Vigilia ancestral","Canto del agua"]
const STYLES:=["Madera y paja","Vigas talladas","Torres y tejas"]
const COLORS:=[Color("bc4726"),Color("41814b"),Color("695384"),Color("218481")]
const COST:=[Vector2i(2,1),Vector2i(6,0),Vector2i(1,4)]
const FIELDS:=[&"group",&"faith",&"rites",&"devotion",&"style",&"fire",&"dock",&"statue",&"last_rite"]
# Heraldry is derived from the current capital. Customs and faith stay local.
var livery:=Color("ffce78")
var group:=-1
var faith:=-1
var rites:=0
var devotion:=0
var style:=0
var fire:=NONE
var dock:=NONE
var statue:=NONE
var last_rite:=-1

func nombre() -> String:
	return GROUPS[group] if group>=0 else "En formación"

func creencia() -> String:
	return FAITHS[faith] if faith>=0 else "Sin culto común"

func rito() -> String:
	return RITES[faith] if faith>=0 else "Por descubrir"

func materials() -> Vector2i:
	var total:=Vector2i.ZERO
	if fire!=NONE: total+=COST[0]
	if dock!=NONE: total+=COST[1]
	if statue!=NONE: total+=COST[2]
	return total

func _choose(t,net,spiritual:bool) -> int:
	var map=t.eco.map
	var plaza:Vector2i=t.site.store
	var j:int=map.index(plaza.x,plaza.y)
	var weights:=[roundi(map.fertility[j]*18.),roundi(map.forest[j]*18.),roundi(map.minerals[j]*18.),maxi(0,18-roundi(plaza.distance_to(t.site.water)))]
	for p in t.living:
		match p.trade:
			Trades.FARM: weights[0]+=3
			Trades.WOOD,Trades.FRUIT: weights[1]+=3
			Trades.BUILD,Trades.STONE: weights[2]+=3
			Trades.HAUL: weights[3]+=3
	if spiritual:
		weights[0]+=mini(10,t.grain/2)
		weights[1]+=mini(10,t.family.births)
		weights[2]+=mini(10,t.family.deaths*2)
		weights[3]+=mini(10,t.watered/8)
		weights[group]+=6
	# Prefer a distinct identity over duplicating a neighbouring tradition.
	for other in net.towns:
		var existing:int=other.culture.faith if spiritual else other.culture.group
		if existing>=0: weights[existing]-=60
	var best:=0
	for k in weights.size():
		weights[k]+=hash(Vector3i(map.world_seed,plaza.x,plaza.y+k+(7 if spiritual else 0)))%10
		if weights[k]>weights[best]: best=k
	return best

func _site(t,net,anchor:=NONE,spaced:Array=[]) -> Vector2i:
	var nav=t.nav
	var center:Vector2i=t.site.store if anchor==NONE else anchor
	var region:int=nav.regions[nav.index(center)]
	# Historical footfall marks nearly every cell in a mature village. Protect
	# streets, swept diagonal corners and entrances; reuse other plaza tiles.
	var protected:Dictionary[Vector2i,bool]={}
	for road in net.roads:
		var last:=Vector2i(road[0])
		for p in road:
			var q:=Vector2i(p)
			protected[q]=true
			protected[Vector2i(q.x,last.y)]=true
			protected[Vector2i(last.x,q.y)]=true
			last=q
	for other in net.towns:
		protected[other.site.store]=true
		protected[other.site.water]=true
		for h in other.huts: protected[h.door]=true
		for f in other.fields: protected[f.gate]=true
		if other.crossing.span!=Vector2i.ZERO:
			for i in range(other.crossing.span.x,other.crossing.span.y+1):
				protected[Vector2i(i,other.crossing.row)]=true
	for radius in range(1,15):
		for x in range(-radius,radius+1):
			for y in range(radius,-radius-1,-1):
				if absi(x)!=radius and absi(y)!=radius: continue
				var c:=center+Vector2i(x,y)
				if not nav.walkable(c) or nav.streets.has(c) or protected.has(c) or nav.regions[nav.index(c)]!=region: continue
				if nav.occupied[nav.index(c)]!=0 or not nav.layout.fits(c): continue
				if nav.grade_at[nav.index(c)]>.32 or t.eco.map.distance_to_bank(c.x,c.y)<3.: continue
				if fire!=NONE and c.distance_squared_to(fire)<5: continue
				var near:=false
				for existing:Vector2i in spaced:
					if c.distance_squared_to(existing)<64: near=true
				if near: continue
				# Keep an eight-cell ring clear during siting. A new single-cell
				# obstruction cannot then cut a road or separate the population.
				var clear:=true
				for d:Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
					if not nav.walkable(c+d):
						clear=false
						break
				if not clear: continue
				nav.clearings.erase(c)
				nav.block(c,true)
				nav.layout.add(c,Vector2i.ONE)
				return c
	return NONE

func _build(t,net) -> String:
	if t.depot<0: return ""
	var free:Vector2i=t.trades._free(t)
	# A growing island often always has a new house in progress. Keep a
	# building reserve, but allow the harbour in parallel with housing.
	if dock==NONE and Coast.is_sea(t.eco.map) and t.lodge>=0 and free.x>=COST[1].x+4:
		var bank:=Coast.shore(t,net)
		if bank!=NONE:
			dock=bank
			t.stock-=COST[1]
			t.nav.layout.add(bank,Vector2i.ONE,t.nav.layout.SHORE)
			t.nav.streets[bank]=true
			t.nav.clearings[bank]=true
			t.eco.sounds.emit(t.eco.sounds.WOOD,dock)
			return "Muelle de costa"
	if t.completed<t.huts.size(): return ""
	for k in 3:
		var cost:Vector2i=COST[k]
		if free.x<cost.x+4 or free.y<cost.y: continue
		var title:=""
		match k:
			0:
				if fire!=NONE: continue
				fire=_site(t,net)
				if fire==NONE: continue
				title="Fogata"
			1:
				if dock!=NONE or t.lodge<0 or t.inland(): continue
				var water:Vector2i=t.site.water
				var blocked:=false
				for other in net.towns:
					if other.culture.dock!=NONE and other.culture.dock.distance_to(water)<8.: blocked=true
					if other.crossing.span!=Vector2i.ZERO and absi(other.crossing.row-water.y)<3: blocked=true
				if blocked: continue
				dock=water
				t.eco.sounds.emit(t.eco.sounds.WOOD,dock)
				title="Muelle"
			2:
				if statue!=NONE or t.lodge<0 or devotion<50 or rites<3: continue
				statue=_site(t,net)
				if statue==NONE: continue
				title="Estatua"
		t.stock-=cost
		return title
	return ""

func advance(t,net):
	if t.completed<2 or t.living.is_empty(): return
	var now:int=t.family.clock
	var prefix:String=net.realms.place_name(t.number)+" · "
	if group<0:
		group=_choose(t,net,false)
		net.realms.record(now,prefix+nombre())
	if faith<0 and t.depot>=0:
		faith=_choose(t,net,true)
		net.realms.record(now,prefix+creencia())
	var work:=_build(t,net)
	if not work.is_empty():
		t._event(work)
		net.realms.record(now,prefix+work)
	if faith<0: return
	if fire!=NONE and t.pantry+t.grain>t.held_meals+t.held_grain:
		rites+=1
		last_rite=now
		devotion=mini(100,devotion+6+(4 if statue!=NONE else 0)+(3 if dock!=NONE and faith==3 else 0))
		if rites==1: net.realms.record(now,prefix+rito())
		# The shared rest helps neighbours at the hearth, never distant troops.
		for p in t.living:
			if not p.booked and p.cell.distance_squared_to(fire)<=9:
				p.energy=minf(1.,p.energy+devotion*.001)
	else: devotion=maxi(0,devotion-4)
	var old:=style
	if style==0 and t.lodge>=0 and rites>=2: style=1
	if style==1 and statue!=NONE and t.tech.known(t.tech.PULLEY) and devotion>=65: style=2
	if old!=style: net.realms.record(now,prefix+STYLES[style])

func valid(t,net) -> bool:
	if group< -1 or group>=GROUPS.size() or faith< -1 or faith>=FAITHS.size(): return false
	if group>=0 and t.completed<2: return false
	if faith>=0 and (group<0 or t.depot<0): return false
	if style<0 or style>=STYLES.size() or devotion<0 or devotion>100 or rites<0: return false
	if last_rite< -1 or last_rite>t.family.clock or (last_rite==-1)!=(rites==0): return false
	if rites>t.family.clock/t.Family.YEAR or (rites>0 and fire==NONE): return false
	if style>=1 and (t.lodge<0 or rites<2): return false
	if style==2 and (statue==NONE or not t.tech.known(t.tech.PULLEY)): return false
	if dock!=NONE:
		if t.lodge<0: return false
		if Coast.is_sea(t.eco.map):
			if not t.nav.area.has_point(dock) or not t.nav.clearings.has(dock): return false
		elif dock!=t.site.water: return false
	if statue!=NONE and (statue==fire or rites<3 or t.lodge<0): return false
	if faith<0 and (dock!=NONE or devotion>0 or fire!=NONE): return false
	for c:Vector2i in [fire,statue]:
		if c==NONE: continue
		if not t.nav.area.has_point(c) or not t.nav.obstacles.has(c) or t.nav.clearings.has(c): return false
		if t.eco.trees.has(c) or t.eco.stones.has(c): return false
		for other in net.towns:
			if other!=t and c in [other.culture.fire,other.culture.statue]: return false
			for h in other.huts:
				if Rect2i(h.origin,t.Plan.SIZES[h.kind]).has_point(c): return false
			for f in other.fields:
				if Rect2i(f.origin,t.Plan.SIZES[t.Plan.FIELD]).has_point(c): return false
	return true
