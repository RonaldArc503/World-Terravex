extends SceneTree
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Sim=State.Sim
const Routes=Sim.Routes
var errors:=0
var seen:={}
var pending:={}

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func compare(sim:Sim,label:String):
	if seen.has(label): return
	seen[label]=true
	var bytes:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and bytes==var_to_bytes(State.capture(copy)),label+" · restauración en "+str(sim.tick))
	if not copy: return
	pending[label]=[sim.tick+640,copy]

func validate(sim:Sim):
	for label in pending.keys():
		var copy:Sim=pending[label][1]
		copy.advance()
		if sim.tick==pending[label][0]:
			check(var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)) and copy.routes.balanced(),label+" · 640 pasos y balance")
			pending.erase(label)

func _initialize():
	var item:=Store._read("res://examples/reinos.sav",true)
	var sim:=State.restore(item.snapshot.world)
	var r:=sim.routes
	var original:=State.capture(sim)
	original.region.erase("campaign")
	original.region.erase("technology")
	original.region.erase("culture")
	original.region.erase("river")
	original.region.erase("districts")
	original.region.erase("milling")
	check(var_to_bytes(original)==var_to_bytes(item.snapshot.world),"Fase 9 · identidades, gobierno y recursos")
	var prev:=0
	while sim.tick<360*205:
		sim.advance()
		validate(sim)
		if r.campaign.revolts!=prev:
			prev=r.campaign.revolts
			print("Independencia ",sim.tick," ",r.realms.history[-1])
			compare(sim,"Ruptura")
		if r.mode!=Routes.WAR: continue
		if r.leg==Routes.GATHER:
			compare(sim,"Movilización")
		if r.leg==Routes.OUT:
			var p:=sim.town.people[r.party[0]]
			if not seen.has("Marcha") and p.waypoint>=p.path.size()/2 and not r.campaign.defenders.is_empty():
				var sample:=State.capture(sim)
				var file:=FileAccess.open("res://build/lab/campana.bin",FileAccess.WRITE)
				file.store_buffer(var_to_bytes(sample))
				file.close()
				print("Campaña ",r.origin," → ",r.dest," tropas ",r.party," defensa ",r.campaign.defenders," habitantes ",r.total())
				compare(sim,"Marcha")
				sample.region.campaign.state[2].append(r.party[0])
				check(State.restore(sample)==null,"Defensor ajeno rechazado")
				sample=State.capture(sim)
				sample.village.people[r.party[0]][21]=2
				check(State.restore(sample)==null,"Ración duplicada rechazada")
			if r.campaign.battle_at>=0:
				compare(sim,"Batalla")
		if r.leg==Routes.BACK:
			compare(sim,"Regreso")
			if prev>0 and seen.has("Marcha") and seen.has("Batalla"): break
	while not pending.is_empty():
		sim.advance()
		validate(sim)
	# A growing defender may repel the first expedition. Replay the archived
	# campaign to exercise a real change of capital without forcing a winner.
	item=Store._read("res://examples/guerra.sav",true)
	sim=State.restore(item.snapshot.world)
	r=sim.routes
	var before:=r.campaign.conquests
	for i in 1800:
		sim.advance()
		if r.campaign.conquests==before: continue
		print("Campaña de fase 10 · ",r.campaign.last_result)
		check(r.realms.seats[r.dest].capital==r.origin,"Capital conquistada")
		compare(sim,"Conquista")
		break
	while not pending.is_empty():
		sim.advance()
		validate(sim)
	for label in ["Ruptura","Movilización","Marcha","Batalla","Regreso","Conquista"]: check(seen.has(label),label)
	print("GUARDADO DE GUERRA | errores ",errors)
	quit(1 if errors else 0)
