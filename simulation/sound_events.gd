extends RefCounted

# Transient, not part of the snapshot. Only the simulation writes during a
# step. The listener drains the queue after the worker has joined.
enum {AXE, PICK, WOOD, SAW, METAL, FINISH, FALL, HOE, REAP}
var center:=Vector2.ZERO
var radius_sq:=0.
var tracked:=-1
var pending:Dictionary={}
# Hunts use Fauna volume and reach even when the work bus is silent.
var rabbit_radius_sq:=0.
var rabbit_at:=Vector2.INF
# Independent of the work channel. Collapse a whole formation into one
# nearby contact per frame, without retaining any combatants or save data.
var sword_radius_sq:=0.
var sword_at:=Vector2.ZERO
var sword_distance_sq:=INF
var sword_hits:=0

func rabbit_caught(pos:Vector3):
	if rabbit_radius_sq<=0.: return
	var at:=Vector2(pos.x,pos.z)
	var d:=center.distance_squared_to(at)
	if d<rabbit_radius_sq and d<center.distance_squared_to(rabbit_at):
		rabbit_at=at

func sword_contact(pos:Vector3):
	if sword_radius_sq<=0.: return
	var at:=Vector2(pos.x,pos.z)
	var d:=center.distance_squared_to(at)
	if d>sword_radius_sq: return
	sword_hits+=1
	if d<sword_distance_sq:
		sword_distance_sq=d
		sword_at=at

func emit(kind:int,cell:Vector2i,actor:=-1):
	if radius_sq<=0.: return
	var d:=center.distance_squared_to(Vector2(cell))
	if d>radius_sq: return
	if tracked>=0 and actor==tracked: d=-1.
	# One candidate per material, even if a thousand workers strike at once.
	if not pending.has(kind) or d<pending[kind].z:
		pending[kind]=Vector3(cell.x,cell.y,d)
