extends Control

const Sim=preload("res://simulation/walkers.gd")
const Catalog=preload("res://render/tool_catalog.gd")
enum {WORLD,CREATURES,ARMS,REALMS,MAP,SETTINGS,PAUSE,SPEED}
const NAMES:=["Mundo","Criaturas","Armas y poderes","Reinos","Mapa · Atlas","Configuración","Pausa","Velocidad"]
const SYMBOLS:=["world","paw","arms","crown","map","gear","pause"]
const GROUPS:=[Catalog.WORLD,{},Catalog.ARMS,Catalog.REALMS,{},Catalog.SETTINGS,{},{}]
const CLIMATE:=["weather_auto","weather_clear","weather_rain","weather_storm","weather_last"]
const GOLD:=Color("ffda83")
const INK:=Color("101d20")
const BASE:=Color("162c2bfa")
const ACTIVE:=Color("42604c")
const TEXT:=Color("fff4d5")
const DIM:=Color("adccba")
const EDGE:=Color("778972")
const FACE:=Color("243d38")
const RIM:=Color("415953")
const BAR:=Rect2(8,6,204,32)
const TIME:=Rect2(220,6,80,32)
var icons:=preload("res://render/tool_icons.gd").new()
var audio_panel:=preload("res://render/audio_panel.gd").new()
var palette:=preload("res://render/terrain_palette.gd").new()
var tray:=Control.new()
var tip:=Control.new()
var tween:Tween
var headers:Array[Rect2]=[]
var items:Dictionary={}
var tabs:Dictionary={}
var entries:Array=[]
var opened:=-1
var section:=""
var offset:=0
var capacity:=0
var panel:=Rect2()
var row_end:=-1
var previous:=Rect2()
var next:=Rect2()
var paused:=false
var speed:=1
var selected:=-1
var crown_choice:=""
var pointer:=Vector2(-1,-1)
var tooltip:=""
var tip_box:=Rect2()
var counts:=PackedInt32Array()
var census:=-1
var weather_state:=-1
# A newly selected tool can act on its first world click. Browsing the
# toolbar again must not fire a previously selected power on dismissal.
var targeting:=false

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for child in [tray,tip]:
		child.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(child)
	tray.hide()
	tray.draw.connect(_draw_tray)
	tip.draw.connect(_draw_tip)
	resized.connect(_resize)
	for i in 6: headers.append(Rect2(11+i*33,9,33,26))
	headers.append(Rect2(223,9,32,26))
	headers.append(Rect2(255,9,42,26))

func _resize():
	if opened>=0: _layout()
	_hover(Vector2(-1,-1))

func refresh(stopped:bool,rate:int):
	var game=get_parent()
	if opened>=0 and row_end!=_room(): _layout()
	var active:int=game.guide.creature if game.guide.creature>=0 else -1-game.guide.fire_tool
	if paused!=stopped or speed!=rate or selected!=active or crown_choice!=game.guide.strategy_panel.choice:
		crown_choice=game.guide.strategy_panel.choice
		paused=stopped
		speed=rate
		selected=active
		queue_redraw()
		if opened>=0: tray.queue_redraw()
		if covers(pointer): _hover(pointer)
	if opened==CREATURES and census!=game.sim.tick/10:
		census=game.sim.tick/10
		counts.resize(Sim.SPECIES.size()+1)
		counts.fill(0)
		for a in game.sim.animals:
			if a.action!=Sim.ABSENT: counts[a.kind]+=1
		counts[Sim.HUMAN]=game.sim.routes.total()
		tray.queue_redraw()
	if opened==WORLD:
		var w=game.sim.weather
		var state:int=w.mode*2+int(w.strikes>0)
		if state!=weather_state:
			weather_state=state
			tray.queue_redraw()

func _animate(showing:bool):
	if tween: tween.kill()
	if showing:
		tray.show()
		tray.position.y=-5.
		tray.modulate.a=.3
	elif not tray.visible: return
	tween=create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var duration:=.12 if showing else .085
	tween.tween_property(tray,"position:y",0. if showing else -5.,duration)
	tween.tween_property(tray,"modulate:a",1. if showing else 0.,duration)
	if not showing: tween.chain().tween_callback(tray.hide)

func close(immediate:=false):
	targeting=false
	palette.reset()
	audio_panel.close(self)
	if immediate:
		if tween: tween.kill()
		tray.hide()
	elif opened>=0: _animate(false)
	opened=-1
	section=""
	items.clear()
	tabs.clear()
	tooltip=""
	tip.queue_redraw()
	queue_redraw()

func _open(index:int):
	var game=get_parent()
	targeting=false
	if index==MAP or index==PAUSE:
		game.command(KEY_M if index==MAP else KEY_SPACE)
		refresh(game.paused,game.guide.speed)
		return
	if opened==index: return
	palette.reset()
	var entering:=opened<0
	audio_panel.close(self)
	opened=index
	section=""
	offset=0
	census=-1
	if index==CREATURES:
		entries=[]
		for i in Sim.SPECIES.size(): entries.append([Sim.SPECIES[i],i])
		entries.append(["Humano",Sim.HUMAN])
	elif index==SPEED:
		entries=[]
		for i in range(1,6): entries.append(["×%d"%i,i])
	else:
		section=GROUPS[index].keys()[0]
		entries=GROUPS[index][section]
	refresh(game.paused,game.guide.speed)
	_layout()
	_hover(pointer)
	if entering: _animate(true)

func _room() -> int:
	var end:=int(size.x)
	for rect:Rect2 in get_parent().guide.panels:
		if rect.position.x>size.x*.5 and rect.position.y<125.:
			end=mini(end,int(rect.position.x))
	return end

func _layout():
	items.clear()
	tabs.clear()
	previous=Rect2()
	next=Rect2()
	if editing():
		palette.layout(self)
		tray.queue_redraw()
		queue_redraw()
		return
	var sections:Array=GROUPS[opened].keys()
	var width:=47 if opened==SPEED else (80 if opened==CREATURES else 76)
	row_end=_room()
	var limit:=row_end-26
	capacity=maxi(1,limit/width)
	var wrap:=row_end<size.x and entries.size()>capacity and entries.size()<=capacity*2
	var columns:=capacity
	if wrap: capacity=entries.size()
	var scroll:=entries.size()>capacity
	if scroll: capacity=maxi(1,(limit-44)/width)
	offset=clampi(offset,0,maxi(0,entries.size()-capacity))
	columns=mini(columns,mini(capacity,entries.size()))
	var span:=columns*width
	var total:=maxi(span+(44 if scroll else 0),mini(limit,sections.size()*(109 if opened==WORLD else 80)))
	var left:=maxi(8,roundi(headers[opened].get_center().x-total*.5)-5)
	left=mini(left,maxi(8,row_end-total-18))
	var top:=48 if sections.is_empty() else 73
	var height:=29 if opened==SPEED else (56 if opened==CREATURES else 45)
	panel=Rect2(left,43,total+10,top+height-38+(height+2 if wrap else 0))
	for i in sections.size():
		var x:=roundi(float(i*total)/sections.size())
		var end:=roundi(float((i+1)*total)/sections.size())
		tabs[sections[i]]=Rect2(left+5+x,47,end-x,21)
	if scroll:
		previous=Rect2(left+5,top,20,height)
		next=Rect2(panel.end.x-25,top,20,height)
	var start:=left+5+(total-span)/2
	if opened==SETTINGS and not scroll:
		width=mini(118,total/columns)
		start=left+5+(total-columns*width)/2
	for i in mini(capacity,entries.size()-offset):
		items[entries[offset+i][1]]=Rect2(start+(i%columns)*width,top+(i/columns)*(height+2),width,height)
	tray.queue_redraw()
	queue_redraw()

func _choose(code):
	var game=get_parent()
	var guide=game.guide
	if editing():
		palette.choose(self,code,pointer)
		return
	if game.editor.active() and opened in [REALMS,CREATURES,ARMS]:
		game.editor.cancel(game)
	targeting=false
	if opened==CREATURES:
		if game.guide.creature==code: game.guide.creature=-1
		else: game.choose_creature(code)
		targeting=guide.creature>=0
	elif opened==SPEED: guide.set_speed(code)
	elif code is int:
		game.command(code)
		targeting=(opened==ARMS and guide.fire_tool!=0) or (code==KEY_P and guide.planting)
	elif code in CLIMATE: game.select_weather(CLIMATE.find(code))
	elif code in ["shadows","ssao"]: game.toggle_graphics(code)
	elif code=="sound":
		audio_panel.opened=true
		queue_redraw()
	elif code=="margin": game.cycle_margin()
	else:
		game.toggle_politics(code)
		targeting=guide.strategy_panel.choosing and guide.strategy_panel.choice==code
	# Loading a different world rebuilds the toolbar. Otherwise preserve the
	# current tab and scroll position, including changes to related layers.
	if opened<0: return
	refresh(game.paused,guide.speed)
	tray.queue_redraw()
	_hover(pointer)

func _scroll(step:int):
	offset+=step
	_layout()
	_hover(pointer)

func editing() -> bool:
	return opened==WORLD and section==Catalog.EDIT

func _compact() -> bool:
	return get_parent().editor.active()

func covers(pos:Vector2) -> bool:
	if _compact() and palette.COMPACT.grow(1).has_point(pos): return true
	return BAR.grow(1).has_point(pos) or TIME.grow(1).has_point(pos) or (opened>=0 and panel.grow(1).has_point(pos)) or (audio_panel.opened and audio_panel.BOX.grow(2).has_point(pos))

func handle(event:InputEvent) -> bool:
	var game=get_parent()
	if palette.sliding!="":
		if event is InputEventMouseMotion:
			palette.move_slider(self,event.position)
			return true
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed: palette.sliding=""
			return true
	if game.editor.drawing and event is InputEventMouse:
		return game.editor.handle(game,event)
	if event is InputEventKey and game.editor.handle(game,event): return true
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE and (opened>=0 or audio_panel.opened):
		close()
		if game.guide.creature>=0 or game.guide.fire_tool or game.guide.strategy_panel.choosing: game.command(KEY_ESCAPE)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=event.position
		if _compact() and palette.COMPACT.grow(1).has_point(pointer):
			for key in palette.compact:
				if palette.compact[key].has_point(pointer):
					game.soundscape.ui()
					palette.choose(self,key,pointer)
					break
			return true
		for i in headers.size():
			if headers[i].has_point(event.position):
				game.soundscape.ui()
				_open(i)
				return true
	if audio_panel.handle(self,event): return true
	if event is InputEventKey and event.pressed and opened>=0:
		tray.queue_redraw()
		return false
	if event is InputEventMouseMotion:
		if covers(event.position) or covers(pointer) or tooltip!="":
			_hover(event.position)
			queue_redraw()
			if opened>=0: tray.queue_redraw()
		return covers(event.position) and not game.left_down
	if not event is InputEventMouseButton: return false
	var pos:Vector2=event.position
	if not event.pressed: return false
	if opened>=0 and panel.grow(1).has_point(pos):
		if editing() and event.button_index!=MOUSE_BUTTON_LEFT: return true
		if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT]: _scroll(1)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT]: _scroll(-1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			targeting=false
			for tab in tabs:
				if tabs[tab].has_point(pos):
					game.soundscape.ui()
					if section==tab: return true
					audio_panel.close(self)
					palette.reset()
					section=tab
					offset=0
					entries=GROUPS[opened][section]
					_layout()
					_hover(pos)
					return true
			if previous.has_point(pos): _scroll(-1)
			elif next.has_point(pos): _scroll(1)
			for key in items:
				if items[key].has_point(pos):
					game.soundscape.ui()
					_choose(key)
					return true
		return true
	if covers(pos): return true
	if opened<0 or (editing() and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]):
		return game.editor.handle(game,event)
	if event.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return false
	var use_tool:bool=targeting and event.button_index==MOUSE_BUTTON_LEFT
	close()
	if event.button_index==MOUSE_BUTTON_RIGHT and game.guide.strategy_panel.choosing: return false
	if use_tool: return game.editor.handle(game,event)
	# Visible controls in a side panel still receive the click that dismisses
	# the tray. Empty terrain only dismisses it.
	if event.button_index==MOUSE_BUTTON_LEFT:
		for box in game.guide.panels:
			if box.has_point(pos): return false
	return true

func _hover(pos:Vector2):
	pointer=pos
	tooltip=""
	for i in headers.size():
		if headers[i].has_point(pos):
			tooltip="Reanudar" if i==PAUSE and paused else NAMES[i]
			tip_box=headers[i]
	if _compact():
		for key in palette.compact:
			if palette.compact[key].has_point(pos):
				tooltip=palette.description(key)
				tip_box=palette.compact[key]
	if opened>=0 and panel.has_point(pos):
		for tab in tabs:
			if tabs[tab].has_point(pos):
				tooltip=tab
				tip_box=tabs[tab]
		if editing():
			for key in items:
				if items[key].has_point(pos):
					tooltip=palette.description(key)
					tip_box=items[key]
			tip.queue_redraw()
			return
		for entry in entries:
			var code=entry[1]
			if not items.has(code) or not items[code].has_point(pos): continue
			tip_box=items[code]
			tooltip=entry[3] if entry.size()>3 else entry[0]
			if opened==SPEED: tooltip="Velocidad "+tooltip
			elif opened==CREATURES:
				tooltip="Colocar "+tooltip.to_lower()
				if code==Sim.HUMAN: tooltip+="  ·  Máximo de %d por reino"%Sim.Routes.HUMAN_LIMIT
			elif code is int:
				if opened!=ARMS: tooltip+="  ·  "+OS.get_keycode_string(code)
			elif code=="margin":
				var nav=get_parent().navigation
				tooltip+="  ·  %d %%"%nav.MARGINS[nav.margin]
			elif code=="weather_last" and not get_parent().sim.weather.strikes: tooltip="Todavía no han caído rayos"
		if previous.has_point(pos) or next.has_point(pos):
			tip_box=previous if previous.has_point(pos) else next
			tooltip="Anterior" if previous.has_point(pos) else "Siguiente"
	tip.queue_redraw()

func _draw_tip():
	if tooltip=="" or audio_panel.opened: return
	var font:=ThemeDB.fallback_font
	var width:=ceilf(font.get_string_size(tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)+16
	var y:=panel.end.y+5 if opened>=0 else 43.
	var x:=clampf(roundf(tip_box.get_center().x-width*.5),7.,size.x-width-7.)
	var rect:=Rect2(x,y,width,21)
	tip.draw_rect(rect.grow(1),INK)
	tip.draw_rect(rect,BASE)
	tip.draw_rect(Rect2(x,y,2,21),GOLD)
	tip.draw_string(font,Vector2(x+8,y+15),tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,11,TEXT)

func _label(at:Vector2,label:String,tint:Color,points:=11):
	draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)

func _frame(canvas:Control,box:Rect2):
	canvas.draw_rect(Rect2(box.position+Vector2(-1,1),box.size+Vector2(2,2)),Color("101d2099"))
	canvas.draw_rect(box.grow(1),INK)
	canvas.draw_rect(box,EDGE)
	canvas.draw_rect(box.grow(-1),BASE)
	for x in [box.position.x,box.end.x-2]:
		for y in [box.position.y,box.end.y-2]:
			canvas.draw_rect(Rect2(x,y,2,2),GOLD)

func _button(canvas:Control,box:Rect2,active:bool):
	var hover:=box.has_point(pointer)
	var inner:=box.grow_individual(-1,0,-1,0)
	canvas.draw_rect(inner,ACTIVE if active else (RIM if hover else FACE))
	if active or hover:
		canvas.draw_rect(inner,GOLD if active else DIM,false,1.)
		if active: canvas.draw_rect(Rect2(inner.position.x,inner.end.y-3,inner.size.x,3),GOLD)
	else: canvas.draw_rect(Rect2(inner.position,Vector2(inner.size.x,1)),RIM)

func _symbol(canvas:Control,key:String,center:Vector2,tint:=GOLD):
	var tex:=icons.icon(key)
	var dim:=tex.get_size()*2
	var rect:=Rect2((center-dim*.5).floor(),dim)
	canvas.draw_texture_rect(tex,Rect2(rect.position+Vector2(1,1),dim),false,INK)
	canvas.draw_texture_rect(tex,rect,false,Color.WHITE if key in icons.ART else tint)

func _draw():
	_frame(self,BAR)
	_frame(self,TIME)
	if _compact(): palette.draw_compact(self)
	for i in headers.size():
		var box:=headers[i]
		var active:=i==opened or (i==CREATURES and selected>=0) or (i==ARMS and selected< -1) or (i==REALMS and crown_choice!="") or (i==SETTINGS and audio_panel.opened)
		_button(self,box,active)
		if i==SPEED:
			draw_string(ThemeDB.fallback_font,box.position+Vector2(0,18),"×%d"%speed,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,14,GOLD)
		else: _symbol(self,"play" if i==PAUSE and paused else SYMBOLS[i],box.get_center())
	if audio_panel.opened: audio_panel.draw(self,get_local_mouse_position())

func _active(code) -> bool:
	var game=get_parent()
	if editing():
		var i:=palette._index(Catalog.TERRAIN,code)
		return i>=0 and game.editor.tool==Catalog.EDIT_IDS[i]
	if opened==CREATURES: return selected==code
	if opened==SPEED: return speed==code
	if opened==ARMS: return game.guide.fire_tool==game.guide.power_for(code)
	if code is int:
		match code:
			KEY_F2: return game.guide.opened
			KEY_F3: return game.stats
			KEY_F1: return game.help
			KEY_C: return game.cycling
			KEY_P: return game.guide.planting
			KEY_T: return game.forest.hidden
			KEY_F11: return DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	elif code in CLIMATE: return game.sim.weather.mode==CLIMATE.find(code)
	elif code=="ssao": return game.occlusion_enabled
	elif code=="shadows": return game.shadows_enabled
	elif code=="sound": return audio_panel.opened
	elif opened==REALMS: return game.political_option(code)
	return false

func _caption(box:Rect2,title:String,color:Color,points:int):
	tray.draw_string(ThemeDB.fallback_font,Vector2(box.position.x,box.end.y-7),title,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,points,color)

func _draw_tray():
	get_parent().finish_world_step()
	if opened<0: return
	_frame(tray,panel)
	for tab in tabs:
		var box:Rect2=tabs[tab]
		var current:bool=tab==section
		if current or box.has_point(pointer): tray.draw_rect(box,ACTIVE if current else RIM)
		if current: tray.draw_rect(Rect2(box.position.x,box.end.y-2,box.size.x,2),GOLD)
		_caption(box,tab,GOLD if current else DIM,11)
	if editing():
		palette.draw(self)
		return
	if previous.has_area():
		for box:Rect2 in [previous,next]:
			var forward:=box==next
			var enabled:=offset+capacity<entries.size() if forward else offset>0
			_button(tray,box,false)
			var p:=box.get_center()
			var step:=Vector2(4 if forward else -4,0)
			tray.draw_polyline(PackedVector2Array([p-step+Vector2.UP*7,p+step,p-step+Vector2.DOWN*7]),GOLD if enabled else EDGE,2.)
	for i in mini(capacity,entries.size()-offset):
		var entry:Array=entries[offset+i]
		var key=entry[1]
		var box:Rect2=items[key]
		var active:=_active(key)
		_button(tray,box,active)
		if opened==CREATURES:
			_creature(key,box)
		elif opened!=SPEED:
			_symbol(tray,entry[2],Vector2(box.get_center().x,box.position.y+16),Color("9edbc5") if i%2 else GOLD)
		var disabled:bool=key is String and key=="weather_last" and not get_parent().sim.weather.strikes
		var points:=14 if opened==SPEED else (9 if key is String and key=="incite" else 10)
		_caption(box,entry[0],GOLD if active else (DIM if disabled else TEXT),points)

func _creature(kind:int,box:Rect2):
	var game=get_parent()
	var sprite:Texture2D
	if kind==Sim.HUMAN:
		if game.has_camp(): sprite=game.camp.art.portrait(game.sim.town.people[0])
	else: sprite=game.forest.fauna[kind].mesh.material.get_shader_parameter("atlas")
	var center:=Vector2(box.get_center().x,box.position.y+22)
	if sprite:
		var dim:=(sprite.get_size()*minf(32./sprite.get_height(),49./sprite.get_width())).round()
		tray.draw_texture_rect(sprite,Rect2((center-dim*.5).floor(),dim),false)
	else: _symbol(tray,"person",center)
	tray.draw_string(ThemeDB.fallback_font,box.position+Vector2(2,11),str(counts[kind]),HORIZONTAL_ALIGNMENT_RIGHT,box.size.x-7,9,GOLD)
