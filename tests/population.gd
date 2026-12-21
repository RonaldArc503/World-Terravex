extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Sim=State.Sim
const Town=Sim.Settlement
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func waiting(t:Town) -> int:
	var total:=0
	for p in t.living:
		if p.home==-1: total+=1
	return total

func resume(sim:Sim,label:String,steps:=0):
	var snapshot:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(snapshot))
	check(copy!=null and snapshot==var_to_bytes(State.capture(copy)),label+" · restauración")
	if not copy or steps==0: return
	for i in steps:
		sim.advance()
		copy.advance()
	check(var_to_bytes(State.capture(copy))==var_to_bytes(State.capture(sim)),label+" · %d pasos idénticos"%steps)

func arrivals(sim:Sim,amount:int):
	var t:=sim.town
	var before:=t.living.size()
	var cell:=t.site.store
	var ok:=true
	for i in amount:
		if not sim.place(Sim.HUMAN,cell) or t.people[-1].cell!=cell: ok=false
	check(ok and t.living.size()==before+amount and sim.routes.balanced(),"%d clics · %d llegadas, %d habitantes"%[amount,t.living.size()-before,t.living.size()])
	check(waiting(t)>0,"Adultos sin cama en espera")

func grow(sim:Sim,until:int):
	var t:=sim.town
	var before:=t.completed
	var good:=true
	while sim.tick<until:
		sim.advance()
		if sim.tick%60==0:
			if not sim.routes.balanced(): good=false
			if t.completed>=2 and waiting(t)!=maxi(0,t.family.expected(t)-t.family.beds(t)): good=false
		if t.completed!=before or sim.tick%1800==0:
			before=t.completed
			print("Paso ",sim.tick," · habitantes ",t.living.size()," · en espera ",waiting(t)," · plazas ",t.family.beds(t)," · edificios ",t.completed," · parcelas ",t.fields.size()," · stock ",t.stock)
		if t.completed>8 and t.fields.size()>9 and waiting(t)==0: break
	check(good and sim.routes.balanced(),"Reservas de camas y materiales")
	check(t.living.size()>24 and t.completed>8 and waiting(t)==0 and t.fields.size()>9,"Más de 24 residentes, 3 casas y 9 parcelas")
	if errors==0 and "--snapshot" in OS.get_cmdline_user_args():
		var dir:=ProjectSettings.globalize_path("res://build/lab/poblacion/")
		DirAccess.make_dir_recursive_absolute(dir)
		var file:=FileAccess.open(dir+"urbana.bin",FileAccess.WRITE)
		file.store_buffer(var_to_bytes(State.capture(sim)))
		file.close()
	resume(sim,"Barrio ampliado",120)

func _initialize():
	var args:=OS.get_cmdline_user_args()
	var crowd:="--crowd" in args
	if "--previous" in args:
		var item:=Store._read("res://examples/reinos.sav",true)
		var old:=State.restore(item.snapshot.world)
		arrivals(old,26 if crowd else 15)
		resume(old,"Población sobrevenida",120)
		grow(old,old.tick+12000)
	else:
		var wide:="--wide" in args
		var sim:=Sim.new(Sim.Basin.new(31415,{"size":384 if wide else 192}),60,true)
		print("Lado del valle · ",sim.map.settings.size)
		arrivals(sim,50 if crowd else 26)
		resume(sim,"Llegadas antes de los refugios",120)
		grow(sim,24000 if crowd else (20000 if wide else 15000))
		var cell:=sim.town.site.store
		while sim.animals.size()<10010:
			if not sim.place(Sim.RABBIT,cell): break
		check(sim.animals.size()==10010,"10.010 animales sin bloqueo por especie ni celda")
		resume(sim,"Fauna ampliada")
	print("POBLACIÓN | errores ",errors)
	quit(1 if errors else 0)
