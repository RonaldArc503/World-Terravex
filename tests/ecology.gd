extends SceneTree
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const Eco=preload("res://simulation/ecosystem.gd")
var errors:=0

func verify(passed:bool,description:String):
	if passed: return
	if errors<8: push_error(description)
	errors+=1

func _initialize():
	call_deferred("_run")

func _run():
	for value in [31415,31416,414]:
		test_world(value)
	print("ECOLOGÍA | errores ",errors)
	quit(1 if errors else 0)

func test_world(value:int):
	var sim:=Sim.new(Basin.new(value),120)
	var eco:=sim.eco
	var nav:=sim.nav
	var base_food:=eco.food
	var base_stone:=eco.available_stone
	var initial:=eco.trees.size()
	var first:Eco.Plant
	var route_ok:=false
	var banks:=[]
	for a in sim.animals:
		banks.append(nav.bank[nav.index(a.cell)])
	for c in eco.stones:
		if nav.costs[nav.index(c)]==0: continue
		verify(not nav.walkable(c),"Roca permeable")
		var amount:=eco.mine(c)
		verify(amount>0 and eco.mine(c)==0 and nav.walkable(c),"Extracción única y paso libre")
		break
	verify(base_stone==eco.stone+eco.available_stone,"Balance de piedra")
	for c in eco.trees:
		var t:=eco.trees[c]
		if t.kind!=2 or t.fruit<2 or nav.costs[nav.index(c)]==0: continue
		t.reserved+=1
		var yield_before:=t.fruit
		verify(eco.harvest(t)==yield_before-1 and eco.harvest(t)==0 and t.fruit==1,"Reserva y cosecha exclusiva")
		verify(eco.consume(t) and not eco.consume(t),"Consumo único")
		var timber:=t.timber()
		verify(eco.fell(t)==timber and eco.fell(t)==0 and nav.walkable(c),"Tala sin duplicar madera")
		break
	var meals:=eco.eaten
	var rerouted:=false
	var cancelled:=false
	for j in 1150:
		sim.advance()
		if not first:
			for a in sim.animals:
				if a.action!=Sim.EXPLORE or a.waypoint+2>=a.path.size(): continue
				var c:=Vector2i(a.path[a.waypoint+1])
				if not eco.suitable(c): continue
				var before:=eco.seeds
				first=eco.sow(c)
				verify(first!=null and eco.sow(c)==null and eco.seeds==before-1 and not nav.walkable(c),"Siembra sin duplicados")
				var alternate:=nav.path(a.cell,Vector2i(a.path[-1]))
				verify(not alternate.has(Vector2(c)),"Nueva ruta evita el árbol")
				if alternate.size()>1: route_ok=true
				break
		if j<200 and first and sim.replans>0: rerouted=true
		if not cancelled and j>30:
			for a in sim.animals:
				if not a.target or not a.target.alive: continue
				var old:=a.target
				verify(eco.fell(old)>0 and not old.alive,"Desaparición de objetivo reservado")
				cancelled=true
				break
		for i in sim.animals.size():
			var a:=sim.animals[i]
			if a.action==Sim.ABSENT: continue
			var p:=sim.positions[i]
			verify(nav.walkable(a.cell) and nav.bank[nav.index(a.cell)]==banks[i],"Tronco, roca o cambio de ribera")
			verify(nav.occupied[nav.index(a.cell)]>0,"Celda del agente libre para siembra")
			if a.travel>0.:
				var b:=Vector2i(a.path[a.waypoint])
				verify(nav.edge_clear(a.cell,b) and nav.occupied[nav.index(b)]>0,"Tramo bloqueado")
				verify(absf(p.x-a.cell.x)<=1. and absf(p.z-a.cell.y)<=1.,"Salto entre celdas")
			verify(sim.map.distance_to_bank(p.x,p.z)>.84,"Cruce de agua")
	verify(first and first.stage==3 and first.produced>0,"Crecimiento y producción")
	verify(cancelled and rerouted,"Replanificación")
	verify(eco.born>0 and eco.deaths>0 and eco.eaten>meals and sim.rests>0,"Reproducción, mortalidad, comida y descanso")
	verify(initial+eco.born+eco.planted-eco.cut-eco.deaths==eco.trees.size(),"Balance de árboles")
	verify(base_food+eco.produced==eco.food+eco.lost+eco.eaten+eco.picked,"Balance de frutos")
	var actual_wood:=0
	var actual_food:=0
	var reservations:=0
	var stage:=[0,0,0,0]
	for t:Eco.Plant in eco.trees.values():
		actual_wood+=t.timber()
		actual_food+=t.fruit
		stage[t.stage]+=1
		verify(t.alive and t.fruit>=t.reserved and t.reserved>=0 and t.fruit<=5,"Disponibilidad de fruta")
		reservations+=t.reserved
	for a in sim.animals:
		if a.target and a.target.alive: reservations-=1
	verify(reservations==0,"Reservas perdidas")
	verify(eco.stages==stage and actual_wood==eco.available_wood and actual_food==eco.food,"Inventario del valle")
	print("Semilla ",value," | reproducción ",eco.born," | muertes ",eco.deaths," | comidas de fauna ",eco.eaten-meals," | descansos ",sim.rests," | rutas recalculadas ",sim.replans," | desvío inmediato ",route_ok)
