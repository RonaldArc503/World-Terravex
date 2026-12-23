extends "res://tests/strategic_war.gd"

# Exercise the live survey queue, including a stronger foreign work site
# inside the defender's existing, walkable outskirts.
func site(net) -> int:
	var land=net.territory
	var best:=-1
	var distance:=INF
	var home:Town=net.towns[1]
	for k:int in land.occupied:
		if land.owner(k)!=1 or land.seeds.has(k): continue
		if land._influence(k,land.costs[k])!=land.field[k]: continue
		var c:Vector2i=land.cell(k)
		if land.strength(c)<12 or land.strength(c)>36 or not home.wards._reachable(home,c): continue
		if c.distance_squared_to(home.site.store)<36: continue
		var d:=c.distance_to(net.towns[0].site.store)
		if d<distance:
			best=k
			distance=d
	return best

func press(net,k:int,power:int):
	var land=net.territory
	land.sources[0][k]=(power<<16)|(1<<3)|land.Use.FARM
	land._reseed(k)
	while land.cursor<land.pending.size(): land._process(net,land.BUDGET)

# Growth from a neighbouring province must work even with no building
# inside the victim's realm. Use an actual survey of new work in the town.
func expansion(sim:Sim):
	var net:=sim.routes
	var land:=net.territory
	for k:int in land.edges:
		var attacker:=land.owner(k)
		for delta in [1,-1,land.width,-land.width]:
			var v:int=k+delta
			var defender:=land.owner(v)
			if defender<0 or defender==attacker or land.n.bank[k]!=land.n.bank[v]: continue
			if land.field[v]>>16>35 or land.seeds.has(k) or land.seeds.has(v): continue
			var key:=net.realms.pair(attacker,defender)
			for i in [attacker,defender]: net.campaign.truce[i]=0
			check(net.strategy.declare(net,attacker,defender,"Incursión",0,true,false)>0,"Conflicto fronterizo declarado antes de ocupar")
			var t:=net.towns[attacker]
			var h:=Town.Hut.new()
			h.kind=Town.HOUSE
			h.stage=4
			h.door=land.cell(k)
			t.huts.append(h)
			for step in 10:
				land._inspect(net,attacker,false)
				while land.cursor<land.pending.size(): land._process(net,land.BUDGET)
				if land.incursions.has(v): break
			check(net.strategy.enemies.has(key) and land.owner(v)==defender and land.incursions.get(v,-1)==attacker,"Una vivienda propia expande su influencia sobre la frontera vecina")
			return
	check(false,"Falta una frontera terrestre en el ejemplo")

func _initialize():
	var sim:=region()
	var net:=sim.routes
	var s:=net.strategy
	var r:=net.realms
	var land:=net.territory
	var pair:=r.pair(0,1)
	var home:=net.towns[1]
	for i in [0,1]: net.campaign.truce[i]=0
	land._politics(net)
	while land.cursor<land.pending.size(): land._process(net,land.BUDGET)
	expansion(State.restore(State.capture(sim)))
	var k:=site(net)
	check(k>=0 and not s.enemies.has(pair),"Frontera habitada en paz")
	if k<0: quit(1); return
	var c:=land.cell(k)
	var original:=land.strength(c)
	var serial:=s.serial
	print("Puesto ",c," a ",c.distance_to(home.site.store)," m · fuerza ",original," · tick ",home.tick)
	r._change(pair,home.family.clock,r.ALLY,"alianza",true)
	press(net,k,original+1)
	check(s.serial==serial and land.flag(k)==1,"Los socios respetan el título local")
	r._change(pair,home.family.clock,-r.ties[pair].score,"neutral")
	press(net,k,original)
	check(s.serial==serial and land.flag(k)==1,"Igualdad de fuerza en el lindero")
	press(net,k,original+6)
	check(s.serial==serial and land.flag(k)==1 and not land.incursions.has(k),"La presión extranjera no toma terreno en paz")
	check(s.declare(net,0,1,"Incursión",0,true,false)>0,"Guerra antes de la incursión")
	press(net,k,original+7)
	check(s.enemies.has(pair) and s.serial==serial+1,"La primera incursión respeta la guerra ya declarada")
	if not s.enemies.has(pair): quit(1); return
	var w:Dictionary=s.wars[s.enemies[pair]]
	check(w.attacks[pair]==0 and "Incursión" in w.objective,"Agresor y motivo correctos")
	check(land.owner(k)==1 and land.flag(k)==0 and land.contested(k,net),"Ocupación provisional, sin perder el municipio")
	press(net,k,original+9)
	check(s.serial==serial+1 and s.counters.has(1),"Una declaración y orden de respuesta")
	var snapshot:=var_to_bytes(State.capture(sim))
	var restored:=State.restore(bytes_to_var(snapshot))
	check(restored!=null and restored.routes.territory.incursions==land.incursions and restored.routes.territory.patrols==land.patrols,"Se conserva la disputa al cargar")
	if restored:
		var copy:=restored.routes
		copy.strategy.peace(copy,0,1)
		check(copy.territory.flag(k)==1 and not copy.territory.patrols.has(1),"La paz devuelve la franja")
		press(copy,k,original+12)
		check(copy.strategy.serial==s.serial and copy.territory.flag(k)==1,"La tregua impide volver a ocupar")
	var bad:Dictionary=bytes_to_var(snapshot)
	bad.region.territory.incursions[k]=1
	check(State.restore(bad)==null,"Rechazo de un ocupante de la propia corona")
	var replay:=State.restore(bytes_to_var(snapshot))
	var reached:=false
	var start:=home.tick
	var marched:=false
	for j in 450:
		sim.advance()
		if replay: replay.advance()
		for p in home.living:
			if not p.service.unit: continue
			if p.task==Town.ROAM and p.service.post==Army.RECLAIM and p.objective.distance_squared_to(c)<=9 and p.walking():
				marched=true
			# Both the border round and the dispatched guard may liberate
			# the cell. Arrival can clear ROAM in that very same tick.
			if p.service.post in [0,Army.RECLAIM] and p.cell.distance_squared_to(c)<=9: reached=true
		if land.flag(k)==1: break
	print("Respuesta en ",home.tick-start," pasos · patrulla ",marched," · contacto ",reached)
	check(marched and reached and land.owner(k)==1 and land.flag(k)==1 and not land.incursions.has(k),"Recuperación física por la guardia")
	check(replay!=null and var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(replay)),"La patrulla mantiene el resultado tras recargar")
	check(net.balanced(),"Balance de recursos")
	print("FRONTERA | errores ",errors)
	quit(int(errors>0))
