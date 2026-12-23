extends "res://tests/pioneers.gd"

const Tags=preload("res://render/town_tags.gd")

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),60)
	for i in 380: sim.advance()
	check(sim.routes.total()==0 and sim.routes.realms.seats.is_empty(),"Sin fundación automática")
	var c:=Vector2i(22,8)
	var placed:=false
	for j in 70:
		if sim.place(Sim.HUMAN,c):
			placed=true
			break
		c.y+=1
	if not placed:
		check(false,"Terreno para el primer humano")
		quit(1)
		return
	for i in 7: sim.place(Sim.HUMAN,c)
	var neighbor:=far_cell(sim,false,true)
	if neighbor==Town.Site.NONE: neighbor=far_cell(sim)
	check(neighbor!=Town.Site.NONE and sim.place(Sim.HUMAN,neighbor),"Segundo reino independiente")
	if sim.routes.towns.size()!=2:
		quit(1)
		return
	for i in 4: sim.place(Sim.HUMAN,neighbor)
	for i in 1600: sim.advance()
	var saved:=State.capture(sim)
	var copy:=State.restore(saved,sim.map)
	print("Aldeas ",sim.routes.towns.map(func(t):return [t.living.size(),t.completed])," · recursos ",sim.routes.balanced())
	check(copy!=null and sim.routes.balanced(),"Dos asentamientos manuales después de construir")
	if copy: sim=copy
	var tags:=Tags.new()
	tags.tier=Tags.WORLD
	var n:=sim.routes
	print("Antes ",tags.caption(n,0)," / ",tags.caption(n,1))
	print(sim.powers.impact(sim,5,c))
	print("Después ",tags.caption(n,0)," / ",tags.caption(n,1))
	check(not n.inhabited(0,true) and n.inhabited(1,true) and tags.caption(n,0)=="" and tags.caption(n,1)!="","Desaparece solo el reino despoblado")
	for i in 150: sim.advance()
	check(n.balanced() and State.restore(State.capture(sim),sim.map)!=null,"Guardar después de la extinción local")
	var legacy:=State.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	check(legacy!=null and legacy.routes.total()>0 and not legacy.town.pioneer,"Carga de la versión con fundadores")
	if legacy:
		var old:=legacy.routes.total()
		print("Habitantes anteriores ",old)
		var restored:=State.restore(State.capture(legacy),legacy.map)
		check(restored!=null and restored.routes.total()==old,"Se conserva su censo")
	print("ASENTAMIENTOS · errores ",errors)
	quit(int(errors>0))
