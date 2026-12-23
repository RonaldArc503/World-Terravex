extends "res://tests/terrain_response.gd"

# A spring in the middle of an island is not a harbour. Grow the first dock
# naturally, then close and reopen the channel while a crew is exploring it.
func _initialize():
	var map:=Sim.Basin.new(54421,{"size":144,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	paint(sim,Rect2i(-56,-25,47,51),map.edits.LAND)
	paint(sim,Rect2i(10,-25,47,51),map.edits.LAND)
	for i in 28: check(sim.place(Sim.HUMAN,Vector2i(-32,0)),"Fundación en una isla")
	if not sim.town:
		quit(1)
		return
	var t:=sim.town
	var h:=t.port
	var spring:=t.site.water
	for i in 9500:
		sim.advance()
		if h.job==h.SURVEY and h.phase==h.OUT and h.elapsed>=4: break
	check(h.job==h.SURVEY and h.phase==h.OUT,"Salida autónoma del primer barco")
	if not h.underway():
		quit(1)
		return
	var pier:=h.pier(t)
	check(pier!=spring and spring==t.site.water,"El muelle no reemplaza al manantial")
	sim.routes.protect_roads()
	check(t.nav.streets.has(pier) and not t.nav.layout.fits(pier),"El muelle queda reservado al reconstruir la trama")
	check(t.nav.walkable(pier) and not t.nav.expedition(t.site.store,pier).is_empty(),"Acceso a pie al muelle")
	var berth:=Vector2i(h.berth(t))
	var other:=h.Coast.mooring(map,Vector2i(10,berth.y))
	var path:=h.passage(t,Vector2(other))
	check(other!=h.Coast.NONE and path.size()>1,"Cruce horizontal a igual latitud")
	for v in path:
		check(h.Coast.afloat(map,Vector2i(v)),"Canal navegable")
		for side in h.Coast.DIRECTIONS:
			check(h.Coast.afloat(map,Vector2i(v)+side*2),"Separación de dos casillas de la costa")
	var voyage:=h.passage(t,h.target)
	for i in 201:
		var p:=h.sample(t,i/200.)
		check(h.Coast.afloat(map,Vector2i(roundi(p.x),roundi(p.z))),"El casco se mantiene en el agua")
	var saved:=State.capture(sim)
	var copy:=State.restore(saved)
	check(copy!=null and copy.town.port.passage(copy.town,h.target)==voyage,"Ruta marítima al recargar")
	if "--scene" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/muelles"))
		var file:=FileAccess.open("res://build/lab/muelles/barco.bin",FileAccess.WRITE)
		file.store_buffer(var_to_bytes(saved))
		file.close()
	var ids:=h.crew.duplicate()
	paint(sim,Rect2i(0,sim.nav.area.position.y,1,sim.nav.area.size.y),map.edits.LAND)
	check(not h.navigable(t,Vector2(other)),"El dique corta la navegación")
	if h.job!=h.REST: paint(sim,Rect2i(Vector2i(h.target),Vector2i.ONE),map.edits.LAND)
	check(h.job==h.REST and h.crew.is_empty(),"Viaje interrumpido por tierra nueva")
	for id in ids:
		var p:=t.people[id]
		check(not p.booked and p.current==t.point(p.cell),"Marinero de regreso a tierra")
	paint(sim,Rect2i(0,berth.y-3,1,7),map.edits.DEEP)
	check(h.navigable(t,Vector2(other)),"Navegación por un canal reabierto")
	check(sim.routes.balanced() and State.restore(State.capture(sim))!=null,"Reservas y habitantes tras la interrupción")
	print("PUERTO DE ISLA | tick ",sim.tick," · muelle ",pier," · amarre ",berth," · errores ",failures)
	quit(int(failures>0))
