extends SceneTree
const Sim=preload("res://simulation/walkers.gd")
const Basin=preload("res://world/basin.gd")
const Town=preload("res://simulation/settlement.gd")
const State=preload("res://persistence/world_state.gd")
var errors:=0
var tested:={}
var pending:={}
var notes:=[]

func _initialize():
	var sim:=Sim.new(Basin.new(31415,{"size":192}),60,true)
	var town:=sim.town
	var stages:=["regional","estudio","semilla","riego","cultivo","siega","transporte","granero","almacén","obra","aldea"]
	for i in 6080:
		sim.advance()
		if town.completed==2 and town.plan.project<0 and town.fields.is_empty() and not tested.has("regional"):
			# Older regional snapshots ended after the shelters and have no farming section.
			var previous:=State.capture(sim)
			previous.village.erase("farming")
			previous.village.erase("family")
			previous.village.erase("trades")
			previous.erase("region") # No inter-village records in the pre-farming format.
			var migrated:=State.restore(previous)
			if not migrated or migrated.town.completed!=2 or migrated.tick!=sim.tick or migrated.town.family.clock!=0:
				push_error("Migración del valle regional")
				errors+=1
			else:
				var resumed:=State.restore(State.capture(migrated))
				for step in 160:
					migrated.advance()
					resumed.advance()
				if var_to_bytes(State.capture(migrated))==var_to_bytes(State.capture(resumed)):
					print("OK regional · migración y 160 ticks posteriores idénticos")
					notes.append("regional")
				tested["regional"]=true
		if town.plan.project>=0 and town.plan.cursor>0: sample(sim,"estudio")
		for p in town.people:
			if p.cargo==Town.SEED: sample(sim,"semilla")
			if p.cargo==Town.PAIL: sample(sim,"riego")
			if p.task==Town.REAP and p.remaining<30: sample(sim,"siega")
			if p.cargo==Town.GRAIN and p.travel>0.: sample(sim,"transporte")
			if p.task in [Town.TAKE_STONE,Town.TAKE_WOOD]: sample(sim,"almacén")
		if town.fields.size()>0 and town.fields[0].stage==Town.Field.GROWING: sample(sim,"cultivo")
		if town.granary>=0 and town.grain>0: sample(sim,"granero")
		if town.huts.size()>=5 and town.huts[4].labor>0: sample(sim,"obra")
		if town.lodge>=0 and town.fields.size()==3: sample(sim,"aldea")
		if pending.has(i+1):
			var reference:=var_to_bytes(State.capture(sim))
			for key in pending[i+1]:
				var restored:=State.restore(bytes_to_var(tested[key]))
				if not restored or var_to_bytes(State.capture(restored))!=tested[key]:
					push_error("Estado inicial "+key)
					errors+=1
					continue
				for step in 160: restored.advance()
				if reference!=var_to_bytes(State.capture(restored)):
					push_error("Divergencia "+key)
					errors+=1
					continue
				notes.append(key)
				print("OK ",key," · tick ",i+1-160," y 160 ticks posteriores idénticos")
	for key in stages:
		if key not in notes:
			push_error("Sin verificar "+key)
			errors+=1
	print("REANUDACIÓN AGRÍCOLA | errores ",errors)
	quit(1 if errors else 0)

func sample(sim:Sim,key:String):
	if tested.has(key): return
	tested[key]=var_to_bytes(State.capture(sim))
	var future:=sim.tick+160
	if not pending.has(future): pending[future]=[]
	pending[future].append(key)
