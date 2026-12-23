extends RefCounted

const States=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Browser=preload("res://render/save_menu.gd")
const PERIOD:=60.
var store:Store
var menu:Browser
var game:Node
var active_id:String
var title:String
var auto_elapsed:=0.
var enabled:=false
var exit_failed:=false
var skip_frame:=false

func start(owner:Node,folder:String,resume:bool) -> bool:
	game=owner
	enabled=true
	store=Store.new(folder if folder else Store.ROOT)
	menu=Browser.new()
	game.add_child(menu)
	menu.command.connect(_command)
	active_id=store.new_id()
	title="Valle %d"%game.world_seed
	if not resume: return false
	var entries:=store.list_worlds()
	if entries.is_empty(): return false
	var world:Dictionary=entries[0]
	if world.latest!="" and _restore(world.id,world.latest): return true
	# Never put a new world into the directory of an unreadable one.
	game.call_deferred("_show_load_error")
	return false

func _notice(msg:String):
	if menu.visible: menu.report(msg)
	else: game.guide.notify(msg)

func _begin(kind:String,id:String,label:String,incremental:=false) -> bool:
	game.finish_world_step()
	var stamp:=Time.get_unix_time_from_system()
	var people:int=game.sim.routes.total()
	var completed:=0
	for t in game.sim.routes.towns: completed+=t.completed
	var meta:={"id":id,"name":label,"kind":kind,"time":int(stamp*1000.),
		"date":Time.get_datetime_string_from_system(false,true).left(16),
		"seed":game.world_seed,"seconds":int(game.sim.tick/10),"count":game.population,
		"people":people,"huts":completed}
	var batch:=States.ForestCapture.new() if incremental else null
	var snapshot:={"world":States.capture(game.sim,batch),"view":States.capture_view(game)}
	if store.begin(meta,snapshot,batch): return true
	if batch: game.sim.eco.freezing=false
	_notice(store.last_error)
	return false

func flush(announce:=false) -> bool:
	if not store.pending: return true
	if not store.finish():
		_notice(store.last_error)
		return false
	exit_failed=false
	if announce:
		_notice(("Guardado manual" if store.job_meta.kind=="manual" else "Autoguardado")+" · "+store.job_meta.name)
	return true

func pump():
	if not store.pump(): _notice(store.last_error)
	elif store.ready(): flush(true)

func update(delta:float):
	pump()
	if menu.visible or game.paused: return
	auto_elapsed+=delta
	if auto_elapsed>=PERIOD and not store.pending and not game.editor.busy() and not game.editor.drawing:
		auto_elapsed=0.
		_begin("auto",active_id,title,true)

func manual():
	if not flush(): return
	if _begin("manual",active_id,title,not menu.visible):
		if menu.visible:
			if flush():
				open_menu()
				menu.report("Guardado manual · "+title)
		else: _notice("Guardando…")

func checkpoint() -> bool:
	if not flush(): return false
	if not _begin("auto",active_id,title) or not flush(): return false
	auto_elapsed=0.
	return true

func close_request():
	if exit_failed or checkpoint():
		game.get_tree().quit()
	else:
		exit_failed=true
		_notice("Error al guardar. Cierra otra vez para salir sin guardar.")

func open_menu():
	if not flush(): return
	var entries:=store.list_worlds()
	if not entries.any(func(row):return row.id==active_id):
		entries.push_front({"id":active_id,"name":title,"manual":{},"auto":{},"latest":"","time":0})
	menu.open(entries,active_id,title,game.world_seed,game.options)

func _command(action:String,a:String,b:String):
	match action:
		"manual": manual()
		"load": load_slot(a,b)
		"new": new_world(a,int(b),menu.generation)
		"copy": fork(a)
		"delete": delete_world(a)

func delete_world(id:String) -> bool:
	if id==active_id:
		_notice("La partida activa está en uso. Abre otra para eliminarla.")
		return false
	if not flush(): return false
	if not store.trash_world(id):
		_notice(store.last_error)
		return false
	var index:=menu.chosen
	open_menu()
	menu._select(index)
	menu.report("Partida enviada a la papelera.")
	return true

func new_world(label:String,seed_value:int,generation:Dictionary={},ocean:=false) -> bool:
	if not checkpoint(): return false
	game.options=generation.duplicate() if not generation.is_empty() else menu.Options.landscape(seed_value)
	game.population=game.options.fauna
	game.founders=false
	game.world_seed=seed_value
	active_id=store.new_id()
	title=label
	game.yaw=.37
	game.zoom=23.
	game.target_zoom=23.
	game.hour=0.
	game.visual_time=0.
	game.paused=false
	game.help=false
	game.stats=false
	game.cycling=false
	game.guide.opened=false
	game.guide.speed=1
	if ocean: game._generate(null,{},true)
	else: game._generate()
	game._sync_visuals(0.)
	menu.hide()
	skip_frame=true
	# Make the new world discoverable before its first minute.
	if checkpoint(): _notice("Nueva partida · "+title)
	return true

const CIVIL:="res://examples/casas.sav"
const STRATEGY:="res://examples/estrategia.sav"
const TERRITORY:="res://examples/territorios.sav"
const SIEGE:="res://examples/asedio.sav"
const BATTLE:="res://examples/batalla.sav"
const MILLS:="res://examples/molinos.sav"
const DISTRICTS:="res://examples/barrios.sav"
const RIVER:="res://examples/navegacion.sav"
const CULTURE:="res://examples/culturas.sav"
const TECH:="res://examples/tecnologia.sav"
const CAMPAIGN:="res://examples/guerra.sav"
const REALMS:="res://examples/reinos.sav"
const DEMO:="res://examples/aldeas.sav"

# Start from a real, unmodified valley. Never reuse the example's slot ID.
func open_example(political:=false,war:=false,tech:=false,culture:=false) -> bool:
	var path:=CULTURE if culture else TECH if tech else CAMPAIGN if war else (REALMS if political else DEMO)
	var label:="Culturas" if culture else "Tecnología" if tech else "Guerra" if war else ("Reinos" if political else "Tres aldeas")
	return _example(path,label+" · Ejemplo")

func open_strategy() -> bool:
	return _example(STRATEGY,"Dos guerras · Ejemplo")

func open_territory() -> bool:
	return _example(TERRITORY,"Territorios · Ejemplo")

func open_siege() -> bool:
	return _example(SIEGE,"Asedio · Ejemplo")

func open_battle() -> bool:
	return _example(BATTLE,"Batalla · Ejemplo")

func open_mills() -> bool:
	return _example(MILLS,"Molino · Ejemplo")

func open_districts() -> bool:
	return _example(DISTRICTS,"Barrios · Ejemplo")

func open_river() -> bool:
	return _example(RIVER,"Navegación · Ejemplo")

func _example(path:String,label:String) -> bool:
	var item:=Store._read(path,true)
	if not item.has("snapshot"):
		_notice("Ejemplo no disponible")
		return false
	game.loading_stage("Abriendo el ejemplo…",.12)
	var candidate:=States.restore(item.snapshot.world,game.map)
	game.loading.finish()
	if not candidate or not States.valid_view(item.snapshot.view,candidate):
		_notice("No se pudo leer el valle de ejemplo")
		return false
	if not checkpoint(): return false
	active_id=store.new_id()
	title=label
	game._generate(candidate,item.snapshot.view)
	game.hint=0.
	game._sync_visuals(0.)
	skip_frame=true
	if not checkpoint(): return false
	_notice("Copia independiente   ·   Espacio para continuar")
	return true

func fork(label:String) -> bool:
	if not checkpoint(): return false
	var id:=store.new_id()
	if not _begin("manual",id,label) or not flush(): return false
	active_id=id
	title=label
	open_menu()
	menu.report("Copia activa · "+title)
	return true

func load_slot(id:String,kind:String) -> bool:
	if not flush(): return false
	if id!=active_id and not checkpoint(): return false
	return _restore(id,kind)

func _restore(id:String,kind:String) -> bool:
	for backup in [false,true]:
		var item:=store.read(id,kind,true,backup)
		if not item.has("snapshot"): break
		game.loading_stage("Recuperando la partida…",.12)
		var candidate:=States.restore(item.snapshot.world,game.map)
		game.loading.finish()
		if candidate and (candidate.map.world_seed!=item.meta.seed or candidate.animals.size()!=item.meta.count): continue
		if candidate and States.valid_view(item.snapshot.view,candidate):
			active_id=id
			title=item.meta.name
			auto_elapsed=0.
			exit_failed=false
			menu.hide()
			game._generate(candidate,item.snapshot.view)
			game._sync_visuals(0.)
			skip_frame=true
			var source:="Respaldo recuperado" if item.meta.recovered else ("Manual" if kind=="manual" else "Automático")
			_notice(source+" · "+title)
			return true
		if item.meta.recovered: break
	_notice("No se pudo cargar esa partida ni su respaldo.")
	return false
