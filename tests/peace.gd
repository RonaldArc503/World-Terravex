extends "res://tests/court.gd"

# Two crowns in a hand-painted ocean. Diplomacy should work even before
# lumber, roads, a court or a dock can be obtained.
static func islands() -> Sim:
	var map:=Sim.Basin.new(54421,{"size":144,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	for side in [-1,1]:
		var brush:={}
		for y in range(-16,17):
			for x in range(-17,18):
				if x*x+y*y+9*sin(y*.55)+11*sin(x*.35)<241:
					brush[Vector2i(x+side*23,y)]=1.
		map.edits.begin()
		map.edits.paint(sim,map.edits.LAND,brush,1.)
		map.edits.commit()
		for y in 7:
			if sim.place(Sim.HUMAN,Vector2i(side*23,y)): break
		for i in 15:
			sim.place(Sim.HUMAN,sim.routes.towns[-1].site.store)
	return sim

func verify(sim:Sim,a:int,b:int,label:String):
	var copy:=State.restore(State.capture(sim))
	check(copy!=null,label+" · abrir partida")
	if not copy: return
	var n:=copy.routes
	for step in 40: copy.advance()
	check(n.strategy.allied(n,b,a) and not n.strategy.enemies.has(n.realms.pair(a,b)),label+" · alianza recíproca")
	check(n.balanced(),label+" · recursos conservados")

func isolated():
	var sim:=islands()
	var n:=sim.routes
	var s:=n.strategy
	check(n.towns.size()==2 and n.road(0,1)<0,"Dos islas sin caminos")
	check(not s.alliance(n,-1,0) and not s.alliance(n,0,0) and not s.alliance(n,0,9),"Descartar objetivos inválidos")
	check(s.alliance(n,0,1) and s.allied(n,1,0),"Alianza entre islas sin ruta")
	check(not s.alliance(n,1,0),"No duplicar el pacto")
	verify(sim,0,1,"Océano")
	check(s.incite(n,1,0)>0 and not s.allied(n,0,1),"Una orden de guerra posterior rompe la alianza")
	check(s.alliance(n,1,0) and s.wars.is_empty() and not s.archive[-1].has("winner"),"La Paz cierra la guerra sin conquista")
	verify(sim,1,0,"Nueva alianza")
	var k:=n.realms.pair(0,1)
	for i in 12*n.realms.YEAR: sim.advance()
	check(s.allied(n,0,1) and n.realms.court.standing_alliance(k),"Alianza sin caducidad por falta de camino")

func conflict():
	base=var_to_bytes(State.capture(region()))
	var sim:=fixture()
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	var id:=s.incite(n,0,1)
	var other:=s.incite(n,2,3)
	var combat:=false
	for step in 1200:
		sim.advance()
		if s.fronts.any(func(f):return f.war==id and f.battle_at>=0):
			combat=true
			break
	check(combat,"Firmar la paz a mitad de una batalla")
	check(s.alliance(n,0,1),"Retirar las columnas")
	check(not s.fronts.any(func(f):return f.war==id and f.phase!=s.RETURN),"Cese de ataques y proyectiles")
	check(s.enemies.get(r.pair(2,3))==other and s.wars.has(other),"La otra guerra continúa")
	verify(sim,0,1,"Retirada")
	var coalition:=fixture()
	n=coalition.routes
	s=n.strategy
	r=n.realms
	check(s.alliance(n,1,2),"Alianza defensiva")
	id=s.incite(n,0,1)
	check(s.enemies.get(r.pair(2,0))==id,"Auxilio al aliado")
	check(s.alliance(n,0,2) and s.enemies.get(r.pair(0,1))==id,"Paz bilateral con el aliado defensor")
	verify(coalition,0,2,"Paz con un aliado")
	var split:=fixture()
	n=split.routes
	s=n.strategy
	r=n.realms
	s.alliance(n,1,2)
	id=s.incite(n,0,1)
	var tick:=n.towns[0].tick
	s.counters[0]=[2,tick+45,tick+r.YEAR]
	s.counters[1]=[0,tick+45,tick+r.YEAR]
	check(s.alliance(n,0,1) and s.enemies.get(r.pair(2,0))==id,"Solo se retira la pareja elegida")
	check(s.counters.has(0) and not s.counters.has(1),"Conservar los contraataques del otro frente")
	verify(split,1,0,"Campaña multilateral")

func legacy():
	for label in ["batalla","asedio","guerra","territorios"]:
		var sim:=load_war(label)
		var n:=sim.routes
		if n.mode!=n.WAR or n.leg==n.BACK: continue
		var a:int=n.realms.seats[n.origin].capital
		var b:int=n.realms.seats[n.dest].capital
		check(n.strategy.alliance(n,a,b),"Paz en partida antigua "+label)
		verify(sim,a,b,label)

func _initialize():
	isolated()
	conflict()
	legacy()
	print("PAZ · errores ",errors)
	quit(int(errors>0))
