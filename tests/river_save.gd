extends "res://tests/war_save.gd"

var folder:="res://build/lab/fluvial/"
var found:={}
var prefix:=""

func sample(sim:Sim,label:String,t:Sim.Settlement):
	if found.has(label): return
	found[label]=true
	print(sim.tick," · ",sim.routes.NAMES[t.number]," · ",label," · ",t.port.reach)
	var data:=State.capture(sim)
	var bytes:=var_to_bytes(data)
	var file:=FileAccess.open(folder+prefix+label+".bin",FileAccess.WRITE)
	file.store_buffer(var_to_bytes([t.number,data]))
	file.close()
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and var_to_bytes(State.capture(copy))==bytes,label+" · restauración exacta")
	if not copy: return
	for i in 320: copy.advance()
	pending[label]=[sim.tick+320,var_to_bytes(State.capture(copy))]

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var args:=OS.get_cmdline_user_args()
	var natural:="--natural" in args
	var sim:Sim
	var years:=65
	if natural:
		var seed_id:=31416
		var size:=192
		for a in args:
			if a.begins_with("--size="): size=int(a.get_slice("=",1))
			if a.begins_with("--seed="): seed_id=int(a.get_slice("=",1))
		sim=Sim.new(Sim.Basin.new(seed_id,{"size":size}),60,true)
		prefix="%d_%d_"%[size,seed_id]
		years=155
		if "--short" in args: years=40
		print("Semilla ",seed_id," · lado ",size)
	else:
		var item:=Store._read("res://examples/culturas.sav",true)
		sim=State.restore(item.snapshot.world)
		var base:=State.capture(sim)
		base.region.erase("river")
		base.region.erase("districts")
		base.region.erase("milling")
		check(var_to_bytes(base)==var_to_bytes(item.snapshot.world),"Fase 12 · identidad, gobierno, inventarios y cultura")
	var r:=sim.routes
	var end:=sim.tick+years*360
	while sim.tick<end or not pending.is_empty():
		sim.advance()
		for label in pending.keys():
			if sim.tick!=pending[label][0]: continue
			check(pending[label][1]==var_to_bytes(State.capture(sim)),label+" · 320 pasos idénticos")
			pending.erase(label)
		if sim.tick%25==0:
			if not r.balanced() or not r.fishery.valid(r):
				for t in r.towns: print(t.number," · ",State._row(t.port,t.port.FIELDS))
				check(false,"Balance y navegación en "+str(sim.tick))
				break
		for t in r.towns:
			var h:=t.port
			if h.built>40 and h.built<90: sample(sim,"astillero",t)
			if h.job==h.FISH and h.phase==h.NET: sample(sim,"pesca",t)
			if h.catch_size>0: sample(sim,"captura",t)
			if h.job==h.SURVEY and h.phase==h.OUT and h.fraction()>.44: sample(sim,"exploracion",t)
			if h.job==h.COLONY and h.phase==h.WAIT: sample(sim,"preparativos",t)
			if h.job==h.COLONY and h.phase==h.OUT and h.fraction()>.45: sample(sim,"colonos",t)
			if h.job==h.FERRY: sample(sim,"desembarco",t)
			if h.job==h.BARTER and h.phase==h.OUT and h.fraction()>.48: sample(sim,"comercio",t)
			if h.job==h.BARTER and h.phase==h.BACK: sample(sim,"pago",t)
			if h.sales>0: sample(sim,"mercado",t)
			if t.number==3 and t.founded!=0 and t.completed>=2: sample(sim,"ribera",t)
		if sim.tick%3600==0:
			var info:=[]
			for t in r.towns: info.append([t.living.size(),t.completed,t.port.caught,t.port.sales,t.port.colonies])
			print("Año ",sim.tick/360," · población, edificios, peces, ventas, colonias ",info)
		if found.has("mercado") and found.has("ribera") and pending.is_empty(): break
	for t in r.towns: print(r.NAMES[t.number]," · ",t.site.water," · ",t.port.reach," · capturas ",t.port.caught," consumidas ",t.port.eaten," · intercambios ",t.port.sales," · colonias ",t.port.colonies," · origen ",t.port.parent)
	check(found.has("pesca") and found.has("exploracion") and found.has("captura") and found.has("astillero"),"Construcción, exploración, pesca y regreso")
	check(r.balanced() and r.fishery.valid(r),"Balance final de mercancías y pesca")
	if "--commerce" in args: check(found.has("comercio") and found.has("pago") and found.has("mercado"),"Trueque fluvial completo")
	if "--settle" in args: check(found.has("colonos") and found.has("desembarco"),"Colonia por río")
	print("NAVEGACIÓN | errores ",errors)
	quit(1 if errors else 0)
