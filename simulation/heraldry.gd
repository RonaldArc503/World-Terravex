extends RefCounted

# The save grid stores local pigments forever. Crown identities can move
# to another seat without rewriting a single terrain cell or villager.
const Realms=preload("res://simulation/realms.gd")
const TITLES:=["Liga del Alba","Pacto de los Ríos","Concordia del Roble","Unión de los Valles","Liga del Norte","Pacto del Horizonte"]
var revision:=0
var show_original:=false
var colors:=PackedColorArray()
var _roots:=PackedInt32Array()
var _origins:=PackedColorArray()
var _names:=PackedStringArray()
var _groups:Dictionary={}
var _serial:=0
var _membership:Dictionary={}
var _last:=Vector4i(-1,-1,-1,-1)
var _original_view:=false
var _invalid:=true

func _root(i:int) -> int:
	return _roots[i] if i>=0 and i<_roots.size() else i

func visible(i:int) -> Color:
	return colors[i] if i>=0 and i<colors.size() else original(i)

func original(i:int) -> Color:
	var cap:=_root(i)
	return _origins[cap] if cap>=0 and cap<_origins.size() else Realms.tint(maxi(0,cap))

func kingdom_name(i:int) -> String:
	var cap:=_root(i)
	return _names[cap] if cap>=0 and cap<_names.size() else Realms.place_name(maxi(0,cap))

func alliance_name(i:int) -> String:
	var group:int=_membership.get(_root(i),-1)
	return _groups[group].title if _groups.has(group) else ""

func same_alliance(i:int,j:int) -> bool:
	return _membership.has(_root(i)) and _membership.get(_root(i))==_membership.get(_root(j))

func _inks() -> Array:
	var used:=Array(_origins)
	for row in _groups.values(): used.append(row.ink)
	return used

func _contrast(c:Color,inks:Array) -> float:
	var distance:=INF
	for other:Color in inks:
		var d:=Vector3(c.r-other.r,c.g-other.g,c.b-other.b)
		distance=minf(distance,d.length_squared())
	return distance

func _distinct(seed_id:int,inks:Array) -> Color:
	var best:=-1.
	var result:=Color.WHITE
	for j in 96:
		var candidate:=Color.from_hsv(fposmod((j+seed_id*97)*.618033989,.99999),.55+.14*(j%3),.72+.14*((j/3)%3))
		var score:=_contrast(candidate,inks)
		if score>best:
			result=candidate
			best=score
	return result

func _register(net):
	while _origins.size()<net.realms.seats.size():
		var i:=_origins.size()
		var c:Color=net.territory.colors[i] if i<net.territory.colors.size() else Realms.tint(i)
		var used:=_inks()
		if _contrast(c,used)<.035: c=_distinct(i,used)
		_origins.append(c)
		_names.append(Realms.place_name(i))

func relocate(net,old:int,to:int):
	_register(net)
	var previous:=_origins[old]
	var title:=_names[old]
	_origins[old]=_origins[to]
	_names[old]=_names[to]
	_origins[to]=previous
	_names[to]=title
	for row in _groups.values():
		var index:int=row.members.find(old)
		if index>=0: row.members[index]=to
	_invalid=true

func reborn(net,i:int):
	_register(net)
	_origins[i]=_distinct(i+net.towns[i].tick,_inks())
	_names[i]=Realms.place_name(i)
	_invalid=true

func _compatible(net,left:Array,right:Array) -> bool:
	for a in left:
		for b in right:
			var key:Vector2i=net.realms.pair(a,b)
			if net.strategy.enemies.has(key) or net.realms.ties[key].score<=Realms.RIVAL: return false
	return true

func _arrange(net):
	var r=net.realms
	var blocks:={}
	var leaders:={}
	var links:Array[Vector3i]=[]
	_roots.resize(r.seats.size())
	for i in r.seats.size():
		_roots[i]=r.crown_of(i)
		if _roots[i]!=i or net.towns[i].living.is_empty(): continue
		blocks[i]=[i]
		leaders[i]=i
	# Preserve established membership before considering a new cross-pact.
	_membership.clear()
	for id in _groups:
		for member in _groups[id].members: _membership[member]=id
	for k:Vector2i in r.ties:
		if not leaders.has(k.x) or not leaders.has(k.y) or net.strategy.enemies.has(k): continue
		var strength:int=r.ties[k].score
		if strength<Realms.ALLY: continue
		var existing:bool=_membership.has(k.x) and _membership[k.x]==_membership.get(k.y)
		links.append(Vector3i(k.x,k.y,strength+(200 if existing else 0)))
	links.sort_custom(func(a,b):return a.z>b.z if a.z!=b.z else a<b)
	for link in links:
		var a:int=leaders[link.x]
		var b:int=leaders[link.y]
		if a==b or not _compatible(net,blocks[a],blocks[b]): continue
		for member in blocks[b]:
			blocks[a].append(member)
			leaders[member]=a
		blocks.erase(b)
	var occupied:=_inks()
	var next:={}
	var keys:=blocks.keys()
	keys.sort_custom(func(a,b):return blocks[a].size()>blocks[b].size() if blocks[a].size()!=blocks[b].size() else a<b)
	for key in keys:
		var members:Array=blocks[key]
		if members.size()<2: continue
		members.sort()
		var id:=-1
		var votes:={}
		for member in members:
			var old:int=_membership.get(member,-1)
			if old<0 or next.has(old): continue
			votes[old]=votes.get(old,0)+1
			if id<0 or votes[old]>votes[id]: id=old
		if id<0:
			_serial+=1
			id=_serial
			var ink:=_distinct(id,occupied)
			occupied.append(ink)
			var title:String=TITLES[(id-1)%TITLES.size()]
			if id>TITLES.size(): title+=" "+str(1+(id-1)/TITLES.size())
			next[id]={"title":title,"ink":ink,"members":members}
		else:
			next[id]=_groups[id]
			next[id].members=members
	_groups=next
	_membership.clear()
	for id in _groups:
		for member in _groups[id].members: _membership[member]=id

func sync(net) -> bool:
	var r=net.realms
	var key:=Vector4i(r.revision,r.relations_revision,net.strategy.diplomacy_revision,r.seats.size())
	if not _invalid and key==_last and show_original==_original_view: return false
	var prior:=colors
	var before:=_membership.duplicate()
	if _invalid or key!=_last:
		_register(net)
		_arrange(net)
	_invalid=false
	_last=key
	_original_view=show_original
	var next:=PackedColorArray()
	for i in _roots.size():
		var alliance:int=_membership.get(_roots[i],-1)
		var ink:Color=original(i) if show_original or alliance<0 else _groups[alliance].ink
		next.append(ink)
		net.towns[i].culture.livery=ink
	if prior==next and before==_membership: return false
	colors=next
	revision+=1
	return true

func capture(net) -> Dictionary:
	sync(net)
	return {"version":1,"colors":_origins.duplicate(),"names":_names.duplicate(),"groups":_groups.duplicate(true),"serial":_serial}

func restore(net,data) -> bool:
	if data!=null:
		if not data is Dictionary or data.get("version")!=1 or not data.get("colors") is PackedColorArray or not data.get("names") is PackedStringArray: return false
		if not data.get("groups") is Dictionary or not data.get("serial") is int or data.serial<0: return false
		var n:int=net.realms.seats.size()
		if data.colors.size()!=n or data.names.size()!=n: return false
		var seen:={}
		for c:Color in data.colors:
			if not _valid(c) or seen.has(c): return false
			seen[c]=true
		for title in data.names:
			if title.is_empty() or title.length()>80: return false
		var assigned:={}
		for id in data.groups:
			var row=data.groups[id]
			if not id is int or id<1 or id>data.serial or not row is Dictionary: return false
			if not row.get("title") is String or row.title.is_empty() or row.title.length()>80: return false
			if not row.get("ink") is Color or not _valid(row.ink) or seen.has(row.ink): return false
			if not row.get("members") is Array or row.members.size()<2: return false
			seen[row.ink]=true
			for member in row.members:
				if not member is int or member<0 or member>=n or assigned.has(member): return false
				assigned[member]=true
		_origins=data.colors.duplicate()
		_names=data.names.duplicate()
		_groups=data.groups.duplicate(true)
		_serial=data.serial
	sync(net)
	return true

func _valid(c:Color) -> bool:
	return c.a==1. and c.r>=0. and c.r<=1. and c.g>=0. and c.g<=1. and c.b>=0. and c.b<=1.

