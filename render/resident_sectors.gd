extends RefCounted

# Per-tick spatial index of live residents. One writer owns the model until
# publication. Members remain in town order within each cell so neighbours
# share the same standing offsets as in the unpartitioned walk.
const Town=preload("res://simulation/settlement.gd")

# Below this size a linear pass is cheaper than rebuilding the index.
const MIN_RESIDENTS:=768

class Block:
	var members:Array[Town.Person]=[]
	var bounds:AABB
	var uncullable:=false

class Snapshot:
	var tick:=-1
	var count:=-1
	var blocks:Dictionary[Vector2i,Block]={}
	var candidates:Array[Town.Person]=[]
	var visible_blocks:=0

	func build(t:Town):
		tick=t.tick
		count=t.living.size()
		# Capture both columns for this read-only pass. A transfer can leave
		# the town with mixed slots until the next simulation tick.
		var page:=t.state
		var positions:=page.current if page else PackedVector3Array()
		var origins:=page.previous if page else PackedVector3Array()
		for p:Town.Person in t.living:
			var cell:=p.cell
			var slot:=p.state_slot if page and p.state_page==page else -1
			var position:=positions[slot] if slot>=0 else p.current
			var origin:=origins[slot] if slot>=0 else p.previous
			var key:=Vector2i(cell.x>>4,cell.y>>4)
			var block:Block=blocks.get(key)
			if not block:
				block=Block.new()
				block.bounds=AABB(position,Vector3.ZERO)
				blocks[key]=block
			block.members.append(p)
			# Include both ends of a step, also for jumps, crossings and turns.
			block.bounds=block.bounds.expand(position).expand(origin)
			if p.service.joined>=0 or p.task==Town.SAIL or tick-p.service.hit<6:
				block.uncullable=true

	func select(t:Town,view:Transform3D,sides:Vector2,figures:Dictionary) -> Array[Town.Person]:
		# Individual meshes carry state (impacts, vessels, etc). Keep their
		# usual visibility test even when the rest of a block is outside.
		for id:int in figures:
			var person:=t.people[id]
			if person.village!=t.number: continue
			var cell:=person.cell
			var b:Block=blocks.get(Vector2i(cell.x>>4,cell.y>>4))
			if b: b.uncullable=true
		visible_blocks=0
		candidates.clear()
		for key:Vector2i in blocks:
			var block:=blocks[key]
			if not block.uncullable:
				var box:=view*block.bounds
				if box.position.x>sides.x or box.position.y>sides.y or box.end.x< -sides.x or box.end.y< -sides.y: continue
			visible_blocks+=1
			candidates.append_array(block.members)
		return candidates

# Independent snapshots are the only task outputs. Never resize the shared
# array during a batch. Small villages take the single-threaded path.
class Build:
	var sources:Array
	var result:Array=[]
	func one(i:int):
		var t:Town=sources[i]
		var snap:=Snapshot.new()
		if t.living.size()>=MIN_RESIDENTS: snap.build(t)
		result[i]=snap

static func needs_index(towns:Array) -> bool:
	for t:Town in towns:
		if t.living.size()>=MIN_RESIDENTS and (not t.state or t.state_dirty or t.living.size()!=t.state.count): return true
	return false

static func capture(towns:Array) -> Array:
	var job:=Build.new()
	job.sources=towns
	job.result.resize(towns.size())
	var large:=0
	for t:Town in towns:
		if t.living.size()>=MIN_RESIDENTS: large+=1
	if not large: return []
	if large>=2 and OS.get_processor_count()>=4:
		var group:=WorkerThreadPool.add_group_task(job.one,towns.size(),mini(large,4),true,"Sectores de población")
		WorkerThreadPool.wait_for_group_task_completion(group)
	else:
		for i in towns.size(): job.one(i)
	return job.result
