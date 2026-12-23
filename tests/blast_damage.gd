extends "res://tests/army.gd"

const Damage=Town.Damage

func _initialize():
	_wave()
	_previous_wave()
	_legacy_wave()
	_edge()
	_kingdom()
	_worksite()
	_repair()
	print("DESTRUCCIÓN · errores ",errors)
	quit(int(errors>0))

func _wave():
	var sim:=load_war("molinos")
	var powers:=sim.powers
	var radius:int=powers.RADIUS[powers.TSAR]
	check(radius==77 and sim.map.craters.RADIUS==22,"Anillos de apuntado · onda de 77 y cráter de 22 casillas")
	# Keep the last ring and a control cell inside the fixture.
	var center:=sim.town.site.store
	center.x=sim.nav.area.end.x-radius-2
	var rim:=center+Vector2i(radius,0)
	powers.cast(sim,powers.TSAR,center)
	powers.update(sim,2.09)
	check(sim.eco.ash.is_empty(),"La Zar aún está cayendo a los 2,09 s")
	# Respect the normal per-frame budget for casualties.
	powers.update(sim,.01)
	for i in 43: powers.update(sim,.04)
	var event:Dictionary=powers.events[0]
	var reached:=floori(powers.front(powers.TSAR,1.72)*radius)
	check(event.terrain_ring==reached+1 and reached==45 and not sim.eco.ash.has(rim),"La onda y el daño avanzan juntos · %d de %d a los 1,72 s"%[reached,radius])
	var copy:=State.restore(State.capture(sim))
	check(copy!=null,"Guardar durante la expansión lenta")
	if not copy: return
	for world in [sim,copy]:
		for i in 56: world.powers.update(world,.04)
		world.powers.update(world,.03)
		check(world.powers.events[0].terrain_ring==radius and not world.eco.ash.has(rim),"A los 3,99 s aún no ha alcanzado el borde")
		world.powers.update(world,.01)
		check(world.powers.events[0].get("done",false) and world.eco.ash.has(rim) and not world.eco.ash.has(rim+Vector2i.RIGHT),"A los 4 s alcanza %d casillas y respeta la siguiente"%radius)
		world.powers.update(world,4.01)
		check(world.powers.events.is_empty(),"Fin de la nube a los 8 s")
	check(sim.eco.ash==copy.eco.ash and sim.town.damage.sites==copy.town.damage.sites,"Misma destrucción al continuar la partida")
	check(powers.front(powers.NUCLEAR,.91)==1. and powers.front(powers.NUCLEAR,.9)<1.,"La nuclear conserva su onda de 0,91 s")

func _previous_wave():
	var sim:=load_war("asedio")
	var center:=sim.town.site.store
	sim.powers.cast(sim,sim.powers.TSAR,center)
	var data:=State.capture(sim)
	data.powers.events[0].radius=112
	var old:=State.restore(data)
	check(old!=null,"Recuperar una Zar de 112 casillas en vuelo")
	if not old: return
	old.powers.update(old,2.4)
	var resumed:=State.restore(State.capture(old))
	check(resumed!=null and resumed.powers.events[0].targets.size()==113,"Recargar los anillos originales antes de abrir el cráter")
	if not resumed: return
	for i in 38: resumed.powers.update(resumed,.1)
	var wave:Dictionary=resumed.powers.events[0]
	check(wave.terrain_ring==113 and wave.counts.y==145,"La onda guardada alcanza las 145 estructuras del asedio")
	check(resumed.map.craters.centers.has(center) and not resumed.map.craters.flood.is_empty(),"La Zar guardada conserva el cráter y la entrada de agua")
	resumed.powers.cast(resumed,resumed.powers.TSAR,center)
	check(resumed.powers.events[1].radius==77,"El siguiente lanzamiento usa el radio nuevo")

func _legacy_wave():
	var sim:=load_war("molinos")
	var center:=sim.town.site.store
	sim.powers.cast(sim,sim.powers.TSAR,center)
	var data:=State.capture(sim)
	data.powers.events[0].erase("radius")
	var old:=State.restore(data)
	check(old!=null,"Recuperar una Zar antigua en vuelo")
	if not old: return
	old.powers.update(old,2.1)
	for i in 43: old.powers.update(old,.04)
	check(old.powers.events[0].ring==34,"La onda antigua conserva su velocidad")
	var halfway:=State.capture(old)
	halfway.powers.events[0].erase("terrain_ring")
	var resumed:=State.restore(halfway)
	check(resumed!=null,"Recuperar una onda antigua a mitad de camino")
	if not resumed: return
	resumed.powers.update(resumed,.52)
	check(resumed.eco.ash.size()==4513 and resumed.eco.ash.has(center+Vector2i(38,0)) and not resumed.eco.ash.has(center+Vector2i(39,0)),"La partida antigua conserva el radio de 38 casillas")
	data.powers.events[0].radius=100000
	check(State.restore(data)==null,"Rechazar un radio no válido antes de reservar casillas")

func _edge():
	var sim:=load_war("molinos")
	var t:=sim.town
	var key:=Vector2i(Damage.HOUSE,0)
	var hit:=t.huts[0].origin-Vector2i(12,0)
	check(sim.nav.area.has_point(hit),"Centro válido en el mapa")
	var total:=t.damage.targets(t,true,true).size()
	var kept:=0
	var leveled:=0
	print(sim.powers.impact(sim,sim.powers.NUCLEAR,hit))
	for k:Vector2i in t.damage.targets(t,true,true):
		if t.damage.leveled(k.x,k.y): leveled+=1
		else: kept+=1
	check(t.damage.leveled(key.x,key.y) and t.damage.sites[key].hp==0,"La última casilla nuclear derriba la vivienda completa")
	check(kept>0 and leveled>0 and total==kept+leveled,"Nuclear localizada · %d arrasados y %d fuera"%[leveled,kept])
	var untouched:=true
	for i in t.huts.size():
		var h:=t.huts[i]
		var inside:=false
		var size:Vector2i=Town.Plan.SIZES[h.kind]
		for y in size.y:
			for x in size.x:
				if hit.distance_squared_to(h.origin+Vector2i(x,y))<=144: inside=true
		if inside!=t.damage.leveled(Damage.HOUSE,i): untouched=false
	check(untouched,"Ninguna vivienda completamente exterior recibe daño")
	check(State.restore(State.capture(sim))!=null and sim.routes.balanced(),"Guardar el impacto parcial en la ciudad")

func _kingdom():
	var sim:=load_war("asedio")
	var net:=sim.routes
	var t:=net.towns[net.dest]
	var index:=t.works.alarm
	var gate:Vector2i=t.works.gates[index].cell
	var center:=net.towns[0].site.store
	var count:=0
	for town in net.towns: count+=town.damage.targets(town,true,true).size()
	print("Reino en asedio · ",net.towns.size()," ciudades · ",count," estructuras")
	print(sim.powers.impact(sim,sim.powers.TSAR,center))
	var remains:=0
	var leveled:=0
	var mismatches:=0
	for town in net.towns:
		for k:Vector2i in town.damage.targets(town,true,true):
			var gone:=town.damage.leveled(k.x,k.y)
			if gone!=(town.damage.blast_distance(town,k,center)<=77.): mismatches+=1
			if gone: leveled+=1
			else: remains+=1
	check(net.towns.size()==4 and mismatches==0 and leveled==143 and remains==2 and leveled+remains==count,"Cuatro ciudades · %d estructuras arrasadas dentro del radio y %d intactas fuera"%[leveled,remains])
	check(t.damage.leveled(Damage.GATE,index) and not t.nav.barred.has(gate) and t.works.alarm<0,"La reja destruida no bloquea el paso")
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and net.balanced(),"Recarga del asedio con puerta arrasada")
	if copy:
		for i in 50: copy.advance()
		check(State.restore(State.capture(copy))!=null and copy.routes.balanced(),"Continuidad del reino tras 50 pasos")

func _worksite():
	var sim:=load_war("molinos")
	var t:=sim.town
	while t.living.size()<100:
		if not sim.place(Sim.HUMAN,t.site.store): break
	for i in 90: sim.advance()
	var works:=t.huts.size()-t.completed
	check(works>0,"Obras reales en curso · "+str(works))
	var key:=Vector2i(Damage.HOUSE,0)
	t.damage.strike(t,key,100,false)
	check(not t.damage.leveled(key.x,key.y),"Las ruinas ordinarias conservan su aspecto")
	var expected:=t.damage.targets(t,true,true).size()-1
	var report:=sim.powers.impact(sim,sim.powers.TSAR,t.site.store)
	print(report)
	check(report.contains("· %d edificios ·"%expected) and t.damage.leveled(key.x,key.y),"Limpia una ruina anterior sin contarla de nuevo")
	var left:=0
	for i in t.huts.size():
		if not t.damage.leveled(Damage.HOUSE,i): left+=1
	check(left==0,"Las obras también desaparecen")
	var again:=sim.powers.impact(sim,sim.powers.TSAR,t.site.store)
	check(again.contains("· 0 edificios ·"),"Sin doble conteo al repetir")
	t.damage.sites[key].erase("leveled")
	var legacy:=State.restore(State.capture(sim))
	check(legacy!=null and legacy.town.damage.leveled(key.x,key.y),"Importar una ruina antigua bajo ceniza de la Zar")
	t.damage.sites[key].leveled=true
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and sim.routes.balanced(),"Recarga de obras arrasadas")
	if copy:
		for i in 2100: copy.advance()
		check(copy.eco.ash.is_empty() and copy.town.damage.leveled(key.x,key.y),"La regeneración del suelo no reconstruye casas")

func _repair():
	var sim:=load_war("molinos")
	var t:=sim.town
	var key:=Vector2i(Damage.HOUSE,0)
	t.damage.level(t,key)
	var stock:=t.stock
	for i in 900:
		t.tick+=1
		t.damage.advance(t,false)
	check(t.damage.available(key.x,key.y) and not t.damage.leveled(key.x,key.y) and stock-t.stock==Vector2i(3,2),"Reconstrucción con aporte real de materiales y mano de obra")
