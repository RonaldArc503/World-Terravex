extends "res://tests/war_save.gd"

func _initialize():
	var item:=Store._read("res://examples/tecnologia.sav",true)
	var sim:=State.restore(item.snapshot.world)
	if not sim:
		push_error("No se pudo cargar la fase 11")
		quit(1)
		return
	var r:=sim.routes
	var base:=State.capture(sim)
	base.region.erase("culture")
	base.region.erase("river")
	base.region.erase("districts")
	base.region.erase("milling")
	check(var_to_bytes(base)==var_to_bytes(item.snapshot.world),"Fase 11 · identidad, campaña, edificios y reservas")
	var ready:=false
	var bridge:=false
	for step in 360*36:
		sim.advance()
		if sim.tick%360!=0: continue
		var cultures:={}
		var religions:={}
		for t in r.towns:
			var c:=t.culture
			cultures[c.group]=true
			religions[c.faith]=true
			if step<1800 or step%1800<360: print(t.number," · ",c.nombre()," · ",c.creencia()," · ",c.rites," ritos, estilo ",c.style," · ",c.fire," / ",c.dock," / ",c.statue," puente ",t.crossing.span," · ",t.stock)
			if t.crossing.span!=Vector2i.ZERO and not bridge:
				var from:=Vector2i(t.crossing.span.x,t.crossing.row)
				var to:=Vector2i(t.crossing.span.y,t.crossing.row)
				var path:=t.nav.expedition(from,to)
				check(path.size()==to.x-from.x+1 and t.nav.bank[t.nav.index(from)]!=t.nav.bank[t.nav.index(to)],"Ruta sobre el puente")
				bridge=true
			if c.style==2 and c.dock!=t.Site.NONE and t.crossing.span!=Vector2i.ZERO:
				ready=true
		if ready:
			check(cultures.size()>=2 and religions.size()>=2,"Cultura y religión propias")
			break
	check(ready and r.balanced(),"Fogata, muelle, estatua, puente y arquitectura sin duplicación")
	if not ready:
		quit(1)
		return
	var data:=State.capture(sim)
	var bytes:=var_to_bytes(data)
	var file:=FileAccess.open("res://build/lab/culturas.bin",FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and var_to_bytes(State.capture(copy))==bytes,"Restauración de cultura y pasos fluviales")
	if copy:
		for k in 1000:
			sim.advance()
			copy.advance()
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(copy)) and copy.routes.balanced(),"1000 pasos idénticos y balance")
	data.region.culture.villages[0][0][1]=88
	check(State.restore(data)==null,"Creencia inválida rechazada")
	data=bytes_to_var(bytes)
	data.region.culture.villages[0][1][0]=Vector2i(-100,100)
	check(State.restore(data)==null,"Puente inválido rechazado")
	print("CULTURAS | errores ",errors)
	quit(1 if errors else 0)
