extends SceneTree
const States=preload("res://persistence/world_state.gd")
const Sim=preload("res://simulation/walkers.gd")
const Basin=preload("res://world/basin.gd")
const Town=preload("res://simulation/settlement.gd")
var errors:=0

func _initialize():
	var cases:=[[31415,120,true,0],[31416,120,true,1],[414,120,false,2],[31415,2000,true,3]]
	for arg in OS.get_cmdline_user_args():
		if arg=="--short": cases.resize(1)
	for entry in cases:
		test_case(entry[0],entry[1],entry[2],entry[3])
	print("CONTINUIDAD | errores ",errors)
	quit(1 if errors else 0)

func compare(a:Sim,b:Sim,at:int) -> bool:
	var x:=States.capture(a)
	var y:=States.capture(b)
	if var_to_bytes(x)==var_to_bytes(y): return true
	errors+=1
	for k in x:
		if var_to_bytes(x[k])!=var_to_bytes(y[k]):
			print("Diferencia en ",k," después de ",at," ticks")
			if x[k] is Array:
				for i in mini(x[k].size(),y[k].size()):
					if var_to_bytes(x[k][i])!=var_to_bytes(y[k][i]):
						print("índice ",i," ",str(x[k][i]).left(300)," / ",str(y[k][i]).left(300))
						break
	return false

func test_case(seed_value:int,count:int,founders:bool,scenario:int):
	var control:=Sim.new(Basin.new(seed_value),count,founders)
	var setup:=0
	for i in 5000:
		control.advance_slice()
		setup+=1
		if scenario==0:
			var hauling:=false
			for p in control.town.people:
				if p.cargo>0 and p.travel>0.: hauling=true
			if hauling and (control.town.huts[0].labor>0 or control.town.huts[1].labor>0) and control.phase==3: break
		elif scenario==1:
			var removed:=false
			for p in control.town.people:
				if p.task==Town.CHOP and p.plant and p.travel>0.:
					removed=control.eco.fell(p.plant)>0
					break
			if removed: break
		elif i==196: break
	if scenario<=1 and setup>=5000:
		push_error("No se alcanzó el caso de continuidad "+str(scenario))
		errors+=1
		return
	if scenario==2:
		var eco:=control.eco
		for t in eco.trees.values():
			if t.kind==2 and t.fruit>t.reserved and eco.trails.costs[eco.trails.index(t.cell)]>0. and eco.trails.costs[eco.trails.index(t.cell)]<2.85 and eco.map.moisture(t.cell.x,t.cell.y)>.075:
				eco.harvest(t)
				eco.fell(t)
				eco.sow(t.cell)
				break
		eco.mine(eco.stones.keys()[0])
		if eco.planted!=1 or eco.picked==0 or eco.wood==0 or eco.stone==0:
			errors+=1
			push_error("Faltan cambios manuales en el ecosistema")
			return
	var stamp:=Time.get_ticks_usec()
	var data:=States.capture(control)
	var capture_ms:=(Time.get_ticks_usec()-stamp)*.001
	var bytes:=var_to_bytes(data)
	var loaded:=States.restore(bytes_to_var(bytes))
	if loaded==null:
		push_error("Rechazado "+str(seed_value))
		errors+=1
		return
	if not compare(control,loaded,0): return
	var n:=1000 if count<2000 else 50
	for tick in n:
		control.advance()
		loaded.advance()
		if tick in [0,9,99,n-1] and not compare(control,loaded,tick+1): return
	if var_to_bytes(data)!=bytes:
		errors+=1
		push_error("La instantánea comparte estado mutable con el mundo en marcha")
	print("Semilla ",seed_value," | fauna ",count," | fundadores ",founders," | grupo ",setup%5," | captura ms ",capture_ms," | bytes ",bytes.size()," | idéntico tras ",n," ticks")
