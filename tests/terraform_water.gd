extends SceneTree

const Sim=preload("res://simulation/walkers.gd")
const Geo=preload("res://world/terraform.gd")
var errors:=0

func verify(ok:bool,label:String):
	if ok: return
	errors+=1
	push_error(label)

func stroke(sim:Sim,tool:int,c:Vector2i,r:=0,force:=1.):
	var weights:={}
	for z in range(-r,r+1):
		for x in range(-r,r+1):
			var d:=Vector2(x,z).length()/maxi(1,r)
			if d<1.: weights[c+Vector2i(x,z)]=1.-smoothstep(.1,1.,d)
	var e:=sim.map.edits
	e.begin()
	e.paint(sim,tool,weights,force)
	e.commit()
	for i in 50:
		if not e.flowing(): break
		e.settle(sim)
	verify(not e.flowing(),"Estabilización del agua "+str(c))

func _initialize():
	var map:=Sim.Basin.new(31415,{"size":144,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	var e:=map.edits
	stroke(sim,Geo.LAND,Vector2i.ZERO,14)
	stroke(sim,Geo.LAND,Vector2i(-9,-2),9)
	stroke(sim,Geo.SHALLOW,Vector2i(9,9),7)
	verify(is_equal_approx(e.level_at(map,Vector2i(9,9)),map.LAKE_LEVEL),"Cota del mar")
	stroke(sim,Geo.WATER,Vector2i(12,13),5)
	stroke(sim,Geo.DEEP,Vector2i(19,10),5)
	stroke(sim,Geo.HILL,Vector2i(-7,-3),9)
	stroke(sim,Geo.MOUNTAIN,Vector2i(-1,-5),6)
	stroke(sim,Geo.MOUNTAIN,Vector2i(-8,-2),5)
	stroke(sim,Geo.SHALLOW,Vector2i(-6,4),4)
	verify(e.depth_at(map,Vector2i(0,6))==0.,"Una laguna junto a la sierra no desborda toda la isla")
	var coast:=e.cells.duplicate()
	stroke(sim,Geo.RAISE,Vector2i(18,8),4)
	stroke(sim,Geo.SMOOTH,Vector2i(18,8),4)
	e.undo(sim)
	e.undo(sim)
	verify(coast==e.cells,"Deshacer desniveles")
	var pit:=Vector2i(-4,9)
	stroke(sim,Geo.LOWER,pit)
	verify(e.depth_at(map,pit)>0.,"Freático en depresión")
	stroke(sim,Geo.RAISE,pit)
	verify(e.depth_at(map,pit)==0.,"Un fondo elevado desplaza el agua")
	stroke(sim,Geo.LAND,Vector2i(30,20),12)
	stroke(sim,Geo.SHALLOW,Vector2i(30,20),3,.35)
	verify(sim.nav.wading.has(Vector2i(30,20)),"Vado somero")
	stroke(sim,Geo.DEEP,Vector2i(30,20),3)
	verify(not sim.nav.walkable(Vector2i(30,20)),"Fosa infranqueable")
	# A dry pocket above sea level but below the lake. Breach the narrow
	# barrier and verify the water spreads outside the footprint.
	var low:=Vector2i(31,20)
	stroke(sim,Geo.LAND,low)
	stroke(sim,Geo.LAND,Vector2i(30,20),7)
	stroke(sim,Geo.WATER,Vector2i(29,20))
	for x in [31,32,33]:
		stroke(sim,Geo.LOWER,Vector2i(x,20),0,.57)
	verify(e.depth_at(map,low)==0.,"Dique intacto")
	stroke(sim,Geo.WATER,Vector2i(30,20))
	verify(e.depth_at(map,low)>0.,"Rotura del dique")
	print("HIDROLOGÍA · errores ",errors," | ",e.cells.size()," celdas")
	quit(int(errors>0))
