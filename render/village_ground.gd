extends RefCounted

const Town=preload("res://simulation/settlement.gd")
# All towns draw into the same map. R is foot traffic, G up to .46 is
# meadow (.5 and above reserved for occupied lots), B is the road surface,
# A counts overlapping ruins. Painting a new district must preserve all four.
const MEADOW:=.46
const TRAIL:=.21
var layout:=Vector4i(-1,-1,-1,-1)
var progress:=-1
var finish:Dictionary[Vector2i,int]={}

# Grow the verge with each new lot, fading back into the native biome.
func meadow(paths:Image,center:Vector2i,radius:int):
	var bounds:=Rect2i(Vector2i.ZERO,paths.get_size())
	var origin:=center+paths.get_size()/2
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var pos:=origin+Vector2i(x,y)
			var d2:=x*x+y*y
			if d2>=radius*radius or not bounds.has_point(pos): continue
			var pixel:=paths.get_pixelv(pos)
			var green:=MEADOW*(1.-smoothstep(.26,1.,float(d2)/(radius*radius)))
			if pixel.g>=green: continue
			pixel.g=green
			paths.set_pixelv(pos,pixel)

# Earlier milestones take precedence at shared junctions. Store the layout
# independently of research so a new invention does not repeat pathfinding.
func _square(t:Town,center:Vector2i,radius:int,first:int):
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var d2:=x*x+y*y
			if d2>radius*radius: continue
			var c:=center+Vector2i(x,y)
			if not t.nav.walkable(c) or t.nav.bank[t.nav.index(c)]==0: continue
			var stage:=first+roundi(144.*d2/(radius*radius))
			finish[c]=mini(finish.get(c,300),stage)

func _street(t:Town,door:Vector2i,first:int):
	var store:=t.site.store
	for step in t.nav.expedition(store,door):
		var c:=Vector2i(step)
		var distance:=c.distance_to(store)
		if t.nav.bank[t.nav.index(c)]==0: continue
		var stage:=first+roundi(distance*4.)
		finish[c]=mini(finish.get(c,300),stage)

func _plan(t:Town):
	finish.clear()
	_square(t,t.site.store,3,104)
	for c in [t.culture.fire,t.culture.statue]:
		if c==Town.Site.NONE: continue
		_square(t,c,2,136)
		_street(t,c,141)
	for c in t.wards.wells:
		_square(t,c,1,129)
		_street(t,c,166)
	for h in t.huts:
		if h.stage!=4: continue
		var home:=h.kind in [Town.SHELTER,Town.HOUSE]
		_street(t,h.door,244 if home else 146)
		_square(t,h.door,1,277 if home else 194)
	for i in t.mill.completed:
		_street(t,t.mill.door(i),171)
		_square(t,t.mill.door(i),1,210)

func update(t:Town,paths:Image) -> bool:
	var landmarks:=int(t.culture.fire!=Town.Site.NONE)+2*int(t.culture.statue!=Town.Site.NONE)
	var state:=Vector4i(t.completed,t.mill.completed,t.wards.wells.size(),landmarks)
	var tech:=t.tech
	var development:=tech.progress[tech.FLINT]+tech.progress[tech.LAMELLAR]+tech.progress[tech.DRILL]
	if state==layout and development==progress: return false
	if state!=layout:
		layout=state
		_plan(t)
	progress=development
	var offset:=paths.get_size()/2
	for c in finish:
		# A new field or construction site may have occupied an old verge.
		if not t.nav.walkable(c): continue
		var at:=c+offset
		var pixel:=paths.get_pixelv(at)
		var stage:=finish[c]
		var paving:=smoothstep(stage-64.,stage,progress)
		pixel.b=maxf(pixel.b,lerpf(TRAIL,1.,paving))
		paths.set_pixelv(at,pixel)
	return true
