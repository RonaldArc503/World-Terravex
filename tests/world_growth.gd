extends "res://tests/pioneers.gd"

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),60,true)
	var net:=sim.routes
	while net.total()<100:
		if not sim.place(Sim.HUMAN,sim.town.site.store):
			quit(1)
			return
	if not group(sim,far_cell(sim),100):
		quit(1)
		return
	var natural:="--natural" in OS.get_cmdline_user_args()
	var done:=false
	var checked_rates:=false
	for i in 85:
		for j in 360:
			# Isolate reproduction from emigration and war. These are scenario
			# inputs only. Builders still have to deliver the stock and finish.
			net.next_found=net.towns[0].tick+360
			net.next_move=net.next_found
			if j%30==0:
				for t in net.towns:
					net.campaign.truce[t.number]=t.family.clock+360
					if natural: continue
					if t.depot>=0:
						var supplies:=Vector2i(maxi(0,26-t.stock.x-t.incoming(Town.WOOD,t.depot)),maxi(0,13-t.stock.y-t.incoming(Town.STONE,t.depot)))
						t.stock+=supplies
						t.eco.logged+=supplies.x
						t.eco.quarried+=supplies.y
					if t.granary>=0:
						var food:=maxi(0,net._space(t,Town.GRAIN)-8)
						t.grain+=food
						t.harvested+=food
			sim.advance()
			if not natural and not checked_rates and j%30==29:
				for person in sim.town.living:
					if person.due<=sim.town.family.clock or person.due>sim.town.family.clock+30: continue
					checked_rates=true
					var sample:=var_to_bytes(State.capture(sim))
					var expected:=PackedByteArray()
					for rate in range(1,6):
						var clone:=State.restore(bytes_to_var(sample))
						if clone==null:
							check(false,"Carga antes del nacimiento")
							break
						var before:=clone.town.family.births
						for frame in 60*Sim.GROUPS/rate:
							for slice in rate: clone.advance_slice()
						var result:=var_to_bytes(State.capture(clone))
						if expected.is_empty(): expected=result
						check(clone.town.family.births>before and result==expected,"Nacimiento y mismo estado ×"+str(rate))
					break
		for t in net.towns:
			print("Año ",i+1," aldea ",t.number," pob ",t.living.size()," edificios ",t.completed," camas ",t.family.beds(t)," campos ",t.fields.size()," grano ",t.grain," comidas ",t.family._free_food(t)," parejas ",t.family.unions," bebés ",t.family.births," embarazos ",t.family.pending_births(t)," almacén ",t.stock," ejército ",net.census(t.number).own_army," tierra ",net.territory.sizes[t.number])
		done=true
		for t in net.towns:
			if not t.living.any(func(p): return p.mother>=0 and p.age>=18): done=false
		if done: break
	for t in net.towns:
		var born:=t.living.filter(func(p): return p.mother>=0 and p.father>=0)
		check(born.size()==t.family.births and born.size()>0,"Nacimientos con dos progenitores · "+str(t.number))
		check(born.any(func(p): return p.age>=18),"Segunda generación adulta · "+str(t.number))
		check(t.living.size()==100+t.family.births+t.family.arrivals-(94 if t.number==0 else 100)-t.family.deaths and t.living.size()==net.census(t.number).own,"Entidades y censo · "+str(t.number))
	if not natural: check(checked_rates,"Gestación en las cinco velocidades")
	check(net.balanced(),"Recursos de las dos aldeas")
	var snapshot:=State.capture(sim)
	check(State.restore(snapshot)!=null,"Recarga de las dos poblaciones")
	print("POBLACIONES | errores ",errors)
	quit(1 if errors else 0)
