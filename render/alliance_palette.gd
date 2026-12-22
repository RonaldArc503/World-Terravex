extends RefCounted

# Diplomatic overlay only. Never rewrite flags, liveries or the save palette.
const Realms=preload("res://simulation/realms.gd")
var colors:=PackedColorArray()
var enabled:=false
var signature:=PackedInt32Array()

const SKY:=Color("55d9ff")
const FOE:=Color("ff393a")
const CROWN:=Color("ffdf83")
var focus:=-1
var hostile:=false
var contacts:Dictionary={}
var shields:Dictionary={}

func sync(net,active:bool,selected:=-1,foes:=false) -> bool:
	var grid=net.territory
	var r:Realms=net.realms
	contacts.clear()
	shields.clear()
	for k in r.ties:
		if r.seats[k.x].capital!=k.x or r.seats[k.y].capital!=k.y: continue
		if net.strategy.enemies.has(k) or r.ties[k].score<Realms.ALLY: continue
		shields[k.x]=true
		shields[k.y]=true
	var prior:=focus
	focus=selected if (active or foes) and selected>=0 and selected<r.seats.size() else -1
	hostile=foes
	if focus>=0:
		var root:int=r.seats[focus].capital
		var next:PackedColorArray=grid.colors.duplicate()
		for i in r.seats.size():
			var cap:int=r.seats[i].capital
			var k:=r.pair(cap,root)
			if cap==root:
				next[i]=CROWN if foes else SKY
			elif (net.strategy.enemies.has(k) if foes else (not net.strategy.enemies.has(k) and r.ties[k].score>=Realms.ALLY)):
				next[i]=FOE if foes else SKY
				contacts[cap]=true
			else: next[i]=grid.colors[cap].darkened(.39)
		var changed:bool=colors!=next or prior!=focus
		colors=next
		enabled=true
		signature.clear()
		return changed
	if not active:
		var changed:=enabled
		enabled=false
		colors=grid.colors
		return changed
	var key:PackedInt32Array=grid.crowns.duplicate()
	var bonds:Array[Vector3i]=[]
	var veto:Array[Vector2i]=[]
	for pair:Vector2i in r.ties:
		if r.seats[pair.x].capital!=pair.x or r.seats[pair.y].capital!=pair.y: continue
		var score:int=r.ties[pair].score
		if net.strategy.enemies.has(pair) or score<=Realms.RIVAL:
			veto.append(pair)
			key.append_array([pair.x,pair.y,-1])
		elif score>=Realms.ALLY:
			bonds.append(Vector3i(pair.x,pair.y,score))
			key.append_array([pair.x,pair.y,score])
	if enabled and key==signature: return false
	signature=key
	enabled=true
	# If two enemies share an ally, honour its strongest ties first.
	# Break ties by founding order so reloading keeps the same colours.
	bonds.sort_custom(func(a,b): return a.z>b.z if a.z!=b.z else a<b)
	var groups:PackedInt32Array=grid.crowns.duplicate()
	for link in bonds:
		var low:=mini(groups[link.x],groups[link.y])
		var high:=maxi(groups[link.x],groups[link.y])
		if low==high: continue
		var conflict:=false
		for pair in veto:
			if (groups[pair.x]==low and groups[pair.y]==high) or (groups[pair.x]==high and groups[pair.y]==low):
				conflict=true
				break
		if conflict: continue
		for i in groups.size():
			if groups[i]==high: groups[i]=low
	var next:PackedColorArray=grid.colors.duplicate()
	var used:={}
	for i in groups.size():
		var leader:=groups[i]
		# A province may predate its current capital.
		if not used.has(leader):
			var swatches:=used.values()
			var ink:Color=grid.colors[leader]
			var distance:=_distance(ink,swatches)
			# Prefer the most distinct founding colour already in the bloc.
			for member in groups.size():
				if groups[member]!=leader or grid.crowns[member]!=member: continue
				var contrast:=_distance(grid.colors[member],swatches)
				if contrast>distance:
					ink=grid.colors[member]
					distance=contrast
			if distance<.18: ink=_contrast(swatches,ink,distance)
			used[leader]=ink
		next[i]=used[leader]
	var changed:=next!=colors
	colors=next
	return changed

# Old worlds can exhaust the founding palette. Pick the most distinct
# remaining swatch for any duplicate, including non-neighbouring enemies.
func _distance(candidate:Color,used:Array) -> float:
	var nearest:=INF
	for ink:Color in used:
		var diff:=Vector3(candidate.r-ink.r,candidate.g-ink.g,candidate.b-ink.b)
		nearest=minf(nearest,diff.length_squared())
	return nearest

func _contrast(used:Array,result:Color,best:float) -> Color:
	for k in range(32,96+used.size()):
		var candidate:=Realms.tint(k)
		if k%2==0: candidate=candidate.darkened(.25)
		var nearest:=_distance(candidate,used)
		if nearest>best:
			result=candidate
			best=nearest
	return result
