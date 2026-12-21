extends SceneTree
const Sim=preload("res://simulation/walkers.gd")
const Basin=preload("res://world/basin.gd")
const States=preload("res://persistence/world_state.gd")
var errors:=0

func check(ok:bool,label:String):
	if ok: return
	if errors<4: push_error(label)
	errors+=1

func _initialize():
	for seed_value in [31415,31416,414]:
		var sim:=Sim.new(Basin.new(seed_value),60)
		var nav:=sim.nav
		var population:=[0,0,0,0,0,0]
		var hunting:=0
		var escapes:=0
		var captures:=[0,0]
		var snap:={}
		var reference:=PackedByteArray()
		var saved:=-1
		for a in sim.animals:
			population[a.kind]+=1
			var j:=sim.map.index(a.cell.x,a.cell.y)
			check(sim.map.habitat[j] in Sim.HABITATS[a.kind],"Hábitat incorrecto")
		for t in 1550:
			sim.advance()
			var pursuit:=false
			for a in sim.animals:
				if a.action==Sim.HUNT:
					check(a.prey>=0 and a.kind in [Sim.FOX,Sim.WOLF],"Depredador sin objetivo")
					hunting+=1
					pursuit=true
				if a.action==Sim.FLEE: escapes+=1
				if a.action==Sim.FEED and a.until==sim.tick+32:
					captures[0 if a.kind==Sim.FOX else 1]+=1
				if a.kind in [Sim.FOX,Sim.WOLF]:
					check(a.target==null,"Depredador con fruta")
				if a.action==Sim.ABSENT:
					check(a.target==null and a.travel==0. and a.path.is_empty(),"Tramo o reserva tras captura")
			if t%50==0: _check_occupancy(sim)
			if saved==-1 and pursuit and sim.kills>0:
				snap=States.capture(sim)
				saved=t
			if saved>=0 and t==saved+200: reference=var_to_bytes(States.capture(sim))
		check(hunting>0 and escapes>0 and sim.kills==captures[0]+captures[1] and sim.arrivals>0,"Caza, huida o retorno")
		if not reference.is_empty():
			var restored:=States.restore(bytes_to_var(var_to_bytes(snap)))
			check(restored!=null,"Cargar cacería")
			if restored:
				for i in 200: restored.advance()
				check(reference==var_to_bytes(States.capture(restored)),"Continuidad de la cacería")
		else: check(false,"Falta guardado durante cacería")
		print(seed_value," | especies ",population," | capturas zorro/lobo ",captures," | regresos ",sim.arrivals," | vivos ",sim.living()," | ticks en persecución/huida ",hunting,"/",escapes)
	print("FAUNA | errores ",errors)
	quit(1 if errors else 0)

func _check_occupancy(sim:Sim):
	var nav:=sim.nav
	var cells:=PackedInt32Array()
	cells.resize(nav.occupied.size())
	for a in sim.animals:
		if a.action==Sim.ABSENT: continue
		cells[nav.index(a.cell)]+=1
		if a.travel>0.:
			var b:=Vector2i(a.path[a.waypoint])
			cells[nav.index(b)]+=1
			if a.cell.x!=b.x and a.cell.y!=b.y:
				cells[nav.index(Vector2i(a.cell.x,b.y))]+=1
				cells[nav.index(Vector2i(b.x,a.cell.y))]+=1
	check(nav.occupied==cells,"Ocupación del terreno inconsistente")
