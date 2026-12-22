extends "res://tests/army.gd"

func _initialize():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),2,false)
	var w:=sim.weather
	var kinds:={}
	var snap:Dictionary
	var before:=sim.rng.state
	w._roll(sim,0,100)
	w._target(sim)
	check(sim.rng.state==before,"Clima sin consumir la secuencia de la fauna")
	for i in 4600:
		sim.advance()
		kinds[w.sky]=true
		if w.sky==w.STORM and w.next_bolt==sim.tick+1 and snap.is_empty():
			snap=State.capture(sim)
	check(kinds.has(w.CLEAR) and kinds.has(w.RAIN) and kinds.has(w.STORM),"Ciclo automático con los tres estados")
	print("Ciclo natural · rayos ",w.strikes," · igniciones ",w.ignitions," · apagados ",w.quenched)
	check(w.strikes>0 and not snap.is_empty(),"Tormenta autónoma")
	if not snap.is_empty():
		var a:=State.restore(snap.duplicate(true))
		var b:=State.restore(snap.duplicate(true))
		check(a!=null and b!=null,"Cargar antes del impacto")
		if a and b:
			a.advance()
			b.advance()
			check(a.weather.strikes==snap.weather.strikes+1 and a.weather.last_cell==b.weather.last_cell,"Impacto reproducible")
			for i in 250:
				a.advance()
				b.advance()
			check(var_to_bytes(State.capture(a))==var_to_bytes(State.capture(b)),"Continuidad tras 250 pasos")
		for key in ["amount","next","aim","sky"]:
			var bad:=snap.duplicate(true)
			bad.weather[key]=Vector2i(999999,0) if key=="aim" else -1
			check(State.restore(bad)==null,"Rechazar estado inválido · "+key)
	_ignition()
	_rain()
	print("CLIMA | errores ",errors)
	quit(int(errors>0))

func _ignition():
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":144}),2,false)
	var w:=sim.weather
	var c:Vector2i=sim.eco.trees.keys()[0]
	w.choose(sim,w.STORM,c)
	var copy:=State.restore(State.capture(sim))
	check(copy!=null and copy.weather.aim==c,"Guardar el punto de la primera descarga")
	for i in 17:
		sim.advance()
		if copy: copy.advance()
	check(w.strikes==1 and w.lit and w.last_cell==c and sim.wild.fires.has(c),"Rayo sobre árbol seco inicia un incendio")
	check(copy!=null and var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)),"Mismo mundo tras recuperar la tormenta")
	sim.wild.douse(c,0)
	for z in range(-10,11):
		for x in range(-10,11):
			var v:=c+Vector2i(x,z)
			if sim.eco.trees.has(v): sim.wild.wet[v]=sim.tick+180
	w.aim=c
	w._strike(sim)
	check(not w.lit and not sim.wild.fires.has(c),"La madera recién apagada resiste otro rayo")
	w.choose(sim,w.CLEAR)
	for i in 60: sim.advance()
	check(w.amount==0 and w.strikes==2 and w.next_bolt==0,"Despejar cancela las descargas y desvanece la lluvia")

func _rain():
	var sim:=load_war("molinos")
	var t:=sim.town
	var w:=sim.weather
	var k:=Vector2i(Town.Damage.HOUSE,0)
	t.damage.strike(t,k,8,true)
	var n:=0
	for c in sim.eco.trees:
		if c.distance_squared_to(t.site.store)<2500: continue
		if sim.wild.light(sim,c): n+=1
		if n==40: break
	var dry:=State.restore(State.capture(sim))
	check(dry!=null,"Escenario seco de control")
	if not dry: return
	dry.weather.choose(dry,w.CLEAR)
	w.choose(sim,w.RAIN)
	for i in 110:
		sim.advance()
		dry.advance()
		if i==19: check(not sim.wild.fires.is_empty(),"No se apagan todos al empezar a llover")
	print("Focos al cabo de 11 segundos · seco ",dry.wild.fires.size()," · lluvia ",sim.wild.fires.size()," · apagados por agua ",w.quenched)
	check(w.quenched>0 and sim.wild.fires.size()<dry.wild.fires.size(),"La lluvia frena la propagación y apaga árboles")
	check(t.damage.sites[k].fire<dry.town.damage.sites[k].fire or t.damage.sites[k].fire==0,"La lluvia ayuda en los tejados")
	check(sim.routes.balanced(),"Conservación de materiales")
