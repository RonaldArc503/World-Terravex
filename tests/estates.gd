extends "res://tests/army.gd"

func _initialize():
	var sim:=load_war("molinos")
	var t:=sim.town
	var m:=t.mill
	print("Inicio ",t.tick," · tecnología ",t.tech.progress," · construcciones ",m.completed," · campos ",t.fields.size()," · viviendas ",t.completed,"/",t.huts.size()," · plazas ",t.family.beds(t),"/",t.living.size()," · almacén ",t.stock)
	var start:=t.tick
	var last:=m.completed
	while t.tick-start<10000 and m.completed<5:
		sim.advance()
		if last!=m.completed or sim.tick%1500==0:
			print("Paso ",t.tick," · tecnología ",t.tech.progress," · obras ",m.sites," · terminadas ",m.completed," · almacén ",t.stock," · plazas ",t.family.beds(t),"/",t.living.size())
			last=m.completed
		validate(sim)
		if m.worker>=0 and m.completed>=3 and t.people[m.worker].task==t.RAISE:
			compare(sim,m.NAMES[m.completed])
	check(m.completed==5 and m.active(t,m.STABLE) and m.active(t,m.MANOR),"Establo y mansión terminados por los aldeanos")
	check(sim.routes.balanced() and m.valid(t,{}),"Costes y solares")
	if m.completed==5:
		var snap:=State.capture(sim)
		var copy:=State.restore(snap.duplicate(true))
		check(copy!=null and var_to_bytes(snap)==var_to_bytes(State.capture(copy)),"Guardar y recuperar los edificios")
		if copy:
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/lab/1651"))
			var file:=FileAccess.open("res://build/lab/1651/estates.bin",FileAccess.WRITE)
			file.store_buffer(var_to_bytes(snap))
			file.close()
		for i in range(3,5):
			check(not sim.nav.expedition(t.site.store,m.door(i)).is_empty(),"Acceso a "+m.NAMES[i])
	while not pending.is_empty() and t.tick-start<11000:
		sim.advance()
		validate(sim)
	print("EDIFICIOS | errores ",errors)
	quit(int(errors>0))
