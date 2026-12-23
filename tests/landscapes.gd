extends "res://tests/pioneers.gd"

const Map=Sim.Basin
const Opt=Map.Options

func _initialize():
	var counts:=[0,0,0,0]
	for seed_id in range(-512,512):
		var preset:=Opt.landscape(seed_id)
		counts[preset.rivers]+=1
		if preset.hills or preset.mountains or preset!=Opt.landscape(seed_id): check(false,"Perfil llano reproducible")
	print("Semillas por número de ríos ",counts)
	check(not counts.has(0),"Todas las variantes hidrológicas disponibles")
	for i in 6:
		var seed_id:=157313+i
		var options:=Opt.landscape(seed_id)
		options.size=144
		options.rivers=maxi(0,i-2)
		options.lakes=([0,1,3,1,2,3])[i]
		var m:=Map.new(seed_id,options)
		check(m.channels.size()==options.rivers and m.falls.is_empty(),"Cauces "+str(options.rivers))
		check(not m.HILL in m.geography and not m.MOUNTAIN in m.geography,"Sin colinas ni montañas")
		if options.rivers==0:
			check(m.ponds.size()==options.lakes,"Lagos independientes "+str(options.lakes))
			for p in m.ponds: check(m.distance_to_bank(p.x,p.y)<0.,"Centro inundado")
			for z in range(-m.extent,m.extent+1):
				if m.distance_to_bank(m.extent,z)<0. or m.distance_to_bank(z,m.extent)<0.: check(false,"Lago abierto")
			if not options.lakes: check(m.margin.to_byte_array().size()>0 and m.distance_to_bank(0.,0.)>m.extent,"Sin agua superficial")
		var sim:=Sim.new(m,24)
		var spot:=Vector2i.ZERO
		var placed:=false
		for k in 60:
			spot=Vector2i(k%20-10,(k/20)*10)
			if sim.place(Sim.HUMAN,spot):
				placed=true
				break
		check(placed,"Fundación")
		if not placed: continue
		for j in 9: sim.place(Sim.HUMAN,spot)
		for j in (2300 if i<=1 else 50): sim.advance()
		if options.rivers==0:
			check(sim.town.inland() and sim.town.culture.dock==Town.Site.NONE and sim.town.crossing.span==Vector2i.ZERO,"Agua de manantial sin puerto ni puente")
			if i<=1: check(sim.town.completed>=2,"Refugios en la llanura")
		var copy:=State.restore(State.capture(sim))
		print("Semilla ",seed_id," · ríos ",options.rivers," · lagos ",options.lakes," · casas ",sim.town.completed," · personas ",sim.routes.total())
		check(copy!=null and copy.map.margin==m.margin and copy.map.elevation==m.elevation and copy.map.geography==m.geography and copy.routes.balanced(),"Recarga idéntica")
	var legacy:=State.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	check(legacy!=null and legacy.routes.total()==35 and not legacy.map.settings.has("layout"),"Partida anterior conserva su geografía")
	print("GEOGRAFÍA · errores ",errors)
	quit(int(errors>0))
