extends SceneTree
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Sim=State.Sim
const Territory=preload("res://world/territory.gd")
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func _initialize():
	var previous:=Store._read("res://examples/aldeas.sav",true)
	var old:=State.restore(previous.snapshot.world)
	check(old!=null and old.routes.realms.seats.size()==3 and old.routes.realms.ties[Vector2i(0,1)].score==0,"Fase 8 · tres concejos sin pactos inventados")
	var original:=State.capture(old)
	original.region.erase("realms")
	original.region.erase("campaign")
	original.region.erase("technology")
	original.region.erase("culture")
	original.region.erase("river")
	original.region.erase("districts")
	original.region.erase("milling")
	check(var_to_bytes(original)==var_to_bytes(previous.snapshot.world),"Identidades, reservas, viajes y recursos originales")
	var sim:=Sim.new(Sim.Basin.new(31415,{"size":192}),60,true)
	var r:=sim.routes
	var early:=Territory.survey(r)
	if "--fixture" in OS.get_cmdline_user_args():
		sim=State.restore(bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/reinos.bin")))
		r=sim.routes
	else:
		# Use the archived phase 9 state. Secession can now change the year 116 map.
		sim=State.restore(Store._read("res://examples/reinos.sav",true).snapshot.world)
		r=sim.routes
	var politics:=r.realms
	print("Año ",1+sim.town.family.clock/360," · ",r.total()," habitantes · ",r.swaps," trueques · ",politics.seats," · ",politics.ties)
	check(politics.seats.size()==3 and politics.joined(0) and r.balanced(),"Reino autónomo, tres aldeas y balance")
	var owners:=Territory.survey(r)
	var valid:=true
	for i in owners.size():
		if owners[i]>=0 and (sim.nav.costs[i]<=0 or sim.nav.bank[i]!=sim.nav.bank[sim.nav.index(r.towns[owners[i]].site.store)]): valid=false
	for t in r.towns:
		if owners[sim.nav.index(t.site.store)]!=t.number: valid=false
	check(valid and owners!=early,"Fronteras dinámicas, plazas y orillas")
	var snapshot:=State.capture(sim)
	var bytes:=var_to_bytes(snapshot)
	var file:=FileAccess.open("res://build/lab/reinos.bin",FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	var resumed:=State.restore(bytes_to_var(bytes))
	check(resumed!=null and bytes==var_to_bytes(State.capture(resumed)) and owners==Territory.survey(resumed.routes),"Restauración exacta y fronteras reconstruidas")
	if resumed:
		for k in 1200:
			sim.advance()
			resumed.advance()
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(resumed)) and var_to_bytes(snapshot)==bytes,"1200 pasos idénticos y captura inmutable")
	for mode in ["gobernante","capital","reputación","formato","pacto"]:
		var data:Dictionary=bytes_to_var(bytes)
		var block:Dictionary=data.region.realms
		match mode:
			"gobernante": block.seats[0].leader=block.seats[1].leader
			"capital": block.seats[0].capital=1; block.seats[1].capital=0
			"reputación": block.ties[Vector2i(0,1)].score=101
			"formato": block.version=10
			"pacto": block.ties[Vector2i(0,1)].allied=-1
		check(State.restore(data)==null,"Rechazo · "+mode)
	print("REINOS | errores ",errors)
	quit(1 if errors else 0)
