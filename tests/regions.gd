extends SceneTree

const Trails=preload("res://world/trails.gd")
const BOX:=Rect2i(-20,-18,40,36)
var errors:=0

# Compare incremental labels with a fresh flood fill. Every reachable cell
# must be in the same component, and no disconnected area may share its ID.
func inspect(nav:Trails):
	var filled:Dictionary[Vector2i,bool]={}
	var labels:Dictionary[int,bool]={}
	for z in range(BOX.position.y,BOX.end.y):
		for x in range(BOX.position.x,BOX.end.x):
			var c:=Vector2i(x,z)
			var expected:=nav.walkable(c)
			if expected!=(nav.regions[nav.index(c)]!=0): errors+=1
			if nav.whole.is_point_solid(c)==expected: errors+=1
			for grid in nav.windows.values():
				if grid.region.has_point(c) and grid.is_point_solid(c)==expected: errors+=1
			if not expected or filled.has(c): continue
			var label:=nav.regions[nav.index(c)]
			if labels.has(label): errors+=1
			labels[label]=true
			var cells:Array[Vector2i]=[c]
			filled[c]=true
			var count:=0
			while count<cells.size():
				var p:=cells[count]
				if nav.regions[nav.index(p)]!=label: errors+=1
				count+=1
				for step:Vector2i in Trails.DIRS:
					var next:=p+step
					if filled.has(next) or not nav.walkable(next): continue
					cells.append(next)
					filled[next]=true
			if count!=nav.sizes[label]: errors+=1
	for i in nav.sizes.size():
		if (nav.sizes[i]>0)!=labels.has(i): errors+=1

func _initialize():
	var nav:=Trails.new(Trails.Basin.new(31415))
	nav.costs.fill(0.)
	for x in range(BOX.position.x,BOX.end.x):
		nav.costs[nav.index(Vector2i(x,0))]=1.
	for z in range(BOX.position.y,BOX.end.y):
		nav.costs[nav.index(Vector2i(0,z))]=1.
	nav.build()
	nav.expedition(Vector2i.LEFT,Vector2i.RIGHT)
	nav.path(Vector2i.LEFT,Vector2i.RIGHT)
	nav.block(Vector2i.ZERO,true)
	inspect(nav)
	nav.block(Vector2i.ZERO,false)
	inspect(nav)
	# A flooded bridge keeps its historical region for old roads. The
	# route filter must reject both directions and reopen after repair.
	var bridge:=nav.index(Vector2i.ZERO)
	nav.costs[bridge]=0.
	nav.whole=null
	nav.windows.clear()
	if not nav.expedition(Vector2i.LEFT,Vector2i.RIGHT).is_empty(): errors+=1
	if not nav.expedition(Vector2i.RIGHT*2,Vector2i.LEFT*3).is_empty(): errors+=1
	if nav.expedition(Vector2i.LEFT,Vector2i.LEFT*3).is_empty(): errors+=1
	nav.costs[bridge]=1.
	nav.forget(Vector2i.ZERO)
	nav.whole.set_point_solid(Vector2i.ZERO,false)
	if nav.expedition(Vector2i.RIGHT,Vector2i.LEFT).size()!=3: errors+=1
	var rng:=RandomNumberGenerator.new()
	rng.seed=31415
	for i in 4000:
		var c:=Vector2i(rng.randi_range(BOX.position.x,BOX.end.x-1),rng.randi_range(BOX.position.y,BOX.end.y-1))
		if nav.costs[nav.index(c)]==0.:
			nav.costs[nav.index(c)]=1.
			nav.block(c,false)
		else: nav.block(c,nav.walkable(c))
		if nav.walkable(c): nav.path(c,c)
		if i%50==49: inspect(nav)
	print("REGIONES | cruce de cuatro ramas y 4000 cambios · ventanas ",nav.windows.size()," · errores ",errors)
	quit(1 if errors else 0)
