extends RefCounted

# The same setback applies in either construction order, even across a border.
# A single mask per cell lets a survey reject a lot without scanning every town.
const HOUSE:=1
const FIELD:=2
const MILL:=4
const SHORE:=8
const TYPES:=[HOUSE,FIELD,MILL,SHORE]
# A curtain survey only needs the SHORE mask in the vicinity of its anchors.
var survey:=Rect2i()
var reserved:Dictionary[Vector2i,int]={}

static func gap(a:int,b:int) -> int:
	if a==MILL or b==MILL: return 4
	if a in [FIELD,SHORE] or b in [FIELD,SHORE]: return 2
	return 3

func add(origin:Vector2i,size:Vector2i,kind:=HOUSE):
	var box:=Rect2i(origin,size)
	if survey.has_area() and not survey.intersects(box.grow(4)): return
	for other:int in TYPES:
		if survey.has_area() and other!=SHORE: continue
		var buffer:=box.grow(gap(kind,other))
		for y in range(buffer.position.y,buffer.end.y):
			for x in range(buffer.position.x,buffer.end.x):
				var c:=Vector2i(x,y)
				reserved[c]=reserved.get(c,0)|other

func fits(origin:Vector2i,size:=Vector2i.ONE,kind:=HOUSE) -> bool:
	for y in size.y:
		for x in size.x:
			if reserved.get(origin+Vector2i(x,y),0)&kind: return false
	return true

func bridge(ends:Vector2i,z:int,place:=false) -> bool:
	var start:=Vector2i(ends.x-1,z)
	var size:=Vector2i(ends.y-ends.x+3,1)
	if place: add(start,size,SHORE)
	return fits(start,size,SHORE) if not place else true

func rebuild(towns:Array,skip_walls:=-1):
	reserved.clear()
	for t in towns:
		if t.site.store==t.Site.NONE: continue
		add(t.site.store,Vector2i.ONE,SHORE)
		add(t.site.water,Vector2i.ONE,SHORE)
		if t.culture.dock!=t.Site.NONE and t.culture.dock!=t.site.water:
			add(t.culture.dock,Vector2i.ONE,SHORE)
		if t.crossing.span!=Vector2i.ZERO: bridge(t.crossing.span,t.crossing.row,true)
		if t.crossing.seaway: t.crossing.seaway.protect(self)
		if t.number!=skip_walls:
			for g in t.works.gates: t.works.protect(self,g)
		for h in t.huts: add(h.origin,t.Plan.SIZES[h.kind])
		for f in t.fields: add(f.origin,t.Plan.SIZES[t.Plan.FIELD],FIELD)
		for c in [t.culture.fire,t.culture.statue]+t.wards.wells+t.wards.towers:
			if c!=t.Site.NONE: add(c,Vector2i.ONE)
		if t.wards.yard!=t.Site.NONE: add(t.wards.yard-Vector2i(2,1),Vector2i(5,3))
		for i in t.mill.sites.size():
			add(t.mill.sites[i],t.Plan.SIZES[t.Plan.MILL+i],MILL if i==0 else HOUSE)
