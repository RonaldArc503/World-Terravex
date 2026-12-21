extends RefCounted
const Network=preload("res://simulation/routes.gd")
const LIMIT:=360
const DIRECTIONS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,
	Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]

# Multi-source propagation in integer cost buckets. The atlas is paused, so
# the result can be discarded on close. Never change pathfinding or occupancy.
static func survey(network:Network) -> PackedInt32Array:
	var owner:=PackedInt32Array()
	if network.towns.is_empty(): return owner
	var nav:=network.towns[0].nav
	var basin:=network.towns[0].eco.map
	var power:=PackedInt32Array()
	var buckets:Array[Array]=[]
	for n in LIMIT+1: buckets.append([])
	owner.resize(nav.area.get_area())
	owner.fill(-1)
	power.resize(owner.size())
	var realms:=network.realms
	for i in realms.seats.size():
		var t:=network.towns[i]
		if t.living.is_empty(): continue
		var strength:=mini(LIMIT,3*(24+2*t.living.size()+3*t.completed+(8 if realms.joined(i) else 0)))
		var index:=nav.index(t.site.store)
		power[index]=strength
		owner[index]=i
		buckets[strength].append(t.site.store)
	for strength in range(LIMIT,0,-1):
		for cell:Vector2i in buckets[strength]:
			var src:=nav.index(cell)
			if strength!=power[src]: continue
			for dir:Vector2i in DIRECTIONS:
				var c:=cell+dir
				if not nav.area.has_point(c): continue
				var dst:=nav.index(c)
				if nav.costs[dst]<=0. or (nav.bank[src]!=nav.bank[dst] and nav.bank[src]!=0 and nav.bank[dst]!=0): continue
				var diagonal:=dir.x!=0 and dir.y!=0
				if diagonal:
					var side_x:=nav.index(Vector2i(c.x,cell.y))
					var side_y:=nav.index(Vector2i(cell.x,c.y))
					if nav.costs[side_x]<=0. or nav.costs[side_y]<=0.: continue
				if power[dst]>=strength-5: continue
				var terrain:=nav.grade_at[dst]*16.+basin.forest[basin.index(c.x,c.y)]*9.
				var energy:=strength-(7 if diagonal else 5)-roundi(terrain)
				if energy<=power[dst]: continue
				power[dst]=energy
				owner[dst]=owner[src]
				buckets[energy].append(c)
	return owner
