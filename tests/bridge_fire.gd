extends "res://tests/terrain_response.gd"

const Nature=preload("res://simulation/nature.gd")
const Store=preload("res://persistence/save_store.gd")
const LAB:="res://build/lab/archipielago/"

static func bridge(diagonal:=false) -> Sim:
	var map:=Sim.Basin.new(54421,{"size":192,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	var net:=sim.routes
	for side:int in [-1,1]:
		var center:=Vector2i(51,37)*side if diagonal else Vector2i(39,6)*side
		var brush:={}
		for y in range(-24,25):
			for x in range(-22,23): brush[center+Vector2i(x,y)]=1.
		map.edits.begin()
		map.edits.paint(sim,map.edits.LAND,brush,1.)
		map.edits.commit()
		for i in 24:
			if not sim.place(sim.HUMAN,center): return null
	if not net.strategy.alliance(net,0,1): return null
	for i in 8500:
		sim.advance()
		if net.road(0,1)>=0: return sim
	return null

func save_phase(sim:Sim,label:String):
	var f:=FileAccess.open(LAB+label+".bin",FileAccess.WRITE)
	f.store_var(State.capture(sim))
	f.close()
	roundtrip(sim,label)

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LAB))
	var sim:=bridge()
	check(sim!=null,"Obra aliada")
	if sim:
		for t in sim.routes.towns:
			if t.crossing.seaway:
				_test(sim,t,true)
				break
	var river:=State.restore(Store._read("res://examples/culturas.sav",true).snapshot.world)
	var found:=false
	for t in river.routes.towns:
		if t.crossing.span==Vector2i.ZERO: continue
		found=true
		_test(river,t,false)
		break
	check(found,"Puente fluvial")
	print("RAYO EN PUENTE · errores ",failures)
	quit(int(failures>0))

func _test(sim:Sim,t:Sim.Settlement,sea:bool):
	var tag:="mar" if sea else "rio"
	var b:=t.crossing
	var step:=b.length()/2
	var v:=b.cell(step)
	var point:=b.deck_point(t,step)
	var net:=sim.routes
	save_phase(sim,"intacto-"+tag)
	var storm:=State.restore(State.capture(sim))
	if sea: test_evacuation(State.restore(State.capture(sim)),t.number,step)
	check(Nature.cast(sim,point,true) and sim.weather.lit and b.burning(),"Fuego en el punto de impacto")
	check(b.gaps.has(step) and not t.nav.walkable(v) and b.solid(1) and b.solid(b.length()-1),"Rotura localizada")
	if sea: check(net.road(0,1)<0,"Sin ruta por el hueco")
	check(net.balanced(),"Sin coste de demolición")
	print(tag," · ",v," · ",b.gaps," · ",b.length()," tramos")
	save_phase(sim,"rayo-"+tag)
	var copy:=State.restore(State.capture(sim))
	if copy:
		var town:=copy.routes.towns[t.number]
		check(town.crossing.gaps==b.gaps and not copy.nav.walkable(v),"Conservar fuego tras cargar")
		check(copy.wild.Brigade.cool(town,v,5)>0 and not town.crossing.burning() and not copy.nav.walkable(v),"Apagar mantiene la rotura")
		save_phase(copy,"apagado-"+tag)
	var bad:=State.capture(sim)
	bad.region.deck_gaps[t.number][0]=180
	check(State.restore(bad)==null,"Rechazar corte en estribo")
	if storm:
		var w:=storm.weather
		w.mode=w.STORM
		w.sky=w.STORM
		w.until=0
		w.aim=v
		w._strike(storm)
		check(w.last_cell==v and w.lit and storm.routes.towns[t.number].crossing.burning(),"Rayo de tormenta")
		roundtrip(storm,"Tormenta "+tag)
	if not sea: return
	var partial:=false
	for i in 680:
		sim.advance()
		if not partial and b.gaps.size()==1:
			check(net.road(0,1)<0,"Paso cerrado durante la reparación")
			roundtrip(sim,"Reparación parcial")
			partial=true
		if b.gaps.is_empty(): break
	check(partial and b.gaps.is_empty() and net.road(0,1)>=0 and t.nav.walkable(v) and net.balanced(),"Reparación con madera y reapertura")
	save_phase(sim,"reparado-"+tag)

func test_evacuation(sim:Sim,owner:int,step:int):
	var t:=sim.routes.towns[owner]
	var deck:=t.crossing
	for p in t.living:
		if p.age<18 or p.booked or p.service.unit or p.service.alert or p.cargo!=t.EMPTY or p.peer>=0: continue
		if p.travel>0.:
			t.nav.reserve(p.cell,Vector2i(p.path[p.waypoint]),-1)
			p.travel=0.
		t._release(p)
		t.nav.occupied[t.nav.index(p.cell)]-=1
		p.cell=deck.cell(step)
		p.current=deck.deck_point(t,step)
		p.previous=p.current
		t.nav.occupied[t.nav.index(p.cell)]+=1
		check(t._plan(p,t.ROAM,deck.cell(step+3),0),"Cruce en curso")
		Nature.cast(sim,p.current,true)
		check(p.alive and t.nav.walkable(p.cell) and p.cell!=deck.cell(step),"Refugio en el tablero intacto")
		check(t.nav.occupied[t.nav.index(deck.cell(step))]==0,"Reserva del hueco liberada")
		roundtrip(sim,"Evacuación")
		Nature.cast(sim,deck.deck_point(t,4),true)
		check(deck.gaps.size()==4,"Dos impactos separados")
		roundtrip(sim,"Dos impactos")
		paint(sim,Rect2i(deck.cell(4),Vector2i.ONE),sim.map.edits.LAND)
		check(deck.gaps.is_empty() and t.nav.deck_gaps.is_empty() and deck.seaway.broken,"Transformación tras el incendio")
		roundtrip(sim,"Costa transformada")
		return
	check(false,"Falta un caminante")
