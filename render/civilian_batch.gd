extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Art=preload("res://render/people_art.gd")

# Identical full-resolution sprite frames share one draw. The pose, scale,
# position, facing, shadow casting and breathing phase still belong to each ID.
class Group:
	var batch:=MultiMesh.new()
	var node:=MultiMeshInstance3D.new()
	var count:=0
	var last:=0
	var data:=PackedFloat32Array()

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

	func add(pos:Vector3,height:float,flip:bool,breath:float):
		var i:=count*16
		if i==data.size(): data.resize(maxi(64,i*2))
		data[i]=height
		data[i+3]=pos.x
		data[i+5]=height
		data[i+7]=pos.y
		data[i+10]=height
		data[i+11]=pos.z
		data[i+12]=float(flip)
		data[i+13]=breath
		count+=1

	func upload():
		if count>0:
			if batch.instance_count<count: batch.instance_count=data.size()/16
			batch.buffer=data
		batch.visible_instance_count=count
		count=0

var enabled:=false
var centers:Dictionary[int,Vector3]={}
var groups:Dictionary[Texture2D,Group]={}
var poses:Dictionary[int,Group]={}
var tick:=-1

func begin(now:int):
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
	if p.age>=18 and p.age<60 and p.trade<0 and p.cargo==Town.EMPTY and p.task in [Town.ROAM,Town.IDLE]:
		var frame:=Art.walk_frame(tick,p.id,motion) if motion>.000025 else 4
		key=-1-frame-5*(p.style+6*(p.id%6+6*era))
	var group:Group=poses.get(key)
	if not group:
		var t:Town=camp.town
		var art:Art=camp.art
		var tool:=t.trades.specialty(t,p.task)
		var tier:=era if tool>=0 and t.trades.knows(p,tool) else 0
		var sprite:=art.sprite(p,tick,false,tier,era)
		group=groups.get(sprite)
		if not group:
			group=Group.new(camp,sprite)
			groups[sprite]=group
		poses[key]=group
		group.last=tick
	group.add(at,height,flip,fposmod(p.id*2.4,TAU) if delta.length_squared()<.000025 else -1.)
	centers[p.id]=at+Vector3.UP*height*.52

func finish():
	for sprite in groups.keys():
		var group:=groups[sprite]
		if tick-group.last>45:
			group.node.queue_free()
			groups.erase(sprite)
		else: group.upload()
