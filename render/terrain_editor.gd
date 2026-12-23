extends RefCounted

# The same set of world cells drives the mask, the stroke and undo history.
# The model owns geography. This controller only owns the current gesture.
const Terrain=preload("res://world/terraform.gd")
enum {FREE,OUTLINE,FILL}
enum {ROUND,SQUARE,WILD,SOFT}
const NONE:=Vector2i(2147483647,2147483647)
const MAX_RADIUS:=32
const MAX_REGION:=12288
const MAX_OUTLINE:=32768
const BATCH:=320
const BUDGET_US:=4400
const REPEAT:=.19
const STEPS:=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
var tool:=-1
var mode:=FREE
var radius:=4
var intensity:=.75
var shape:=ROUND
var preview:Dictionary={}
var closed:=false
var drawing:=false
var rejected:=""
var pointer:=Vector2.INF
var _last:=NONE
var _time:=0.
var _contour:Array[Vector2i]=[]
var _outline_error:=false
var _stamp:Dictionary={}
var _stamp_key:=Vector3i(-1,-1,-1)
var _dirty:=true
var _hovered:=NONE
var _image:Image
var _texture:ImageTexture
var _visible:=false
var _transaction:=false
var _last_batch:=-1
var _replaying:=0
var _planned:=false
var _weights:Dictionary={}
var _queue:Array[Vector2i]=[]
var _pending:Dictionary={}
var _cursor:=0
var _fill_checked:Dictionary={}
var _fill_front:Array[Vector2i]=[]
var _fill_cursor:=0
var _fill_kind:=-1
var _fill_revision:=-1
var _fill_requested:=false
var _last_mode:=-1

func active() -> bool:
	return tool>=0

func busy() -> bool:
	return _replaying>0 or _cursor<_queue.size() or _fill_requested

func pending() -> int:
	return _queue.size()-_cursor+_replaying

func measuring() -> bool:
	return not _fill_front.is_empty()

func _hide(game):
	if _visible and game.terrain: game.terrain.brush(null)
	_visible=false

func _clear_options():
	_hovered=NONE
	_last=NONE
	closed=false
	rejected=""
	_last_mode=-1
	_outline_error=false
	_contour.clear()
	preview={}
	_fill_front.clear()
	_fill_checked.clear()
	_fill_requested=false
	_dirty=true

func invalidate(game):
	_clear_options()
	_hide(game)
	game.toolbar.queue_redraw()
	game.toolbar.tray.queue_redraw()

func cancel(game):
	# A pending contour is only a preview. The user has already committed
	# a released contour or a freehand stroke, including the queued tail.
	if active() or busy():
		flush(game)
		tool=-1
		invalidate(game)
	pointer=Vector2.INF

func select(game,id:int):
	if id<0:
		cancel(game)
		return
	if game.sim.map.version<2:
		game.guide.notify("Usa un mundo nuevo o crea un océano")
		return
	flush(game)
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.opened=false
	game.guide.timeout=0.
	game.left_down=false
	game.dragging=false
	game.follow=-1
	game.camp_view=false
	game.hint=0.
	tool=id
	invalidate(game)
	game.guide.queue_redraw()

func history(game,forward:bool):
	if game.sim.map.version<2: return
	flush(game)
	var edits=game.sim.map.edits
	var changed:bool=edits.redo(game.sim,BATCH) if forward else edits.undo(game.sim,BATCH)
	_replaying=edits.remaining()
	if not changed: game.guide.notify("Nada que rehacer" if forward else "Nada que deshacer")
	invalidate(game)

func _begin(game):
	if _transaction: return
	_transaction=true
	_planned=false
	game.sim.map.edits.begin()

func _end(game):
	if not _transaction: return
	game.sim.map.edits.commit()
	_transaction=false
	_queue.clear()
	_pending.clear()
	_weights.clear()
	_cursor=0
	_hovered=NONE
	_fill_checked.clear()
	game.toolbar.queue_redraw()
	game.toolbar.tray.queue_redraw()

func _pump(game,force:=false):
	if not _transaction: return
	# Mouse down, motion, release and sync can all run in a single frame.
	# Share the budget so they cannot each start a full terrain batch.
	if not force and _cursor<_queue.size() and _last_batch==Engine.get_process_frames(): return
	var until:=Time.get_ticks_usec()+BUDGET_US
	# Choose the water surface from the whole initial stamp, not only the
	# first batch. A coastline may be at the far end of the outline.
	if not _planned and tool<=Terrain.SHALLOW and not _pending.is_empty():
		_planned=true
		game.sim.map.edits.plan_water(game.sim,_pending)
	while _cursor<_queue.size():
		var cells:={}
		var end:=mini(_cursor+BATCH,_queue.size())
		for i in range(_cursor,end):
			var c:=_queue[i]
			cells[c]=_pending[c]
			_pending.erase(c)
		_cursor=end
		_last_batch=Engine.get_process_frames()
		game.sim.map.edits.paint(game.sim,tool,cells,intensity)
		if not force and Time.get_ticks_usec()>=until: break
	if _cursor==_queue.size() and not drawing: _end(game)
	elif _cursor>4096:
		_queue=_queue.slice(_cursor)
		_cursor=0
	game.toolbar.queue_redraw()

func flush(game):
	if _replaying:
		game.sim.map.edits.replay(game.sim)
		_replaying=0
	if _fill_requested: _scan_region(game,true)
	drawing=false
	if _transaction: _pump(game,true)
	_clear_options()
	_hide(game)

# A softly weighted outer ring is also used on the two relief brushes. A
# deterministic outline for WILD keeps the preview identical to the stroke.
func stencil() -> Dictionary:
	var key:=Vector3i(radius,shape,tool)
	if key==_stamp_key: return _stamp
	_stamp_key=key
	_stamp.clear()
	for z in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			var v:=Vector2i(x,z)
			var d:=float(maxi(absi(x),absi(z))) if shape==SQUARE else v.length()
			var edge:=float(radius)+.24
			if shape==WILD:
				var a:=atan2(z,x)
				edge*=.86+.078*sin(a*3.7+1.)+.09*cos(a*6.)+.037*sin(a*11.)
			if d>edge: continue
			var amount:=1.
			if shape==SOFT or tool in [Terrain.HILL,Terrain.MOUNTAIN]:
				amount=lerpf(1.,.14,smoothstep(.0,1.,d/maxf(1.,edge)))
			_stamp[v]=amount
	return _stamp

func footprint(at:Vector2i,area:Rect2i) -> Dictionary:
	var result:={}
	var brush:=stencil()
	for offset:Vector2i in brush:
		var c:=at+offset
		if area.has_point(c): result[c]=brush[offset]
	return result

func _add(c:Vector2i,w:float):
	if _pending.has(c): _pending[c]=maxf(_pending[c],w)
	else:
		_queue.append(c)
		_pending[c]=w

func _dab(at:Vector2i,area:Rect2i,repeat:=false):
	var brush:=stencil()
	for offset:Vector2i in brush:
		var c:=at+offset
		if not area.has_point(c): continue
		var w:float=brush[offset]
		var before:float=_weights.get(c,0.)
		if not repeat and w<=before: continue
		_weights[c]=w
		# Overlapping soft stamps accumulate only the added height, including
		# weights still waiting in a previous batch of the same stroke.
		if not repeat and before>0. and tool>=Terrain.HILL:
			w=w-before+float(_pending.get(c,0.))
		_add(c,w)

func _free_to(at:Vector2i,area:Rect2i):
	if _last==NONE: _dab(at,area)
	elif at!=_last:
		var start:=Vector2(_last)
		var n:=ceili(start.distance_to(at)/maxi(1,radius/3))
		var prev:=_last
		for i in range(1,n+1):
			var c:=Vector2i(start.lerp(at,float(i)/n).round())
			if c==prev: continue
			# Single-cell canals must be connected even on diagonals.
			if (radius==0 or (shape==WILD and radius==1)) and prev.x!=c.x and prev.y!=c.y:
				_dab(Vector2i(prev.x,c.y),area)
			_dab(c,area)
			prev=c
	_last=at
	_time=0.

func _line(a:Vector2i,b:Vector2i,result:Dictionary):
	var n:=maxi(absi(a.x-b.x),absi(a.y-b.y))
	result[a]=1.
	for i in range(1,n+1):
		result[Vector2i(Vector2(a).lerp(b,float(i)/n).round())]=1.

func _near_start(points:Array[Vector2i]) -> bool:
	var tolerance:=clampi(1+radius/2,2,4)
	return points.size()>=4 and points[0].distance_squared_to(points[-1])<=tolerance*tolerance

# Scan-convert a closed outline with the even/odd rule. Never flood from an
# assumed "inside" seed, which might be outside a concave or broken loop.
func raster(points:Array[Vector2i],area:Rect2i) -> Dictionary:
	if not _near_start(points): return {}
	var rows:={}
	var mask:={}
	var a:=points[-1]
	var signed_area:=0
	for b in points:
		if not area.has_point(b): return {}
		signed_area+=a.x*b.y-a.y*b.x
		_line(a,b,mask)
		if a.y!=b.y:
			for y in range(mini(a.y,b.y),maxi(a.y,b.y)):
				if not rows.has(y): rows[y]=[]
				rows[y].append(a.x+(b.x-a.x)*float(y-a.y)/(b.y-a.y))
		a=b
	if absi(signed_area)<8: return {}
	for y:int in rows:
		var row:Array=rows[y]
		row.sort()
		for j in range(1,row.size(),2):
			var width:=floori(row[j])-ceili(row[j-1])+1
			if width>MAX_OUTLINE: return {}
			for x in range(ceili(row[j-1]),floori(row[j])+1):
				mask[Vector2i(x,y)]=1.
				if mask.size()>MAX_OUTLINE: return {}
	return mask if mask.size()<=MAX_OUTLINE else {}

func _outline_to(at:Vector2i,area:Rect2i):
	if at==_last: return
	if _contour.size()>=4096:
		_outline_error=true
		rejected="Contorno demasiado largo"
		return
	_contour.append(at)
	if closed:
		preview={}
		for i in range(1,_contour.size()): _line(_contour[i-1],_contour[i],preview)
	elif _last!=NONE: _line(_last,at,preview)
	else: preview[at]=1.
	_last=at
	closed=false
	if not _outline_error and _near_start(_contour):
		var result:=raster(_contour,area)
		if not result.is_empty():
			preview=result
			closed=true
		elif _contour.size()>=8: rejected="Contorno demasiado grande o estrecho"
	elif not _outline_error: rejected=""
	_dirty=true

func _new_region(game,at:Vector2i):
	preview={}
	_fill_checked={at:true}
	_fill_front=[at]
	_fill_cursor=0
	_fill_kind=game.sim.map.edits.kind_at(game.sim.map,at)
	_fill_revision=game.sim.map.edits.revision
	_hovered=at
	rejected=""
	_dirty=true

func _scan_region(game,force:=false):
	if _fill_front.is_empty(): return
	var map=game.sim.map
	var area:Rect2i=game.sim.nav.area
	var limit:=mini(MAX_REGION,area.get_area()/3)
	var end:=_fill_cursor+1024
	while _fill_cursor<_fill_front.size() and (force or _fill_cursor<end):
		var at:=_fill_front[_fill_cursor]
		_fill_cursor+=1
		preview[at]=1.
		if preview.size()>limit:
			rejected="Zona demasiado extensa · usa Contorno"
			preview={}
			_fill_front.clear()
			break
		for dir:Vector2i in STEPS:
			var c:=at+dir
			if not area.has_point(c) or _fill_checked.has(c): continue
			if map.edits.kind_at(map,c)!=_fill_kind: continue
			_fill_checked[c]=true
			_fill_front.append(c)
	if _fill_cursor>=_fill_front.size(): _fill_front.clear()
	_dirty=true
	if _fill_front.is_empty():
		if _fill_requested:
			_fill_requested=false
			_submit(game)
		game.toolbar.queue_redraw()

func _submit(game):
	if preview.is_empty() or not rejected.is_empty():
		game.guide.notify(rejected if rejected!="" else "Cierra el contorno antes de soltar")
		return
	_begin(game)
	for c:Vector2i in preview: _add(c,preview[c])

func _inside(game,pos:Vector2) -> Vector2i:
	if game.toolbar.covers(pos) or not game.get_viewport().get_visible_rect().has_point(pos): return NONE
	for box:Rect2 in game.guide.panels:
		if box.has_point(pos): return NONE
	var c:Vector2i=game.guide.ground_cell(pos)
	return c if game.sim.nav.area.has_point(c) else NONE

func _move(game,at:Vector2i):
	if at==NONE:
		if drawing and mode==OUTLINE:
			rejected="El contorno salió de la zona editable"
			_outline_error=true
			closed=false
		_last=NONE
		_hovered=NONE
		_hide(game)
		return
	var area:Rect2i=game.sim.nav.area
	if drawing and mode==OUTLINE:
		_outline_to(at,area)
		return
	if drawing and mode==FREE and at!=_last: _free_to(at,area)
	# A flood or draining crater may change a region under a still cursor.
	if mode==FILL and _fill_revision!=game.sim.map.edits.revision:
		_new_region(game,at)
		_last_mode=mode
		return
	if at==_hovered and mode==_last_mode: return
	_hovered=at
	_last_mode=mode
	if mode==FILL:
		if not _fill_checked.has(at): _new_region(game,at)
	else:
		preview=footprint(at,area) if mode==FREE else {at:1.}
	_dirty=true

func _press(game,at:Vector2i):
	if busy():
		game.guide.notify("Terminando el trazo anterior")
		return
	if at==NONE: return
	_move(game,at)
	game.guide.timeout=0.
	if mode==FILL:
		if _fill_front.is_empty(): _submit(game)
		else: _fill_requested=true
		return
	drawing=true
	_last=NONE
	if mode==OUTLINE:
		preview={}
		_contour.clear()
		_outline_error=false
		closed=false
		rejected=""
		_outline_to(at,game.sim.nav.area)
	else:
		_begin(game)
		_free_to(at,game.sim.nav.area)
		if _queue.size()<=BATCH: _pump(game)

func _release(game,at:Vector2i):
	_move(game,at)
	drawing=false
	_last=NONE
	if mode==OUTLINE:
		if closed and not _outline_error: _submit(game)
		else: game.guide.notify(rejected if rejected!="" else "Contorno abierto · Sin cambios")
		_contour.clear()
		closed=false
		_outline_error=false
		rejected=""
		_hovered=NONE
	elif not busy(): _end(game)
	game.toolbar.queue_redraw()

func handle(game,event:InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if active() and event.keycode==KEY_ESCAPE:
			cancel(game)
			game.toolbar.close()
			return true
		if event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:
			history(game,event.keycode==KEY_Y or event.shift_pressed)
			return true
	if not active(): return false
	var moved:bool=event is InputEventMouse and event.position!=pointer
	if event is InputEventMouse: pointer=event.position
	if event is InputEventMouseMotion:
		if drawing and moved: _move(game,_inside(game,pointer))
		return drawing
	if not event is InputEventMouseButton: return false
	if event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed: _press(game,_inside(game,pointer))
		# When raising terrain, the ray hits a new cell without mouse motion.
		# Keep the end of a held stroke anchored to its last deliberate move.
		elif drawing: _release(game,_inside(game,pointer) if moved else _last)
		return true
	if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and (event.shift_pressed or event.ctrl_pressed):
		if drawing or busy(): return true
		var d:=1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1
		if event.shift_pressed: intensity=clampf(snappedf(intensity+.05*d,.05),.05,1.)
		elif mode==FREE: radius=clampi(radius+d,0,MAX_RADIUS)
		invalidate(game)
		return true
	return false

func _show(game):
	if preview.is_empty() or not rejected.is_empty() or (not _fill_front.is_empty() and mode==FILL):
		_hide(game)
		return
	var side:int=game.sim.map.stride
	if not _image or _image.get_width()!=side:
		_image=Image.create(side,side,false,Image.FORMAT_R8)
		_texture=null
		_dirty=true
		_visible=false
	if _dirty:
		_image.fill(Color.BLACK)
		var center:=Vector2i.ONE*int(game.sim.map.extent)
		for c:Vector2i in preview:
			_image.set_pixelv(c+center,Color(float(preview[c]),0.,0.))
		if _texture: _texture.update(_image)
		else: _texture=ImageTexture.create_from_image(_image)
		_dirty=false
	if not _visible:
		game.terrain.brush(_texture)
		_visible=true

func sync(game,dt:float):
	if _replaying:
		var edits=game.sim.map.edits
		edits.replay(game.sim,BATCH)
		_replaying=edits.remaining()
		game.toolbar.queue_redraw()
		game.toolbar.tray.queue_redraw()
		return
	if not active(): return
	var pos:Vector2=game.guide.pointer if game.guide.pointer!=Vector2.INF else pointer
	if pos==Vector2.INF: pos=game.get_viewport().get_mouse_position()
	var at:=_inside(game,pos)
	if not _fill_requested and (drawing or not busy()):
		if not drawing or pos!=pointer: _move(game,at)
		pointer=pos
		if drawing and mode==FREE and tool>=Terrain.HILL and not busy() and _last!=NONE:
			_time+=dt
			if _time>=REPEAT:
				_dab(_last,game.sim.nav.area,true)
				_time=0.
	_scan_region(game)
	_pump(game)
	if at==NONE: _hide(game)
	else: _show(game)
	if drawing or mode!=FREE: game.toolbar.queue_redraw()
