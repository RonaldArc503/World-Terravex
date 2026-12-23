extends "res://tests/army.gd"

func _initialize():
	for kind in ["Río","Lago","Seco"]:
		_run_cut(kind)
	_overlap()
	_on_disk()
	print("CRÁTERES · errores ",errors)
	quit(int(errors>0))

func _run_cut(kind:String):
	var map:=Sim.Basin.new(421,{"size":144,"layout":1,"rivers":int(kind=="Río"),"lakes":int(kind=="Lago"),"plains":100,"rolling":0,"hills":0,"mountains":0})
	var sim:=Sim.new(map,12,false)
	var hit:=Vector2i.ZERO
	if kind=="Río":
		var section:=map.channels[0].section(0.)
		hit.x=roundi(section.x+section.z)+7
	if kind=="Lago":
		var lake:=map.ponds[0]
		hit=Vector2i(roundi(lake.x+lake.z)+6,roundi(lake.y))
	var pristine:=State.capture(sim)
	var h:=map.height(hit.x,hit.y)
	var edge:=hit+Vector2i(-24,0)
	var old_edge:=map.height(edge.x,edge.y)
	sim.powers.cast(sim,sim.powers.TSAR,hit)
	for i in 47: sim.powers.update(sim,.1)
	var cuts=map.craters
	var wet:bool=kind!="Seco"
	print(kind," · ",hit," · profundidad ",cuts.depth.get(hit,0.)," · tierra inundada ",cuts.flood.size())
	check(cuts.depth.get(hit,0.)>5.5 and map.height(hit.x,hit.y)<h and map.height(edge.x,edge.y)==old_edge,"Depresión localizada · "+kind)
	check(cuts.flood.has(hit)==wet and (wet or cuts.flood.is_empty()),"Solo entra agua conectada · "+kind)
	if wet:
		var arrival:Array=cuts.flood.values()
		check(arrival.min()<cuts.clock and arrival.max()>cuts.clock,"Llenado progresivo desde la orilla")
		check(not sim.nav.walkable(hit) and map.distance_to_bank(hit.x,hit.y)<0. and is_equal_approx(map.height(hit.x,hit.y),map.water_at(hit.x,hit.y)),"Nueva superficie y rutas de tierra")
		check(not sim.wild.light_ground(sim,hit),"El agua no arde")
	var resumed:=State.restore(State.capture(sim),map)
	check(resumed!=null and resumed.map!=map and resumed.map.craters.flood==cuts.flood and resumed.map.craters.clock==cuts.clock,"Recarga durante la entrada de agua · "+kind)
	if not resumed: return
	for i in 66: resumed.powers.update(resumed,.1)
	check(resumed.powers.events.is_empty() and resumed.map.craters.depth==cuts.depth,"Cráter permanente al disiparse el humo")
	for i in 2100: resumed.advance()
	var end:=State.restore(State.capture(resumed))
	check(end!=null and end.eco.ash.is_empty() and end.map.craters.flood==cuts.flood and end.map.craters.depth==cuts.depth,"Relieve guardado sin cenizas · "+kind)
	if end:
		var clean:=true
		for c in cuts.flood:
			if end.eco.trees.has(c) or end.wild.fires.has(c) or end.nav.walkable(c): clean=false
		check(clean,"Sin árboles, fuegos ni caminos bajo el agua")
	var old:=State.restore(pristine,map)
	check(old!=null and old.map.craters.depth.is_empty() and old.map.height(hit.x,hit.y)==h,"La misma semilla sin impactos conserva su terreno")

func _overlap():
	var sim:=load_war("molinos")
	var c:=sim.town.site.store
	sim.powers.impact(sim,sim.powers.NUCLEAR,c)
	check(sim.map.craters.centers.is_empty(),"La nuclear no altera el cauce")
	sim.powers.impact(sim,sim.powers.TSAR,c)
	var cuts=sim.map.craters
	var initial:int=cuts.flood.size()
	sim.powers.impact(sim,sim.powers.TSAR,c)
	check(cuts.centers.size()==1 and cuts.flood.size()==initial,"Repetir el impacto no duplica el cráter")
	sim.powers.impact(sim,sim.powers.TSAR,c+Vector2i(13,0))
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and cuts.centers.size()==2 and cuts.flood.size()>initial and copy.map.craters.flood==cuts.flood,"Unión de dos cráteres y recarga")

func _on_disk():
	var before:=Store._read("res://examples/asedio.sav",true)
	var sim:=State.restore(before.snapshot.world)
	sim.powers.cast(sim,sim.powers.TSAR,sim.town.site.store)
	for i in 55: sim.powers.update(sim,.1)
	var path:=ProjectSettings.globalize_path("res://build/lab/cuenca/guardado/inundacion")
	var err:=Store._write(path,before.meta,{"world":State.capture(sim),"view":before.snapshot.view})
	check(err.is_empty(),"Escritura de la partida durante la inundación")
	if not err.is_empty(): return
	var saved:=Store._read(path+".sav",true)
	check(saved.has("snapshot"),"Lectura del archivo comprimido")
	if not saved.has("snapshot"): return
	var copy:=State.restore(saved.snapshot.world,sim.map)
	check(copy!=null and copy.map.craters.flood==sim.map.craters.flood and copy.map.craters.clock==sim.map.craters.clock,"Entrada del agua conservada en disco")
	if not copy: return
	for i in 50:
		sim.powers.update(sim,.1)
		copy.powers.update(copy,.1)
	check(copy.eco.ash==sim.eco.ash and copy.routes.balanced() and copy.powers.events.is_empty(),"Final del impacto tras cargar el archivo")
