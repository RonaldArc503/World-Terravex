extends RefCounted

# One directory per world. Manual and automatic checkpoints rotate independently.
# Format: magic, version, header length, expanded length, digest, header, zstd body.
const ROOT:="user://partidas"
const MAGIC:=0x41424D43
const VERSION:=1
const LIMIT:=64*1024*1024
const FIXED:=48
const KINDS:=["manual","auto"]
var root:String
var writer:Thread
var last_error:=""
var pending:=false
const States=preload("res://persistence/world_state.gd")
var prepare:States.ForestCapture
var staged:Dictionary
var job_meta:Dictionary={}

func _init(folder:=ROOT):
	root=folder

func new_id() -> String:
	var id:=str(int(Time.get_unix_time_from_system()*1000000.))
	while DirAccess.dir_exists_absolute(root.path_join(id)): id=str(int(id)+1)
	return id

func _base(id:String,kind:String) -> String:
	if id.is_empty() or not id.is_valid_int() or kind not in KINDS: return ""
	return root.path_join(id).path_join(kind)

static func _digest(header:PackedByteArray,body:PackedByteArray) -> PackedByteArray:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(header)
	ctx.update(body)
	return ctx.finish()

static func _read(path:String,full:bool,expected:=PackedByteArray()) -> Dictionary:
	var file:=FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var total:=file.get_length()
	if total<=FIXED or total>LIMIT or file.get_32()!=MAGIC: return {}
	if file.get_32()!=VERSION: return {"incompatible":true}
	var n:=file.get_32()
	var expanded:=file.get_32()
	if n<=0 or n>4096 or total<=FIXED+n or expanded<=0 or expanded>LIMIT: return {}
	var digest:=file.get_buffer(32)
	var header:=file.get_buffer(n)
	var body:=file.get_buffer(total-FIXED-n)
	if digest!=_digest(header,body): return {}
	var meta=bytes_to_var(header)
	if not meta is Dictionary or not meta.has_all(["id","name","kind","time","date","seed","seconds","count","people","huts"]): return {}
	if not meta.name is String or not meta.id is String or not meta.time is int or not meta.date is String: return {}
	if not meta.kind is String or meta.kind not in KINDS or meta.name.length()>64 or meta.date.length()>32: return {}
	for key in ["seed","seconds","count","people","huts"]:
		if not meta[key] is int: return {}
	if not full: return {"meta":meta}
	var raw:=body.decompress(expanded,FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=expanded: return {}
	# The writer still owns the exact serialized snapshot. Verify all bytes
	# after rereading and inflating the temporary file, without allocating
	# a second object graph for thousands of people on the writer thread.
	if not expected.is_empty():
		return {"verified":true} if raw==expected else {}
	var snapshot=bytes_to_var(raw)
	if not snapshot is Dictionary or not snapshot.has_all(["world","view"]): return {}
	if not snapshot.world is Dictionary or not snapshot.view is Dictionary: return {}
	return {"meta":meta,"snapshot":snapshot}

# The worker only receives value types detached at a simulation boundary.
static func _write(base:String,metadata:Dictionary,snapshot:Dictionary) -> String:
	if not snapshot.get("world") is Dictionary or not snapshot.get("view") is Dictionary:
		return "No se pudo preparar la partida."
	if DirAccess.make_dir_recursive_absolute(base.get_base_dir())!=OK: return "No se pudo crear la carpeta de partidas."
	var current:=base+".sav"
	var previous:=base+".bak"
	var temp:=base+".tmp"
	var existing:=_read(current,false)
	if existing.has("incompatible"): return "Esa partida pertenece a otra versión."
	var header:=var_to_bytes(metadata)
	var raw:=var_to_bytes(snapshot)
	if raw.is_empty() or raw.size()>LIMIT: return "No se pudo preparar la partida."
	var body:=raw.compress(FileAccess.COMPRESSION_ZSTD)
	if body.is_empty(): return "No se pudo comprimir la partida."
	var file:=FileAccess.open(temp,FileAccess.WRITE)
	if not file: return "No se pudo abrir el archivo temporal."
	file.store_32(MAGIC)
	file.store_32(VERSION)
	file.store_32(header.size())
	file.store_32(raw.size())
	file.store_buffer(_digest(header,body))
	file.store_buffer(header)
	file.store_buffer(body)
	file.flush()
	var err:=file.get_error()
	file.close()
	if err!=OK or not _read(temp,true,raw).has("verified"):
		return "No se verificó la escritura. Revisa el espacio disponible."
	if existing.has("meta"):
		if DirAccess.rename_absolute(current,previous)!=OK:
			return "No se pudo actualizar el respaldo."
	if DirAccess.rename_absolute(temp,current)!=OK:
		if not FileAccess.file_exists(current) and FileAccess.file_exists(previous):
			DirAccess.copy_absolute(previous,current)
		return "No se pudo confirmar la partida."
	return ""

func begin(meta:Dictionary,snapshot:Dictionary,batch:States.ForestCapture=null) -> bool:
	if pending: return false
	var base:=_base(meta.id,meta.kind)
	if FileAccess.file_exists(root):
		last_error="Un archivo ocupa el lugar de la carpeta de partidas."
		return false
	if base.is_empty():
		last_error="Identificador de partida incorrecto."
		return false
	job_meta=meta
	last_error=""
	pending=true
	staged=snapshot
	prepare=batch
	return prepare!=null or _launch()

func _launch() -> bool:
	# Never hand live simulation objects to the writer.
	prepare=null
	writer=Thread.new()
	var err:=writer.start(_write.bind(_base(job_meta.id,job_meta.kind),job_meta,staged))
	staged={}
	if err!=OK:
		writer=null
		pending=false
		last_error="No se pudo iniciar el guardado."
		return false
	return true

func pump() -> bool:
	if prepare!=null and prepare.step(Time.get_ticks_usec()+1800): return _launch()
	return true

func finish() -> bool:
	if not pending: return last_error.is_empty()
	if prepare!=null:
		prepare.step(0x7fffffffffffffff)
		if not _launch(): return false
	var status=writer.wait_to_finish()
	writer=null
	pending=false
	last_error=status if status is String else "Se interrumpió el guardado."
	return last_error.is_empty()

func ready() -> bool:
	return pending and writer!=null and not writer.is_alive()

func read(id:String,kind:String,full:=true,backup_only:=false) -> Dictionary:
	var base:=_base(id,kind)
	if base.is_empty(): return {}
	var found:=false
	for suffix in [".sav",".bak"]:
		if backup_only and suffix==".sav": continue
		if not FileAccess.file_exists(base+suffix): continue
		found=true
		var item:=_read(base+suffix,full)
		if item.has("incompatible"): return {"error":"Versión incompatible"}
		if item.has("meta") and item.meta.id==id and item.meta.kind==kind:
			item.meta.recovered=suffix==".bak"
			return item
	return {"error":"Archivo dañado"} if found else {}

func list_worlds() -> Array:
	var worlds:=[]
	if not DirAccess.dir_exists_absolute(root): return worlds
	for id in DirAccess.get_directories_at(root):
		if not id.is_valid_int(): continue
		var world:={"id":id,"name":"Partida sin datos","time":0,"latest":""}
		for kind in KINDS:
			var item:=read(id,kind,false)
			world[kind]=item.get("meta",item)
			if item.has("meta") and item.meta.time>world.time:
				world.time=item.meta.time
				world.latest=kind
				world.name=item.meta.name
		if not world.manual.is_empty() or not world.auto.is_empty(): worlds.append(world)
	worlds.sort_custom(func(a,b):return a.time>b.time)
	return worlds

# A single move keeps both slots and their rotated backups together.
# Never remove an arbitrary directory or fall back to permanent deletion.
func trash_world(id:String) -> bool:
	last_error="No se pudo identificar la partida."
	if pending or not id.is_valid_int() or str(int(id))!=id or int(id)<=0: return false
	var parent:=DirAccess.open(root)
	if not parent or parent.is_link(id) or not parent.dir_exists(id): return false
	var path:=root.path_join(id)
	var dir:=DirAccess.open(path)
	if not dir: return false
	dir.include_hidden=true
	last_error="La carpeta contiene otros archivos. Se ha conservado intacta."
	if not dir.get_directories().is_empty(): return false
	var found:=false
	for file in dir.get_files():
		if dir.is_link(file) or file.get_basename() not in KINDS or file.get_extension() not in ["sav","bak","tmp"]: return false
		if file.get_extension()!="tmp": found=true
	if not found: return false
	dir=null
	last_error="No se pudo enviar la partida a la papelera."
	if OS.move_to_trash(ProjectSettings.globalize_path(path))!=OK: return false
	last_error=""
	return true
