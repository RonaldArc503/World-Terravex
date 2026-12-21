extends "res://tests/army.gd"

func _old_walls():
	var sim:=load_war("territorios")
	var net:=sim.routes
	var t:=net.towns[2]
	var w:=t.works
	var stock:=t.stock
	var before:=w.materials()
	check(w.gates.size()==2 and not w.gates[1].has("link"),"Dos tramos antiguos y separados")
	net.protect_roads()
	w._stitch(t,net)
	var g:=w.gates[1]
	check(g.has("link"),"El muro se prolonga hasta el acceso vecino")
	if not g.has("link"): return
	check(w.materials()==before and t.stock==stock,"Reutiliza el material de la defensa anterior")
	var blocked:=true
	for cell in w.infill(g):
		if t.nav.walkable(cell) or t.nav.layout.fits(cell): blocked=false
	check(blocked and not w.infill(g).is_empty(),"Muro físico y reserva de terreno")
	var passable:=true
	for path in net.roads:
		for j in range(1,path.size()):
			if not t.nav.edge_clear(Vector2i(path[j-1]),Vector2i(path[j])): passable=false
	for hut in t.huts:
		if t.nav.expedition(t.site.store,hut.door).is_empty(): passable=false
	check(passable,"Caminos, diagonales y casas accesibles")
	var data:=State.capture(sim)
	var copy:=State.restore(bytes_to_var(var_to_bytes(data)))
	check(copy!=null and var_to_bytes(State.capture(copy))==var_to_bytes(data),"Conserva el trazado y los índices al guardar")
	w._stitch(t,net)
	check(var_to_bytes(State.capture(sim))==var_to_bytes(data),"Revisar de nuevo no duplica el tramo")
	var bad:=data.duplicate(true)
	bad.region.walls.villages[2][1][1].link[1]=t.site.store
	check(State.restore(bad)==null,"Rechaza una unión discontinua")
	bad=data.duplicate(true)
	bad.region.walls.villages[2][1][1].over=[g.link[1]]
	check(State.restore(bad)==null,"Rechaza un paso inventado dentro del muro")

func _fresh_wall():
	var sim:=load_war("estrategia")
	var net:=sim.routes
	var t:=net.towns[2]
	var w:=t.works
	# Restore the lots and materials from before the second access existed.
	var old:Dictionary=w.gates.pop_back()
	for c in w.wall(old): t.nav.block(c,false)
	t.stock+=w.COST[w.TIMBER]+w.COST[w.STONE]
	net.protect_roads()
	var first:=w.gates[0]
	var edges:Array[int]=[]
	for e in net.links.size():
		if net.links[e].x==t.number or net.links[e].y==t.number: edges.append(e)
	var start:=w.materials()+t.stock
	var linked:=w._new_gate(t,net,edges)
	check(linked and w.gates[1].has("link") and not w.infill(w.gates[1]).is_empty(),"El segundo portón se construye con una unión física")
	if not linked: return
	check(w.job==w.TIMBER and w.gates.size()==2 and w.materials()+t.stock==start,"Una obra financiada y dos portones")
	check(not w._claim(t,first.duplicate()),"No se encarga un tercer portón")
	check(w.valid(t,net,{}) and State.restore(State.capture(sim))!=null,"Cimientos y tramos recuperables")
	check(w.portal(0) and not w.portal(1),"Dos caminos cercanos comparten un portón principal")
	var third:=first.duplicate()
	third.cell=first.cell+(w.gates[1].cell-first.cell)/2
	w.gates.append(third)
	check(w.portal(0) and w.portal(1) and not w.portal(2),"Solo los dos extremos llevan torres en una aldea antigua")

func _initialize():
	_old_walls()
	_fresh_wall()
	print("UNIONES | errores ",errors)
	quit(int(errors>0))
