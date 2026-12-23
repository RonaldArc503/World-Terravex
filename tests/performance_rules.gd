extends SceneTree

const Sim=preload("res://simulation/walkers.gd")
const States=preload("res://persistence/world_state.gd")
const Town=Sim.Settlement
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),24,true)
	var t:=sim.town
	var e:=sim.eco
	var n:=sim.nav
	var p:=t.living[0]
	check(States._person(p)==States._row(p,States.PERSON) and States._member(p)==States._row(p,States.MEMBER)
		and States._training(p)==States._row(p,States.TRAINING)
		and States._service_row(p.service)==States._row(p.service,Town.Army.RECORD),"Las filas rápidas respetan el esquema")
	var origin:=t.site.store
	var key:=Vector4i(origin.x,origin.y,420,Town.FRUIT)
	# Reserve the entire crop for other workers. The first failure records
	# reachable borders, the next search must notice a released reservation.
	for tree in e.trees.values():
		if tree.fruit>0: e.reserve(tree,tree.fruit)
	check(not t._resource(p,Town.FRUIT,-1) and n.failed_lookups.has(key),"Búsqueda sin fruta")
	if not n.failed_lookups.has(key):
		quit(1)
		return
	var found:=false
	for c in n.failed_lookups[key][1]:
		var tree:=e.trees[c]
		if tree.fruit<=0: continue
		e.atlas_dirty.clear()
		e.reserve(tree,-1)
		check(not e.atlas_dirty.is_empty(),"Se actualiza el sector de la reserva")
		t.claims[c]=1
		check(t._previously_empty(key,Town.FRUIT),"Respeta un recurso reclamado")
		t.claims.erase(c)
		check(not t._previously_empty(key,Town.FRUIT),"Detecta la liberación")
		found=t._resource(p,Town.FRUIT,-1) and p.plant==tree
		break
	check(found,"Se recupera la búsqueda real al quedar fruta libre")
	n.forget(n.area.position)
	check(n.failed_lookups.has(key),"Un cambio lejano conserva el recorrido")
	n.forget(origin)
	check(not n.failed_lookups.has(key),"Una obra local invalida el recorrido")
	var tree:Town.Eco.Plant
	for candidate in e.trees.values():
		if candidate.kind==0 and candidate.stage==2:
			tree=candidate
			break
	if not tree:
		quit(1)
		return
	var wood:=Vector4i(origin.x,origin.y,420,Town.WOOD)
	n.failed_lookups[wood]=[Rect2i(tree.cell,Vector2i.ONE),[tree.cell]]
	tree.stage=1
	check(t._previously_empty(wood,Town.WOOD),"No se tala un brote")
	tree.stage=2
	check(not t._previously_empty(wood,Town.WOOD),"La madurez devuelve la madera a la búsqueda")
	var before:=var_to_bytes(States.capture(sim))
	var batch:=States.ForestCapture.new()
	var data:=States.capture(sim,batch)
	e.fell(tree)
	e._add(tree.cell,2)
	check(not n.failed_lookups.has(wood),"Tala y plantación invalidan la zona")
	for i in 20: e.advance(i)
	batch.step(0x7fffffffffffffff)
	check(not e.freezing and var_to_bytes(data)==before,"Captura exacta aunque se sustituya la planta en la misma celda")
	# Exercise the actual click handler and the save path on an independent valley.
	var crowd:=Sim.new(sim.map,24,true)
	var residents:=crowd.routes.total()
	for i in 1000:
		if not crowd.place(Sim.HUMAN,crowd.town.site.store): break
	check(crowd.routes.total()==residents+1000 and crowd.routes.balanced(),"1.000 llegadas dentro del cupo del reino")
	var large:=States.ForestCapture.new()
	var checkpoint:=States.capture(crowd,large)
	while not large.step(Time.get_ticks_usec()+1500): pass
	var restored:=States.restore(checkpoint,sim.map)
	check(restored!=null and restored.routes.total()==residents+1000 and
		var_to_bytes(States.capture(restored))==var_to_bytes(checkpoint),"Identidades y estado tras recuperar la población ampliada")
	print("RECURSOS | errores ",errors)
	quit(1 if errors else 0)
