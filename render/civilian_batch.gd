extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Art=preload("res://render/people_art.gd")

# Identical full-resolution sprite frames share one draw. The pose, scale,
# position, facing, shadow casting and breathing phase still belong to each ID.
class Group:
	var batch:=MultiMesh.new()
	var node:=MultiMeshInstance3D.new()
	var count:=0
	var slot:=-1
	var shared_key:=0
	var last:=0
	var data:=PackedFloat32Array()
	var ids:=PackedInt32Array()

	func _init(camp,texture:Texture2D):
		var mat:=ShaderMaterial.new()
		mat.shader=camp.CARD
		mat.set_shader_parameter("sway",0.)
		mat.set_shader_parameter("atlas",texture)
		mat.set_shader_parameter("residents",true)
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=camp.card_mesh
		node.multimesh=batch
		node.material_override=mat
		node.extra_cull_margin=2.
		node.name="Vecinos"+str(node.get_instance_id())
		camp.add_child(node)

	func add(id:int,pos:Vector3,height:float,flip:bool,breath:float,motion:Vector3):
		var i:=count*16
		if i==data.size():
			data.resize(maxi(64,i*2))
			ids.resize(data.size()/16)
		ids[count]=id
		data[i]=height
		data[i+3]=pos.x
		data[i+5]=height
		data[i+7]=pos.y
		data[i+10]=height
		data[i+11]=pos.z
		# Pack sign (facing) and breathing phase together. The remaining
		# full precision channels carry the vector between published poses.
		data[i+12]=-(breath+2.) if flip else breath+2.
		data[i+13]=motion.x
		data[i+14]=motion.y
		data[i+15]=motion.z
		count+=1

	func upload():
		if count>0:
			if batch.instance_count<count: batch.instance_count=data.size()/16
			batch.buffer=data
		if batch.visible_instance_count!=count: batch.visible_instance_count=count
		if node.visible!=(count>0): node.visible=count>0
		count=0

	# While paused, surviving sprites keep the same pose and world position.
	# Fill a gap with the last live instance, leaving other batches untouched.
	func remove_dead(people:Array,centers:Dictionary):
		var end:=batch.visible_instance_count
		for i in range(end-1,-1,-1):
			var id:=ids[i]
			if people[id].alive: continue
			centers.erase(id)
			end-=1
			if i==end: continue
			ids[i]=ids[end]
			for k in 16: data[i*16+k]=data[end*16+k]
		if end!=batch.visible_instance_count:
			if end>0: batch.buffer=data
			batch.visible_instance_count=end
			if not end: node.visible=false

var enabled:=false
var centers:Dictionary[int,Vector3]={}
var groups:Dictionary[Texture2D,Group]={}
var poses:Dictionary[int,Group]={}
# Negative keys completely describe one unarmed adult pose, including
# era, activity and animation frame. ID-specific poses expire every tick.
var shared_poses:Dictionary[int,Group]={}
var column_frames:=0
var water_in_use:=false
var tick:=-1
var blend:=0.
var baked_blend:=0.
# Keep projected positions separate from the live world. Input can request
# a join after a frame was submitted but before the next one is drawn.
var endpoints:=PackedVector3Array()
var segments:=PackedVector3Array()
var observed:=PackedInt32Array()
var last_snapshot:=-1

func reflag():
	# The native projection also shares idle, unequipped military poses.
	poses.clear()
	for group in shared_poses.values(): group.shared_key=0
	shared_poses.clear()

func interpolate(value:float):
	blend=value
	RenderingServer.global_shader_parameter_set("resident_blend",value)

func center(p:Town.Person) -> Vector3:
	return centers[p.id]+segments[p.id]*(blend-baked_blend)

func begin(now:int,capacity:int):
	if capacity>endpoints.size():
		endpoints.resize(capacity)
		segments.resize(capacity)
		observed.resize(capacity)
	last_snapshot=tick
	baked_blend=blend
	centers.clear()
	if now!=tick:
		tick=now
		poses.clear()

func draw(camp,p:Town.Person,at:Vector3,flip:bool,era:int,height:float):
	var delta:=p.current-p.previous
	var motion:=delta.x*delta.x+delta.z*delta.z
	# Adult newcomers share the same six tunics, six faces and four walking
	# frames. Reuse those exact poses across IDs within this simulation tick.
	var key:=p.id
	if not p.service.unit and p.age>=18 and p.age<60 and p.trade<0 and p.cargo==Town.EMPTY and (p.task==Town.ROAM or p.task==Town.IDLE):
		var frame:=Art.walk_frame(tick,p.id,motion) if motion>.000025 else 4
		key=-1-frame-5*(p.style+6*(p.id%6+6*era))
	var group:Group=poses.get(key)
	if not group: group=_pose(camp,p,key,era)
	var id:=p.id
	var end:=at+delta*(1.-blend)
	var start:=at-delta*blend
	var resting:=delta.length_squared()<.000025
	# A catch-up batch can complete two or three ticks. Join contiguous
	# walking segments across published frames instead of jumping to the
	# last step. Do not interpolate a teleport, a seat or a long absence.
	if not resting and blend==0. and last_snapshot>0 and tick-last_snapshot>=2 and tick-last_snapshot<=3 and observed[id]==last_snapshot and endpoints[id].distance_squared_to(end)<2.25:
		start=endpoints[id]
		delta=end-start
		at=start
	observed[id]=tick
	endpoints[id]=end
	segments[id]=delta
	group.add(id,start,height,flip,fposmod(id*2.4,TAU) if resting else -1.,delta)
	centers[id]=at+Vector3.UP*height*.52

func remove_dead(people:Array):
	for group:Group in groups.values(): group.remove_dead(people,centers)

func finish():
	for sprite in groups.keys():
		var group:=groups[sprite]
		if tick-group.last>45:
			if group.shared_key<0: shared_poses.erase(group.shared_key)
			group.node.queue_free()
			groups.erase(sprite)
		else: group.upload()

# Gather only plain values on workers. No worker calls a rendering API,
# changes the town, or touches a scene node. Each chunk keeps the incoming
# sector order so seats and equal-depth sprites stay deterministic.
class Capture:
	const BLOCK:=800
	class Part:
		var rows:=PackedVector3Array()
		var individual:Array[Town.Person]=[]
	var residents:Array[Town.Person]
	var figures:Dictionary
	var tick:int
	var chunks:Array[Part]=[]

	func fill(index:int):
		var part:=chunks[index]
		var first:=index*BLOCK
		var stop:=mini(first+BLOCK,residents.size())
		var rows:=PackedVector3Array()
		rows.resize((stop-first)*4)
		var page:=residents[first].state_page
		var positions:=page.current if page else PackedVector3Array()
		var origins:=page.previous if page else PackedVector3Array()
		var j:=0
		for i in range(first,stop):
			var p:=residents[i]
			var task:=p.task
			var service:=p.service
			var uncullable:=service.joined>=0 or task==Town.SAIL or tick-service.hit<6
			var individual:=uncullable or (service.unit!=0 and not p.ordinary_duty()) or service.alert!=0 or (not figures.is_empty() and figures.has(p.id)) or task==Town.MEET or task==Town.MARCH or task==Town.WITHDRAW or task==Town.TRAIN
			if individual: part.individual.append(p)
			if p.sheltered: continue
			var flags:=(p.age<<6)+(p.style<<13)
			if p.waypoint>=p.path.size() and service.joined<0 and task!=Town.SAIL and task!=Town.MARCH and task!=Town.WITHDRAW:
				flags|=1
				if task==Town.BAKE: flags|=8
				elif task==Town.GRIND: flags|=16
			if individual: flags|=2
			if uncullable: flags|=4
			var uniform:=service.army+1 if service.unit else 0
			var share:=not service.unit or (p.gear==0 and uniform>=1 and uniform<=7)
			if share and p.age>=18 and p.age<60 and p.trade<0 and p.cargo==Town.EMPTY:
				if task==Town.ROAM or task==Town.IDLE:
					flags|=32
				elif task==Town.DRINK or task==Town.EAT or task==Town.EAT_GRAIN:
					# A walk to the well uses the same frames as a stroll.
					# At the destination the seated pose has its own key.
					flags|=32
					if flags&1: flags|=task<<16
				if flags&32: flags|=uniform<<21
			if page and p.state_page==page:
				var slot:=p.state_slot
				rows[j]=origins[slot]
				rows[j+1]=positions[slot]
			else:
				rows[j]=p.previous
				rows[j+1]=p.current
			rows[j+2]=Vector3(p.direction.x,p.direction.y,p.id)
			rows[j+3]=Vector3(p.cell.x,p.cell.y,flags)
			j+=4
		rows.resize(j)
		part.rows=rows

	func gather(people:Array[Town.Person],meshes:Dictionary,now:int) -> PackedVector3Array:
		residents=people
		figures=meshes
		tick=now
		for i in range(0,people.size(),BLOCK): chunks.append(Part.new())
		var job:=-1
		if chunks.size()>1 and OS.get_processor_count()>=4:
			job=WorkerThreadPool.add_group_task(fill,chunks.size(),mini(4,chunks.size()),true,"Poses de aldeanos")
		if job>=0: WorkerThreadPool.wait_for_group_task_completion(job)
		else:
			for i in chunks.size(): fill(i)
		var packed:=PackedVector3Array()
		for part in chunks: packed.append_array(part.rows)
		return packed

static var has_columns:=Town.Page.available
static var native_enabled:=ClassDB.class_exists(&"AmberMotion") and ClassDB.class_has_method(&"AmberMotion",&"crowd") and ClassDB.class_has_method(&"AmberMotion",&"scatter")
var native_frames:=0
var native_people:=0
var native_seats:=PackedInt32Array()
var _spread:=PackedVector3Array()

func _pose(camp,p:Town.Person,key:int,era:int) -> Group:
	if key<0:
		var cached:Group=shared_poses.get(key)
		if cached:
			cached.last=tick
			poses[key]=cached
			return cached
	var t:Town=camp.town
	var art:Art=camp.art
	var tool:=t.trades.specialty(t,p.task)
	var tier:=era if tool>=0 and t.trades.knows(p,tool) else 0
	var sprite:=art.sprite(p,tick,false,tier,era)
	var group:Group=groups.get(sprite)
	if not group:
		group=Group.new(camp,sprite)
		groups[sprite]=group
	if key<0 and group.shared_key==0:
		group.shared_key=key
		shared_poses[key]=group
	poses[key]=group
	group.last=tick
	return group

# Publish the same 16 channels as Group.add in two passes. C++ calculates
# the poses, then the owner resolves sprites and C++ fills each MultiMesh.
# Committing arrays only after both calls succeed leaves the scalar path
# available even when the DLL rejects a record.
func project(camp,residents:Array[Town.Person],figures:Dictionary,view:Transform3D,sides:Vector2,right:Vector3,era:int,individual:Array[Town.Person],columns:=false) -> bool:
	var t:Town=camp.town
	var capture:Capture
	var records:=PackedVector3Array()
	var singles:=PackedInt32Array()
	if columns:
		# The renderer is reading the joined world. Fold the water marker
		# into this pass and leave the camera clip to the native projector.
		var page:=t.state
		var water:=t.site.water
		var spec:=PackedFloat64Array([page.count,t.tick,t.people.size(),water.x,water.y])
		records.resize(page.count*4)
		singles.resize(page.count+2)
		var data:=[spec,page.facts,page.current,page.previous,PackedInt32Array(figures.keys()),records,singles]
		var found:int=ClassDB.class_call_static(&"AmberMotion",&"visible_residents",data)
		if found<=0: return false
		records=data[5]
		singles=data[6]
		if found!=page.count: records.resize(found*4)
	else:
		capture=Capture.new()
		records=capture.gather(residents,figures,t.tick)
	var n:=records.size()/4
	if not n: return false
	if _spread.is_empty(): _spread.append(Vector3.ZERO)
	for seat in range(_spread.size(),n+1):
		var angle:=seat*2.39996
		_spread.append(Vector3(cos(angle),0,sin(angle))*minf(1.28,.45+.16*sqrt(seat)))
	var b:=view.basis
	var params:=PackedFloat64Array([tick,last_snapshot,blend,era,b.x.x,b.y.x,b.z.x,b.x.y,b.y.y,b.z.y,view.origin.x,view.origin.y,sides.x,sides.y,right.x,right.z,TAU])
	var locations:=PackedVector3Array()
	var info:=PackedInt32Array()
	var matrices:=PackedFloat32Array()
	var palette:=PackedInt32Array()
	palette.resize(1+n*3)
	locations.resize(n)
	info.resize(2*n)
	matrices.resize(16*n)
	native_seats.resize(endpoints.size())
	var args:=[params,records,endpoints,segments,observed,locations,info,matrices,native_seats,_spread,palette]
	var count:int=ClassDB.class_call_static(&"AmberMotion",&"crowd",args)
	if count<0: return false
	if count>0:
		info=args[6]
		locations=args[5]
		var indices:=PackedInt32Array()
		palette=args[10]
		var unique:=palette[0]
		indices.resize(unique)
		var offsets:=PackedInt32Array()
		var active:Array[Group]=[]
		for i in unique:
			var id:=palette[1+i*3]
			var key:=palette[2+i*3]
			var group:Group=poses.get(key)
			if not group: group=_pose(camp,t.people[id],key,era)
			if group.slot<0:
				group.slot=active.size()
				active.append(group)
				offsets.append(group.count)
			indices[i]=group.slot
			group.count+=palette[3+i*3]
		info.resize(count*2)
		var scatter:=[info,args[7],indices,offsets]
		for group in active:
			group.slot=-1
			if group.ids.size()<group.count:
				var capacity:=maxi(4,nearest_po2(group.count))
				group.ids.resize(capacity)
				group.data.resize(capacity*16)
			scatter.append(group.ids)
			scatter.append(group.data)
		var written:int=ClassDB.class_call_static(&"AmberMotion",&"scatter",scatter)
		if written!=count:
			for i in active.size(): active[i].count=offsets[i]
			return false
		for i in active.size():
			active[i].ids=scatter[4+i*2]
			active[i].data=scatter[5+i*2]
		for i in count: centers[info[i*2]]=locations[i]
		native_people+=count
	endpoints=args[2]
	segments=args[3]
	observed=args[4]
	native_seats=args[8]
	if columns:
		column_frames+=1
		water_in_use=singles[1]!=0
		for i in singles[0]: individual.append(t.living[singles[i+2]])
	else:
		for part in capture.chunks: individual.append_array(part.individual)
	native_frames+=1
	return true
