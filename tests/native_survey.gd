extends SceneTree

const Sim=preload("res://simulation/walkers.gd")
const Town=Sim.Settlement
const Trails=Town.Trails
var errors:=0
var script_us:=0
var native_us:=0
var hits:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

# Settlement._resource before scoring or claiming. A source is deliberately
# not marked seen, since several work positions can compete for the same tree.
func reference(nav:Trails,key:Vector4i,sources:Dictionary) -> PackedInt32Array:
	var start:=Vector2i(key.x,key.y)
	var pending:Array[Vector2i]=[start]
	var seen:Dictionary[Vector2i,bool]={}
	seen[start]=true
	var lo:=start
	var hi:=start
	var result:=PackedInt32Array([0,0,0,0])
	var i:=0
	while i<pending.size() and i<key.z:
		var pos:=pending[i]
		lo=lo.min(pos)
		hi=hi.max(pos)
		i+=1
		for dir:Vector2i in Town.Eco.NEAR:
			var c:=pos+dir
			if seen.has(c) or not nav.area.has_point(c): continue
			if nav.walkable(c):
				pending.append(c)
				seen[c]=true
				continue
			if absf(nav.heights[nav.index(c)]-nav.heights[nav.index(pos)])>1.1: continue
			if sources.has(c):
				result.append(c.x)
				result.append(c.y)
				result.append(pos.x)
				result.append(pos.y)
				result.append(i)
	result[0]=lo.x
	result[1]=lo.y
	result[2]=hi.x
	result[3]=hi.y
	return result

func compare(nav:Trails,key:Vector4i,sources:Dictionary,tick:int) -> PackedInt32Array:
	var before:=nav.native_surveys
	var start:=Time.get_ticks_usec()
	var expected:=reference(nav,key,sources)
	var prepared:=Time.get_ticks_usec()
	var actual:=nav.survey(key,sources,tick)
	script_us+=prepared-start
	native_us+=Time.get_ticks_usec()-prepared
	check(nav.native_surveys==before+1,"Recorrido nativo nuevo %s en paso %d"%[key,tick])
	if actual!=expected:
		var i:=0
		while i<mini(actual.size(),expected.size()) and actual[i]==expected[i]: i+=1
		check(false,"Recorrido %s en paso %d, diferencia en %d de %d frente a %d"%[key,tick,i,actual.size(),expected.size()])
	check(nav.survey(key,sources,tick)==actual and nav.native_surveys==before+1,"Reutilización por origen, presupuesto, recurso y paso")
	hits+=1
	return actual

func dense(nav:Trails) -> Dictionary:
	var sources:Dictionary[Vector2i,bool]={}
	var rng:=RandomNumberGenerator.new()
	rng.seed=7312
	var inner:=nav.area.grow(-1)
	for y in range(inner.position.y,inner.end.y):
		for x in range(inner.position.x,inner.end.x):
			var c:=Vector2i(x,y)
			var k:=nav.index(c)
			nav.costs[k]=1.
			if absi(x)<=3 and absi(y)<=3: continue
			nav.heights[k]=rng.randf_range(-1.5,1.5)
			var roll:=rng.randi_range(0,99)
			if roll<10: nav.costs[k]=0.
			elif roll<24: nav.obstacles[c]=true
			if roll<20 or roll>97: sources[c]=true
	# Four reachable stands around one tree, an excessive slope beside it
	# and a harvestable rock on ground with a zero traversal cost.
	for c in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i(0,2)]: sources[c]=true
	nav.obstacles[Vector2i.LEFT]=true
	nav.obstacles[Vector2i.RIGHT]=true
	nav.heights[nav.index(Vector2i.LEFT)]=1.0999
	nav.heights[nav.index(Vector2i.RIGHT)]=1.1001
	nav.costs[nav.index(Vector2i(0,2))]=0.
	nav.build()
	return sources

func check_town():
	# Exercise the consumer's failed search, including Rect2i.expand and the
	# deduplicated edge that is reconsidered when reservations are released.
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),24,true)
	var t:=sim.town
	var origin:=t.site.store
	var key:=Vector4i(origin.x,origin.y,1000,Town.FRUIT)
	var worker:=t.living[0]
	check(t._resource(worker,Town.FRUIT,-1,true),"Selección de referencia en GDScript")
	var choice:=[worker.objective,worker.path,worker.reserved]
	t._release(worker)
	while t.living.size()<Town.Page.MIN_RESIDENTS: t.new_resident(0)
	t._updating=true
	var before:=sim.nav.native_surveys
	for tree in sim.eco.trees.values():
		if tree.fruit>0: sim.eco.reserve(tree,tree.fruit)
	var expected:=reference(sim.nav,key,sim.eco.trees)
	var box:=Rect2i(origin,Vector2i.ONE).expand(Vector2i(expected[0],expected[1])).expand(Vector2i(expected[2],expected[3]))
	var edge:={}
	for i in range(4,expected.size(),5): edge[Vector2i(expected[i],expected[i+1])]=true
	check(not t._resource(worker,Town.FRUIT,-1,true) and sim.nav.native_surveys==before+1,"Sin fruta libre")
	check(sim.nav.failed_lookups.get(key)==[box.grow(2),edge.keys()],"El asentamiento conserva el borde y el área exactos")
	for tree in sim.eco.trees.values():
		if tree.fruit>0: sim.eco.reserve(tree,-tree.fruit)
	check(t._resource(worker,Town.FRUIT,-1,true) and [worker.objective,worker.path,worker.reserved]==choice,"Misma selección y ruta al liberar la fruta")
	check(sim.nav.native_surveys==before+1,"Reutilización del recorrido con reservas distintas")

func _initialize():
	if not Trails.has_survey:
		push_error("Se requiere AmberMotion.survey")
		quit(2)
		return
	var map:=Sim.Basin.new(31415,{"size":192})
	map.make_ocean()
	var nav:=Trails.new(map)
	var sources:=dense(nav)
	var key:=Vector4i(0,0,4000,Town.WOOD)
	for budget in [220,420,1000,1800]:
		compare(nav,Vector4i(0,0,budget,Town.WOOD),sources,12)
	var full:=compare(nav,key,sources,12)
	var stands:=0
	var last:=0
	for i in range(4,full.size(),5):
		var c:=Vector2i(full[i],full[i+1])
		if c==Vector2i.LEFT: stands+=1
		check(c!=Vector2i.RIGHT,"Desnivel superior a 1,1")
		last=full[i+4]
	check(stands==4 and full[8]==1 and last>3900,"Cuatro puestos de un árbol, origen y exploración hasta el límite")
	compare(nav,Vector4i(0,0,4000,Town.STONE),{},12)
	compare(nav,key,sources,13)
	nav.block(Vector2i.LEFT,false)
	var open:=compare(nav,key,sources,13)
	check(open!=full,"Cambio en un obstáculo")
	nav.block(Vector2i.LEFT,true)
	check(compare(nav,key,sources,13)==full,"Se restablece el recorrido")
	nav.heights[nav.index(Vector2i.RIGHT)]=0.
	nav.forget(Vector2i.RIGHT)
	check(compare(nav,key,sources,13)!=full,"Cambio de altura en el mismo paso")
	nav.build()
	compare(nav,key,sources,13)
	var corner:=nav.area.position+Vector2i.ONE
	nav.obstacles.erase(corner)
	nav.costs[nav.index(corner)]=1.
	nav.forget(corner)
	compare(nav,Vector4i(corner.x,corner.y,420,Town.FRUIT),sources,14)
	check_town()
	print("EXPLORACIÓN · ",nav.native_surveys," recorridos · ",hits," reutilizaciones · GDScript ",script_us," µs · C++ ",native_us," µs · errores ",errors)
	quit(int(errors>0))
