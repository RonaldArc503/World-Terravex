extends "res://tests/war_save.gd"

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),60,true)
	for i in 20: sim.advance()
	var t:=sim.town
	var initial:=t.living.size()
	var start:=Time.get_ticks_usec()
	for i in 3000:
		if not sim.place(Sim.HUMAN,t.site.store): break
	print("Altas ",t.living.size()-initial," · µs ",Time.get_ticks_usec()-start)
	check(t.living.size()==initial+3000 and sim.routes.census(0).own==t.living.size(),"Población íntegra inmediatamente")
	var names:={}
	for p in t.living: names[p.first_name]=true
	check(names.size()==t.living.size(),"Nombres únicos")
	var samples:=PackedInt64Array()
	for i in 60:
		start=Time.get_ticks_usec()
		sim.advance()
		samples.append(Time.get_ticks_usec()-start)
	var first:=samples[0]
	samples.sort()
	print("60 pasos · primero µs ",first," · mediana µs ",samples[30]," · p95 µs ",samples[57]," · máximo µs ",samples[-1])
	var cells:={}
	for p in t.living: cells[p.cell]=true
	check(cells.size()>12,"Dispersión a "+str(cells.size())+" celdas")
	var bytes:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and var_to_bytes(State.capture(copy))==bytes,"Guardado masivo íntegro")
	print("ALTAS | errores ",errors)
	quit(int(errors>0))
