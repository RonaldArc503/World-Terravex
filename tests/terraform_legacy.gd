extends "res://tests/terrain_response.gd"

const Store=preload("res://persistence/save_store.gd")

func old_world(name:String) -> Sim:
	var data:Dictionary=Store._read("res://examples/"+name+".sav",true).snapshot.world
	check(not data.has("terraform"),"Ejemplo anterior al editor")
	var sim:=State.restore(data)
	check(sim!=null,"Abrir "+name)
	return sim

func waterway():
	var sim:=old_world("navegacion")
	var t:=sim.town
	var m:=sim.map
	var port:=t.port
	var origin:=port.berth(t)
	var lo:=port.limits(t)
	var z:=roundi(origin.y)
	var y:=z+(13 if z+13<=lo.y else -13)
	var target:=Vector2(port.course(t).section(y).x,y)
	print("Barco ",origin," → ",target," · ",lo)
	check(port.navigable(t,target),"Cauce original")
	var row:=roundi((z+y)*.5)
	var bend:Vector4=port.course(t).section(row)
	var x:=roundi(bend.x)
	var width:=ceili(maxf(bend.z,bend.y))+2
	paint(sim,Rect2i(x-width,row-1,width*2+1,3),m.edits.LAND)
	check(not port.navigable(t,target),"Cierre de navegación mediante un dique")
	paint(sim,Rect2i(x+1,row-2,3,5),m.edits.DEEP)
	var route:=port.passage(t,target)
	print("Pasos de navegación por el canal ",route.size())
	check(route.size()>2,"Nueva ruta tras abrir esclusa")
	for v in route: check(m.edits.depth_at(m,Vector2i(v.round()))>.35,"Navegar únicamente por agua transitable")
	check(State.restore(State.capture(sim))!=null,"Recuperar viaje naval")

func crater():
	var sim:=old_world("molinos")
	var m:=sim.map
	var c:=Vector2i(roundi(m.channels[0].section(0.).x)+8,0)
	sim.powers.cast(sim,sim.powers.TSAR,c)
	for i in 110: sim.powers.update(sim,.1)
	check(not m.craters.flood.is_empty(),"Cráter inundado en río procedural")
	paint(sim,Rect2i(c.x-3,-3,7,7),m.edits.LAND)
	check(m.edits.depth_at(m,c)==0. and not m.craters.flood.has(c),"Recuperar tierra en la ribera")
	var copy:=State.restore(State.capture(sim))
	check(copy!=null,"Restaurar cráter en el mapa procedural")
	if copy:
		check(copy.map.edits.cells==m.edits.cells and copy.map.craters.flood==m.craters.flood,"Límites del agua idénticos")
		check(copy.nav.costs==sim.nav.costs,"Mismos caminos tras la recarga")
		print("Cráter del valle · ",copy.map.craters.flood.size()," celdas con agua")
	var wrong:=State.capture(sim)
	wrong.terraform.cells[c]=Vector4(NAN,0,1,0)
	check(State.restore(wrong)==null,"Rechazar alturas corruptas")

func _initialize():
	waterway()
	crater()
	print("COMPATIBILIDAD · errores ",failures)
	quit(int(failures>0))
