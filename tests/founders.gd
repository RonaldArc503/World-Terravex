extends SceneTree
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
var errors:=0

func verify(ok:bool,label:String):
	if ok: return
	if errors<5: push_error(label)
	errors+=1

func _initialize():
	var cases:=[31415,31416,414]
	for arg in OS.get_cmdline_user_args(): cases.append(int(arg))
	for value in cases: run_case(value)
	test_shortage()
	print("FUNDADORES | errores ",errors)
	quit(1 if errors else 0)

func run_case(value:int):
	var sim:=Sim.new(Basin.new(value),120,true)
	var town:=sim.town
	var eco:=sim.eco
	verify(town.people.size()==6 and town.huts.size()==2,"Inicio")
	if town.people.is_empty(): return
	var last:=[0,0]
	var stolen:=false
	var trips:=0
	var rests:=0
	var drinks:=0
	var sleeping:=0
	var labor:=0
	for t in 2400:
		sim.advance()
		if value==31416 and not stolen:
			for p in town.people:
				if p.task==Town.CHOP and p.plant:
					stolen=eco.fell(p.plant)>0
					break
		var total:=town.stock+Town.Trades.TOOL_COST*town.trades.tools.size()+town.tech.materials()+town.culture.materials()+town.crossing.materials()+town.port.materials()+town.wards.materials()+town.mill.materials()
		var wood:=total.x
		var rock:=total.y
		var food:=town.pantry+town.meals-town.grain_meals-town.port.eaten
		for p in town.people:
			verify(sim.nav.walkable(p.cell),"Pasó por obstáculo")
			verify(p.previous.distance_to(p.current)<.6,"Salto")
			if p.cargo==Town.WOOD: wood+=p.load_count
			if p.cargo==Town.STONE: rock+=p.load_count
			if p.cargo==Town.FRUIT: food+=p.load_count
			if p.sheltered: sleeping+=1
		for i in town.huts.size():
			var h:=town.huts[i]
			if i>=last.size(): last.append(0)
			if h.stage!=last[i]:
				verify(h.stage==last[i]+1 and h.labor==0 and h.deliveries>0,"Cambio de etapa")
				last[i]=h.stage
				verify(h.used!=Vector2i.ZERO,"Construcción sin consumo")
			verify(h.delivered.x>=h.used.x and h.delivered.y>=h.used.y,"Gasto prematuro")
			wood+=h.delivered.x
			rock+=h.delivered.y
		verify(eco.logged==wood and eco.quarried==rock and eco.foraged==food,"Balance de transporte")
		verify(town.pantry>=town.held_meals and town.held_meals>=0,"Reserva inválida")
	for p in town.people:
		labor+=p.work
		trips+=p.trips
		rests+=p.rests
		drinks+=p.drinks
		verify(p.meals>0 and p.drinks>0 and p.rests>0,"Necesidades de "+p.first_name)
	for h in town.huts.slice(0,2):
		verify(h.stage==4 and h.used==Town.TOTAL,"Construcción incompleta en "+str(value))
	verify(labor>=340,"Trabajo sin realizar")
	verify(sleeping>0,"Uso del refugio")
	verify(eco.picked==0 and eco.stone==0 and (eco.wood==0 or stolen),"Contaminación de bolsa")
	if value==31416: verify(stolen and town.cancellations>0,"Objetivo retirado")
	print("Semilla ",value," | fin (s) ",town.huts[0].finished_at*.1,", ",town.huts[1].finished_at*.1," | cargas ",trips," | extraído ",[eco.logged,eco.quarried,eco.foraged]," | comidas ",town.meals," | bebidas ",drinks," | descansos ",rests," | cancelaciones ",town.cancellations)
	if town.completed<2:
		for h in town.huts: print("  ",h.stage," ",h.delivered," ",h.used)
		for p in town.people: print("  ",p.first_name," ",p.cell," ",p.activity()," ",p.cargo," ",p.load_count)

func test_shortage():
	var sim:=Sim.new(Basin.new(31415),10,true)
	var eco:=sim.eco
	for c in eco.stones.keys(): eco.mine(c)
	for t in 700: sim.advance()
	verify(eco.stone>0 and eco.quarried==0,"Piedra del jugador")
	for h in sim.town.huts:
		verify(h.stage==0 and h.labor==0 and h.used==Vector2i.ZERO,"Construcción sin piedra")
	print("Sin depósitos | refugios ",sim.town.completed," | piedra del observador ",eco.stone)
