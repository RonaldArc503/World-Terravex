extends "res://tests/war_save.gd"

const DIR:="res://build/lab/murallas/"
var captured:={}
var last:={}

func snap(sim:Sim,id:int,label:String,verify:=false):
	if captured.has(label): return
	captured[label]=true
	var file:=FileAccess.open(DIR+label+".bin",FileAccess.WRITE)
	file.store_buffer(var_to_bytes([id,State.capture(sim)]))
	file.close()
	print(label," · ",sim.tick," · aldea ",id," · pavimento ",sim.nav.paved.size()," · ",sim.routes.towns[id].works.gates)
	if verify: compare(sim,label)

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var item:=Store._read("res://examples/batalla.sav",true)
	var sim:=State.restore(item.snapshot.world)
	check(sim!=null and var_to_bytes(State.capture(sim))==var_to_bytes(item.snapshot.world),"Batalla original intacta")
	if not sim:
		quit(1)
		return
	var net:=sim.routes
	var tick:=sim.tick
	var count:=net.campaign.wars
	var siege:=-1
	var closed:={}
	var best:=0
	print("Caminos iniciales ",net.links," · pasos previos ",net.uses)
	for t in net.towns: print(t.number," · plaza ",t.site.store," · almacén ",t.stock," · población ",t.living.size())
	for step in 24000:
		sim.advance()
		validate(sim)
		if step%60==0:
			if not net.balanced() or not net.campaign.valid(net):
				check(false,"Balance en "+str(sim.tick))
				break
			var used:={}
			for t in net.towns:
				if not t.works.valid(t,net,used):
					check(false,"Defensa de %d en %d"%[t.number,sim.tick])
					quit(1)
					return
		if step%1800==0: print("Avance ",step," · firme ",sim.nav.paved.size()," · guerras ",net.campaign.wars)
		for t in net.towns:
			var w:=t.works
			if w.worker>=0 and not t.people[w.worker].walking():
				if w.job==w.ROAD: snap(sim,t.number,"camino",true)
				elif w.job==w.TIMBER: snap(sim,t.number,"obra",true)
				elif w.job==w.REPAIR: snap(sim,t.number,"reparacion",true)
			for i in w.gates.size():
				var g:=w.gates[i]
				if g.level==1: snap(sim,t.number,"madera")
				if g.level==2:
					snap(sim,t.number,"piedra")
					var length:int=g.left+g.right
					if length>best:
						best=length
						captured.erase("muralla")
						snap(sim,t.number,"muralla")
			# Since 16.4 each strategic front has its own path and shutter.
			# The global leg may describe a merchant in a different town.
			if closed.has(t.number) and w.alarm<0:
				check(not sim.nav.barred.has(closed[t.number]),"Reapertura del frente de "+str(t.number))
				closed.erase(t.number)
				snap(sim,t.number,"regreso",true)
			if w.alarm<0: continue
			var front:Dictionary=net.strategy.siege(t.number)
			if not front.is_empty():
				var door:Vector2i=w.gates[w.alarm].cell
				if front.phase==net.strategy.OCCUPY:
					if sim.nav.barred.has(door): check(false,"Puerta cerrada tras capitular")
					continue
				if not sim.nav.barred.has(door): check(false,"Rastrillo abierto en el frente")
				closed[t.number]=door
				if front.phase==net.strategy.MARCH:
					snap(sim,t.number,"alerta",true)
					for id in front.party:
						var path:=t.people[id].path
						if path.has(Vector2(door)) or path[-1]==Vector2(t.site.store): check(false,"La columna cruzó el rastrillo")
				else: snap(sim,t.number,"frente",true)
				continue
			if net.leg==net.OUT:
				if sim.nav.barred.size()!=3: check(false,"Rastrillo abierto durante el ataque")
				if net.campaign.battle_at<0:
					snap(sim,t.number,"alerta",true)
					if net.war_path().size()>=net.roads[net.road(net.origin,net.dest)].size(): check(false,"Marcha sin intercepción")
				else:
					siege=t.number
					snap(sim,t.number,"asedio",true)
			elif net.leg==net.BACK and siege>=0:
				check(sim.nav.barred.is_empty(),"Reapertura del camino")
				print("Resolución ",net.campaign.last_result)
				snap(sim,t.number,"regreso",true)
				siege=-1
		if captured.has("regreso") and captured.has("piedra") and captured.has("reparacion") and pending.is_empty(): break
	while not pending.is_empty():
		sim.advance()
		validate(sim)
	print("Pasos ",sim.tick-tick," · campañas ",net.campaign.wars-count," · firme ",sim.nav.paved.size())
	for t in net.towns:
		print("Aldea ",t.number," · puertas ",t.works.gates," · tramos ",t.works.sections.size()," · reparaciones ",t.works.repairs)
		for h in t.huts:
			if sim.nav.expedition(t.site.store,h.door).is_empty(): check(false,"Entrada bloqueada")
	check(sim.nav.paved.size()>0 and captured.has("piedra") and captured.has("madera"),"Caminos y dos etapas de muralla")
	check(captured.has("regreso"),"Asedio y retirada")
	check(captured.has("reparacion") and net.towns.any(func(t): return t.works.repairs>0),"Reparación tras un ataque")
	check(State.restore(State.capture(sim))!=null and net.balanced(),"Continuidad final")
	print("FORTIFICACIONES | errores ",errors)
	quit(1 if errors else 0)
