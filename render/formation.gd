extends RefCounted

const Sheet=preload("res://render/formation_sheet.gd")
const Town=preload("res://simulation/settlement.gd")
const DATA:Sheet=preload("res://render/formation.res")
const SHADER=preload("res://render/formation.gdshader")
const MIN_SIZE:=48
var positions:Dictionary[int,Vector3]={}
var batch:MultiMesh
var count:=0
var grouped:=PackedByteArray()
var buffer:=PackedFloat32Array()
var flags:=PackedColorArray()
var active:=false
var tiles:=DATA.tiles
var kits:=PackedInt32Array()

func _init():
	kits.resize(32)
	kits.fill(-1)
	for i in Sheet.KITS.size(): kits[Sheet.KITS[i]]=i

func begin(camp,net):
	positions.clear()
	count=0
	active=false
	if camp.far: return
	var troops:int=net.party.size()+net.campaign.defenders.size() if net.campaign.battle_at>=0 else 0
	for f in net.strategy.fronts:
		if f.battle_at>=0: troops+=f.party.size()+f.defenders.size()
	if troops<MIN_SIZE: return
	active=true
	if not batch:
		var mat:=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("sheet",ImageTexture.create_from_image(DATA.pixels))
		mat.set_shader_parameter("dyes",ImageTexture.create_from_image(DATA.dyes))
		batch=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.use_custom_data=true
		batch.mesh=QuadMesh.new()
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.material_override=mat
		node.extra_cull_margin=4.
		camp.add_child(node)
	if batch.instance_count<troops:
		batch.instance_count=nearest_po2(troops)
		buffer.resize(batch.instance_count*20)
	grouped.resize(camp.town.people.size())
	grouped.fill(0)
	batch.visible_instance_count=0
	flags.clear()
	for color in camp.art.colors: flags.append(color.srgb_to_linear())

func supports(p:Town.Person) -> bool:
	var s:=p.service
	if s.joined<0 or not s.unit or p.gear>=kits.size() or kits[p.gear]<0 or s.army<0 or s.army>=flags.size(): return false
	grouped[p.id]=1
	return true

func draw(p:Town.Person,pos:Vector3,flip:bool,front:float,action:int,frame:int,lean:float,fall:float,impact:float):
	var variant:=p.style+(0 if p.age<60 else (6 if p.female else 12))
	var tile:=tiles[(variant*8+kits[p.gear])*Sheet.POSES+action*10+frame]
	var height:=1.55+.05*(p.id%3)-(.11 if p.age>=60 else 0.)
	var dye:=flags[p.service.army]
	positions[p.id]=pos
	# MultiMesh 3D uses three transform rows, colour and custom data.
	# Upload the complete frame once, leaving off-diagonal zeros in place.
	var i:=count*20
	buffer[i]=height
	buffer[i+3]=pos.x
	buffer[i+5]=height
	buffer[i+7]=pos.y
	buffer[i+10]=height
	buffer[i+11]=pos.z
	buffer[i+12]=dye.r
	buffer[i+13]=dye.g
	buffer[i+14]=dye.b
	buffer[i+15]=front
	buffer[i+16]=tile*12+(p.id%6)*2+int(flip)
	buffer[i+17]=lean
	buffer[i+18]=fall
	buffer[i+19]=impact
	count+=1

func finish():
	if not batch: return
	if count>0: batch.buffer=buffer
	batch.visible_instance_count=count
