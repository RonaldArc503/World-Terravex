extends "res://tests/army.gd"

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/1651"))
	var sim:=load_war("molinos")
	var t:=sim.town
	var w:=sim.wild
	var spots:Array[Vector2i]=[]
	for c in sim.eco.trees:
		if c.distance_squared_to(t.site.store)>236 or sim.nav.bank[sim.nav.index(c)]!=sim.nav.bank[sim.nav.index(t.site.store)]: continue
		if not spots.is_empty() and spots[0].distance_squared_to(c)<36: continue
		if w.Brigade._stand(sim,t,t.living[0],c)==Town.Site.NONE: continue
		spots.append(c)
		w.light(sim,c)
		if spots.size()>=2: break
	check(spots.size()==2,"Dos árboles cerca del poblado")
	var sample:={}
	var peak:=0
	var valid:=true
	var stream:=false
	var impact:=false
	var clip:=false
	var first:=t.tick
	while t.tick-first<340:
		sim.advance()
		peak=maxi(peak,t.buckets.size())
		var reserved:={}
		for id in t.buckets:
			var p:=t.people[id]
			var c:=t.buckets[id]
			if reserved.has(c) and w.fires.has(c): valid=false
			reserved[c]=true
			valid=valid and p.booked and p.age>=18 and p.cargo==t.EMPTY and not p.service.unit
			var label:=""
			if p.task==Town.FETCH and not p.walking():
				label="llenado"
				var source:=p.cell==t.site.water
				for well in t.wards.wells:
					if well.distance_squared_to(p.cell)<=2: source=true
				valid=valid and source
			if p.task==Town.DOUSE:
				if not clip and p.walking() and p.path.size()-p.waypoint<=2 and w.fires.has(c):
					var file:=FileAccess.open("res://build/lab/1651/llegada.bin",FileAccess.WRITE)
					file.store_buffer(var_to_bytes([id,State.capture(sim)]))
					file.close()
					clip=true
				if p.walking(): label="traslado"
				elif p.remaining==12 and w.fires.has(c):
					label="chorro"
					stream=true
				elif p.remaining==8:
					label="impacto"
					impact=impact or not w.fires.has(c)
			if label!="" and not sample.has(label):
				sample[label]=[sim.tick,var_to_bytes(State.capture(sim))]
				if label=="chorro":
					var file:=FileAccess.open("res://build/lab/1651/agua.bin",FileAccess.WRITE)
					file.store_buffer(var_to_bytes([id,sample[label][1]]))
					file.close()
		if impact and t.buckets.is_empty() and w.fires.is_empty(): break
	check(peak>=2 and valid,"Vecinos distintos, agua real y encargos compatibles")
	check(stream and impact and w.extinguished>=2,"El agua apaga al impactar")
	check(sim.routes.balanced(),"Recursos en equilibrio")
	var expected:=var_to_bytes(State.capture(sim))
	for label in sample:
		var saved:Dictionary=bytes_to_var(sample[label][1])
		var copy:=State.restore(saved)
		if not copy:
			check(false,"No se pudo cargar "+label)
			continue
		while copy.tick<sim.tick: copy.advance()
		check(var_to_bytes(State.capture(copy))==expected,label+" · continuidad hasta "+str(sim.tick))
	check(sample.size()==4,"Cuatro momentos de la intervención")
	var house:=Vector2i(t.Damage.HOUSE,0)
	t.damage.strike(t,house,10,true)
	var previous:=w.extinguished
	for j in 230:
		sim.advance()
		if t.damage.sites[house].fire==0: break
	check(w.extinguished>previous and t.damage.sites[house].fire==0,"Apagado de un edificio")
	print("Respuesta máxima ",peak," · apagados ",w.extinguished," · quemados ",w.burned)
	print("CUBETAS | errores ",errors)
	quit(int(errors>0))
