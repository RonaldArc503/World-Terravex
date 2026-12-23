extends RefCounted
# Permanent land uses. People contribute at their homes, never at their
# current path coordinate. The individual anchors keep their own strength.
const Town=preload("res://simulation/settlement.gd")
enum {CORE, HOME, FARM, PRODUCTION, OUTSKIRTS, BORDER}
const NAMES:=["Núcleo urbano","Zona residencial","Zona agrícola","Zona de producción","Periferia","Frontera exterior"]

static func families(t:Town) -> int:
	var count:=0
	for p in t.living:
		if p.partner>p.id: count+=1
	return count

static func buildings(t:Town) -> int:
	var count:=t.completed+t.mill.completed+t.wards.wells.size()+t.wards.towers.size()
	for c in [t.wards.yard,t.culture.dock,t.culture.fire,t.culture.statue]:
		if c!=t.Site.NONE: count+=1
	for g in t.works.gates:
		if g.level>0: count+=1
	return count+int(t.crossing.span!=Vector2i.ZERO or (t.crossing.seaway and t.crossing.seaway.complete()))

static func _add(sites:Dictionary,t:Town,c:Vector2i,zone:int,power:int):
	var n:=t.nav
	if not n.area.has_point(c): return
	var k:=n.index(c)
	if n.bank[k]==0 or n.costs[k]<=0.: return
	# An isolated bank cannot receive an outpost from across the river.
	if not n.altered.is_empty() or n.bank[k]!=n.bank[n.index(t.site.store)]:
		var home:=n.regions[n.index(t.site.store)]
		if home==0: return
		var reachable:=n.regions[k]==home
		for d:Vector2i in n.DIRS:
			if n.regions[n.index(c+d)]==home: reachable=true
		if not reachable: return
	var code:=(power<<16)|((t.number+1)<<3)|zone
	if code>sites.get(k,0): sites[k]=code

static func survey(t:Town,net) -> Dictionary:
	var sites:={}
	if t.living.is_empty(): return sites
	var residents:={}
	var couples:=0
	for p in t.living:
		var pair:=p.partner>p.id
		if pair: couples+=1
		residents[p.home]=residents.get(p.home,0)+1+int(pair)*2
	var size:=t.living.size()
	var reserves:=mini(10,(t.stock.x+t.stock.y+maxi(0,t.family._free_food(t)))/6)
	var support:=mini(28,size/3+couples)+reserves
	# Una reclamación legítima amplía el núcleo sin apropiarse de otra corona.
	if t.number<net.realms.seats.size():
		if net.realms.chief(t.number)>=0: support+=Town.Family.Rules.CHIEF_CLAIM
		if net.realms.crown_of(t.number)==t.number and net.realms.king(t.number)>=0:
			support+=Town.Family.Rules.KING_CLAIM
	_add(sites,t,t.site.store,CORE,45+support+mini(29,t.completed*3))
	for i in t.huts.size():
		var h:=t.huts[i]
		if h.stage<4 or t.damage.leveled(t.Damage.HOUSE,i): continue
		var home:=h.kind in [t.SHELTER,t.HOUSE]
		var kind:=HOME if home else (CORE if h.kind==t.LODGE else PRODUCTION)
		var power:=51+mini(24,3*residents.get(i,0)) if home else 64
		_add(sites,t,h.door,kind,power)
	for f in t.fields: _add(sites,t,f.gate,FARM,51+mini(8,f.harvests*2))
	for i in t.mill.completed: _add(sites,t,t.mill.door(i),PRODUCTION,72)
	for c in t.wards.wells+t.wards.towers+[t.wards.yard,t.culture.fire,t.culture.statue,t.culture.dock]:
		if c!=t.Site.NONE: _add(sites,t,c,CORE if c==t.culture.fire else PRODUCTION,57)
	for gate in t.works.gates:
		if gate.level>0: _add(sites,t,gate.cell,PRODUCTION,54+8*gate.level)
	# Repeated stone extraction can establish a working quarry. A single
	# visit to a rock cannot claim a remote site.
	for c:Vector2i in t.quarries.keys():
		var use:Vector2i=t.quarries[c]
		if t.tick-use.y>6*t.family.YEAR:
			t.quarries.erase(c)
		elif use.x>=3: _add(sites,t,c,PRODUCTION,44)
	# Local support instead of a uniform radius. Empty districts lose
	# reach when the population can no longer maintain their buildings.
	var groups:={}
	var width:=t.nav.area.size.x
	for key:int in sites:
		var tile:=Vector2i(key%width,key/width)/10
		groups[tile]=groups.get(tile,0)+1
	var staffed:=clampf(float(size)/maxi(1,t.completed*2),.45,1.)
	for key:int in sites:
		var tile:=Vector2i(key%width,key/width)/10
		var density:int=groups[tile]*3
		for d:Vector2i in t.nav.DIRS: density+=groups.get(tile+d,0)
		var tag:int=sites[key]
		var power:=mini(128,roundi(((tag>>16)+mini(22,density)+reserves/2)*staffed))
		sites[key]=(power<<16)|(tag&65535)
	# Extend developed neighbourhoods along paid road sections only. A
	# through road by itself cannot appropriate the opposite bank or plaza.
	var blocks:=groups.duplicate()
	for tile:Vector2i in groups:
		for d:Vector2i in t.nav.DIRS: blocks[tile+d]=1
	for section in t.works.sections:
		var path:PackedVector2Array=net.roads[section.x]
		var start:=section.y*t.works.SECTION
		for j in range(start,mini(start+t.works.SECTION,path.size()),3):
			var c:=Vector2i(path[j])
			if not blocks.has((c-t.nav.area.position)/10): continue
			var bank:=t.nav.bank[t.nav.index(c)]
			if bank!=t.nav.bank[t.nav.index(t.site.store)]:
				var established:=false
				for key:int in sites:
					if t.nav.bank[key]==bank and (sites[key]&7)!=OUTSKIRTS:
						established=true
						break
				if not established: continue
			_add(sites,t,c,OUTSKIRTS,31)
	return sites
