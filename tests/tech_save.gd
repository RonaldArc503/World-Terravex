extends "res://tests/war_save.gd"

func save_sample(sim:Sim,label:String):
	var file:=FileAccess.open("res://build/lab/"+label+".bin",FileAccess.WRITE)
	file.store_buffer(var_to_bytes(State.capture(sim)))
	file.close()

func _initialize():
	var item:=Store._read("res://examples/guerra.sav",true)
	var sim:=State.restore(item.snapshot.world)
	var r:=sim.routes
	var original:=State.capture(sim)
	original.region.erase("technology")
	original.region.erase("culture")
	original.region.erase("river")
	original.region.erase("districts")
	original.region.erase("milling")
	check(var_to_bytes(original)==var_to_bytes(item.snapshot.world),"Fase 10 · misma guerra, personas y recursos")
	var march:PackedByteArray
	var fallen:=0
	var found:=false
	while sim.tick<360*280 and not found:
		sim.advance()
		validate(sim)
		for t in r.towns:
			if t.tech.order>=0 and not seen.has("Taller"):
				print("Fabricación ",sim.tick," ",t.number," · ",t.tech.ITEMS[t.tech.order]," por ",t.people[t.trades.crafter].first_name)
				compare(sim,"Taller")
				save_sample(sim,"taller")
			if t.tech.project>=0: compare(sim,"Investigación")
		if r.mode!=Routes.WAR: continue
		var a:=r.towns[r.origin]
		var b:=r.towns[r.dest]
		if r.leg==Routes.OUT and not a.tech.spears.is_empty() and not a.tech.armor.is_empty():
			if march.is_empty() and a.people[r.party[0]].waypoint>=a.people[r.party[0]].path.size()/2:
				march=var_to_bytes(State.capture(sim))
				compare(sim,"Equipamiento")
				var bad:Dictionary=bytes_to_var(march)
				bad.region.technology.villages[r.origin][5].append(a.tech.spears[0])
				check(State.restore(bad)==null,"Rechazo de arma duplicada")
				bad=bytes_to_var(march)
				bad.region.technology.villages[r.origin][0][0]=120
				check(State.restore(bad)==null,"Rechazo de progreso imposible")
			if r.campaign.battle_at>=0: compare(sim,"Batalla equipada")
		if r.leg==Routes.BACK:
			var count:=0
			for t in r.towns: count+=t.tech.fallen.size()
			if fallen!=count:
				print(sim.tick," ",r.campaign.last_result," bajas acumuladas ",count)
				fallen=count
				if not march.is_empty():
					found=true
					var file:=FileAccess.open("res://build/lab/tecnologia.bin",FileAccess.WRITE)
					file.store_buffer(march)
					file.close()
					compare(sim,"Bajas")
					for t in r.towns:
						print("Aldea ",t.number," · ",t.tech.progress," producidas ",t.tech.made," perdidas ",t.tech.lost)
						for id in t.tech.fallen:
							var p:=t.people[id]
							check(not p.alive and not p.booked and p.partner==-1 and p.gear==0 and p.cargo==t.EMPTY and p not in t.living and id not in r.party and t.trades.titles(t,id).is_empty() and t.trades.possessions(p).is_empty() and r.realms.seats[t.number].leader!=id,"Baja · "+p.first_name+" · "+str(id))
			march.clear()
	while not pending.is_empty() or r.mode==Routes.WAR:
		sim.advance()
		validate(sim)
	for label in ["Investigación","Taller","Equipamiento","Batalla equipada","Bajas"]: check(seen.has(label),label)
	for t in r.towns:
		var assigned:=true
		for person in t.living:
			if person.gear!=t.tech.kit(person.id) or (person.gear and not person.service.unit): assigned=false
		check(assigned and t.tech.valid(t,r) and r.balanced(),"Equipo personal contabilizado · "+str(t.number))
	print("TECNOLOGÍA | errores ",errors)
	quit(1 if errors else 0)
