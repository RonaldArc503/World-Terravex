extends "res://tests/army.gd"

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),0,true)
	var t:=sim.town
	var p:=t.living[0]
	var w:=sim.wild
	check(sim.place(Sim.WOLF,p.cell),"Lobo en la misma casilla")
	w.encounter(sim)
	check(w.attacks==1 and p.service.health<100 and p.service.health>0,"Ataque y herida real")
	var second:=t.living[3]
	second.appetite=.49
	check(sim.place(Sim.RABBIT,second.cell),"Presa disponible")
	w.encounter(sim)
	check(w.hunted==1 and sim.living()==1 and second.appetite<.1,"Caza y consumo de la presa")
	var boar:=t.living[5]
	sim.place(Sim.BOAR,boar.cell)
	w.encounter(sim)
	check(w.attacks==2,"Jabalí acorralado")
	var c:=forest(sim)
	check(w.light(sim,c) and not w.light(sim,c),"Encendido único")
	var timber:=sim.eco.wood
	for i in 70: sim.advance()
	check(w.fires.size()>=2,"El fuego pasa a copas vecinas")
	var bytes:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and bytes==var_to_bytes(State.capture(copy)),"Guardar durante un incendio")
	var bad:Dictionary=bytes_to_var(bytes)
	bad.wilderness.fires[c]=sim.tick+10
	check(State.restore(bad)==null,"Foco inválido rechazado")
	for i in 270:
		sim.advance()
		if copy: copy.advance()
	check(copy!=null and var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)),"Continuidad exacta durante la propagación")
	check(w.burned>=2 and not sim.eco.trees.has(c) and sim.nav.walkable(c) and sim.eco.wood==timber and sim.routes.balanced(),"Árbol consumido sin madera gratis")
	check(w.light(sim,forest(sim)) or not w.fires.is_empty(),"Nuevo foco")
	var n:=w.fires.size()
	var off:=w.douse(w.fires.keys()[0])
	check(off>0 and w.fires.size()==n-off,"Apagado local")
	print("Quemados ",w.burned," · caza ",w.hunted," · ataques ",w.attacks)
	print("BOSQUE | errores ",errors)
	quit(int(errors>0))

static func forest(sim:Sim) -> Vector2i:
	for c in sim.eco.trees:
		if c.length_squared()>4900 or c.distance_squared_to(sim.town.site.store)<1600 or sim.wild.fires.has(c): continue
		for d in [Vector2i(1,0),Vector2i(0,2),Vector2i(-2,1)]:
			if sim.eco.trees.has(c+d) and sim.nav.bank[sim.nav.index(c)]==sim.nav.bank[sim.nav.index(c+d)]: return c
	return Town.Site.NONE
