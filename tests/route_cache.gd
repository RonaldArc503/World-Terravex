extends SceneTree

const Trails=preload("res://world/trails.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func set_passage(nav:Trails,c:Vector2i,open:bool):
	# Keep historical region IDs, as with flooded roads.
	nav.costs[nav.index(c)]=1. if open else 0.
	nav.forget(c,open)
	nav.whole.set_point_solid(c,not open)

func _initialize():
	var nav:=Trails.new(Trails.Basin.new(31415,{"size":144}))
	nav.costs.fill(0.)
	for y in range(-18,19):
		for x in range(-48,49):
			nav.costs[nav.index(Vector2i(x,y))]=1.
	nav.build()
	# Two channels separate a small peninsula and a second island.
	for y in range(-18,19):
		for x in [27,39]: nav.costs[nav.index(Vector2i(x,y))]=0.
	# Tree-enclosed pocket beside the middle settlement.
	var pocket:=Vector2i(33,9)
	for offset:Vector2i in Trails.DIRS: nav.costs[nav.index(pocket+offset)]=0.
	var a:=Vector2i.ZERO
	var b:=Vector2i(33,0)
	var c:=Vector2i(42,0)
	check(nav.expedition(a,b).is_empty(),"Separation A/B")
	check(nav.expedition(a,c).is_empty(),"Separation A/C")
	var proof:=nav._roots.size()
	set_passage(nav,pocket+Vector2i.UP,true)
	check(not nav.expedition(pocket,b).is_empty(),"Opened pocket")
	check(nav.expedition(b,a).is_empty() and nav._roots.size()==proof,"Pocket preserves the cut")
	set_passage(nav,Vector2i(39,0),true)
	check(not nav.expedition(c,b).is_empty(),"Opened B/C crossing")
	check(nav.expedition(c,a).is_empty() and nav._roots.size()==proof,"Unrelated crossing preserves A/B")
	set_passage(nav,Vector2i(27,0),true)
	var expected:=nav.whole.get_point_path(a,c)
	var first:=nav.expedition(a,c)
	check(first==expected and not first.is_empty(),"Exact route and tie breaking")
	first.clear()
	var second:=nav.expedition(a,c)
	check(second==expected,"First caller cannot edit the cache")
	second.clear()
	check(nav.expedition(a,c)==expected,"Cache hits have independent paths")
	set_passage(nav,Vector2i(27,0),false)
	check(nav.expedition(a,c).is_empty(),"Closed route invalidates the cache")
	var rng:=RandomNumberGenerator.new()
	rng.seed=65536
	for i in 500:
		var point:=Vector2i(27 if i%2 else 39,rng.randi_range(-3,3))
		set_passage(nav,point,rng.randi_range(0,1)==1)
		var dest:=Vector2i(rng.randi_range(40,48),rng.randi_range(-18,18))
		for source in [a,b,pocket]:
			check(nav.expedition(source,dest)==nav.whole.get_point_path(source,dest),"Differential A* trial "+str(i))
	nav.invalidate_routes()
	check(nav._journeys.is_empty() and nav._islands.is_empty(),"Reset after bulk restore")
	print("Rutas · 1500 comparaciones con A* · errores ",errors)
	quit(1 if errors else 0)

