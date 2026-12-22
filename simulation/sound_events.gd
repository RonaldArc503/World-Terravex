extends RefCounted

# Transient, not part of the snapshot. Only the simulation writes during a
# step. The listener drains the queue after the worker has joined.
enum {AXE, PICK, WOOD, SAW, METAL, FINISH, FALL, HOE, REAP}
var center:=Vector2.ZERO
var radius_sq:=0.
var tracked:=-1
var pending:Dictionary={}

func emit(kind:int,cell:Vector2i,actor:=-1):
	if radius_sq<=0.: return
	var d:=center.distance_squared_to(Vector2(cell))
	if d>radius_sq: return
	if tracked>=0 and actor==tracked: d=-1.
	# One candidate per material, even if a thousand workers strike at once.
	if not pending.has(kind) or d<pending[kind].z:
		pending[kind]=Vector3(cell.x,cell.y,d)
