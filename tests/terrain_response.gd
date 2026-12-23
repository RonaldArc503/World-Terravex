extends SceneTree

const Sim=preload("res://simulation/walkers.gd")
const State=preload("res://persistence/world_state.gd")

var failures:=0

func check(value:bool,label:String):
	if not value:
		push_error(label)
		failures+=1

func paint(sim:Sim,area:Rect2i,tool:int):
	var edits:=sim.map.edits
	var brush:={}
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			brush[Vector2i(x,y)]=1.
	edits.begin()
	edits.paint(sim,tool,brush,1.)
	edits.commit()

func roundtrip(sim:Sim,label:String):
	var data:=State.capture(sim)
	var copy:=State.restore(data,sim.map)
	check(copy!=null,label+" restore")
	if copy:
		check(copy.map.edits.cells==sim.map.edits.cells,label+" edits")
		check(copy.nav.costs==sim.nav.costs,label+" nav")
		check(copy.nav.regions==sim.nav.regions,label+" regions")
		check(copy.nav.occupied==sim.nav.occupied,label+" reservations")
		check(copy.eco.trees.size()==sim.eco.trees.size(),label+" forest")
		for i in 10: copy.advance()

func _initialize():
	var map:=Sim.Basin.new(54421,{"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,60,false)
	roundtrip(sim,"ocean")
	paint(sim,Rect2i(-32,-32,65,65),map.edits.LAND)
	print("Island trees ",sim.eco.trees.size()," stones ",sim.eco.stones.size())
	check(sim.eco.available_wood>0 and sim.eco.available_stone>0,"resources")
	for i in 100:
		if not sim.place(Sim.HUMAN,Vector2i.ZERO):
			check(false,"founding "+str(i))
			break
	if not sim.town:
		quit(1)
		return
	for i in 1400: sim.advance()
	print("Island population ",sim.town.living.size()," huts ",sim.town.completed," fields ",sim.town.fields.size())
	check(sim.town.living.size()>=100 and sim.town.completed>0,"island development")
	roundtrip(sim,"settled")
	var second:=Vector2i(28,0)
	for y in range(16):
		second.y=y
		if sim.place(Sim.HUMAN,second): break
	check(sim.routes.towns.size()==2,"second town")
	check(sim.routes.road(0,1)>=0,"original road")
	paint(sim,Rect2i(15,-6,3,13),map.edits.MOUNTAIN)
	check(not sim.nav.walkable(Vector2i(16,0)),"impassable ridge")
	check(not sim.routes.detours.is_empty() and sim.routes.road(0,1)>=0,"road detour")
	roundtrip(sim,"mountains")
	paint(sim,Rect2i(14,-32,6,65),map.edits.DEEP)
	check(sim.nav.expedition(Vector2i.ZERO,second).is_empty(),"separation")
	check(sim.routes.road(0,1)<0,"road closure")
	roundtrip(sim,"canal")
	paint(sim,Rect2i(13,-6,8,13),map.edits.LAND)
	check(not sim.nav.expedition(Vector2i.ZERO,second).is_empty(),"reconnected")
	check(sim.routes.road(0,1)>=0,"road restored")
	roundtrip(sim,"causeway")
	paint(sim,Rect2i(-8,-8,17,17),map.edits.DEEP)
	for p in sim.town.living: check(sim.nav.walkable(p.cell),"evacuation")
	check(sim.town.damage.sites.size()>0,"flood damage")
	roundtrip(sim,"evacuation")
	for i in 250: sim.advance()
	roundtrip(sim,"flooded")
	print("Failures ",failures)
	quit(int(failures>0))
