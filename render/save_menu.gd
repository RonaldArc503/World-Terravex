extends Control

signal command(action:String,a:String,b:String)
const Options=preload("res://world/world_options.gd")
var generation:=Options.normalize({})
var overrides:={}
var used_seeds:={}
var automatic_name:=""
const PANEL:=Vector2(606,348)
const BASE:=Color("152929")
const CARD:=Color("203735")
const LINE:=Color("48635a")
const TEXT:=Color("fff3d2")
const DIM:=Color("afc6b5")
const GOLD:=Color("ffda83")
const LEAF:=Color("bde286")
const DANGER:=Color("ff9e86")
const PAGE:=4
var font:=ThemeDB.fallback_font
var entries:Array
var chosen:=0
var active:String
var title:String
var seed_value:int
var mode:="list"
var kind:=""
var hits:={}
var origin:=Vector2.ZERO
var status:=""
var name_box:=LineEdit.new()
var seed_box:=LineEdit.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	for field in [name_box,seed_box]:
		add_child(field)
		field.add_theme_font_size_override("font_size",14)
		field.add_theme_color_override("font_color",TEXT)
		field.add_theme_color_override("caret_color",GOLD)
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("0d2021")
		style.set_border_width_all(1)
		style.border_color=LINE
		style.content_margin_left=9
		field.add_theme_stylebox_override("normal",style)
		var focused:=style.duplicate()
		focused.border_color=GOLD
		focused.bg_color=Color.TRANSPARENT
		field.add_theme_stylebox_override("focus",focused)
		field.size=Vector2(356,32)
		field.hide()
	name_box.max_length=24
	seed_box.max_length=11
	seed_box.text_changed.connect(_seed_changed)
	hide()

func _seed_changed(text:String):
	if not text.is_valid_int() or int(text)<-2147483648 or int(text)>2147483647: return
	var profile:=Options.landscape(int(text))
	for field in profile:
		if not overrides.has(field): generation[field]=profile[field]
	if name_box.text==automatic_name or name_box.text.is_empty():
		automatic_name="Valle "+text
		name_box.text=automatic_name
	report("")

func _roll():
	var value:=Options.fresh_seed(seed_value)
	while used_seeds.has(value): value=Options.fresh_seed(value)
	used_seeds[value]=true
	seed_box.text=str(value)
	_seed_changed(seed_box.text)

func open(worlds:Array,id:String,label:String,current_seed:int,_settings:Dictionary):
	entries=worlds
	active=id
	title=label
	seed_value=current_seed
	used_seeds.clear()
	for world in entries:
		for slot in ["manual","auto"]:
			if world[slot].has("seed"): used_seeds[world[slot].seed]=true
	chosen=0
	for i in entries.size():
		if entries[i].id==id: chosen=i
	show()
	_mode("list")

func _mode(next:String):
	mode=next
	hits.clear()
	status=""
	name_box.visible=mode in ["new","copy"]
	seed_box.visible=mode=="new"
	name_box.size=Vector2(232 if mode=="new" else 356,29)
	seed_box.size=Vector2(110,29)
	if name_box.visible:
		if mode=="new":
			overrides.clear()
			name_box.text=""
			_roll()
		else: name_box.text=("Copia de "+title).left(24)
		name_box.grab_focus()
		name_box.select_all()
	queue_redraw()

func report(msg:String):
	status=msg
	queue_redraw()

func _input(e:InputEvent):
	if not visible or not e is InputEventKey or not e.pressed: return
	if e.keycode in [KEY_ESCAPE,KEY_F9,KEY_F5,KEY_ENTER,KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		if e.echo: return
		match e.keycode:
			KEY_ESCAPE,KEY_F9: _act("back")
			KEY_F5:
				if mode=="list": _act("manual")
			_:
				if mode!="list": _act("confirm")
	elif mode=="list" and e.keycode==KEY_DELETE and not e.echo:
		get_viewport().set_input_as_handled()
		_act("delete")
	elif mode=="list" and e.keycode in [KEY_UP,KEY_DOWN]:
		get_viewport().set_input_as_handled()
		_select(chosen+(1 if e.keycode==KEY_DOWN else -1))

func _gui_input(e:InputEvent):
	if e is InputEventMouseMotion: queue_redraw()
	if not e is InputEventMouseButton or not e.pressed: return
	accept_event()
	if mode=="list" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		_select(chosen+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
	elif e.button_index==MOUSE_BUTTON_LEFT:
		for key in hits:
			if hits[key].has_point(e.position-origin):
				_act(key)
				return

func _select(i:int):
	chosen=clampi(i,0,entries.size()-1)
	report("")

func _act(key:String):
	match key:
		"back","back_form":
			if mode=="list": hide()
			else: _mode("list")
		"prev": _select(chosen-PAGE)
		"next": _select(chosen+PAGE)
		"manual": command.emit("manual","","")
		"roll": _roll()
		"delete":
			if entries[chosen].id==active: report("Para eliminar la partida activa, abre otra primero.")
			else: _mode("delete")
		"copy","new": _mode(key)
		"load_manual","load_auto":
			kind=key.trim_prefix("load_")
			_mode("load")
		"confirm":
			if mode=="delete":
				command.emit("delete",entries[chosen].id,"")
				return
			if mode=="load":
				command.emit("load",entries[chosen].id,kind)
				return
			var label:=name_box.text.strip_edges()
			var number:=seed_box.text.strip_edges()
			if label.is_empty():
				report("Escribe un nombre para identificar la partida.")
			elif mode=="new" and (not number.is_valid_int() or int(number)<-2147483648 or int(number)>2147483647):
				report("La semilla debe ser un entero entre -2147483648 y 2147483647.")
			else: command.emit(mode,label,number)
		_:
			if key.begins_with("row"): _select(int(key.substr(3)))
			elif key=="reset":
				overrides.clear()
				_seed_changed(seed_box.text)
			elif key.left(1) in ["+","-"]:
				var k:=key.substr(1)
				overrides[k]=true
				var field:Array=Options.FIELDS[k]
				generation[k]=clampi(generation[k]+(field[3] if key.left(1)=="+" else -field[3]),field[1],field[2])
				report("")

func _text(x:int,y:int,txt:String,color:=TEXT,points:=12,width:=-1,align:=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(font,Vector2(x,y),txt,align,width,points,color)

func _box(rect:Rect2,bg:Color,edge:=LINE):
	draw_rect(rect,bg)
	draw_rect(rect,edge,false,1.)

func _hot(key:String,r:Rect2) -> bool:
	hits[key]=r
	return r.has_point(get_local_mouse_position()-origin)

func _button(key:String,x:int,y:int,w:int,label:String,primary:=false):
	var r:=Rect2(x,y,w,30)
	var hot:=_hot(key,r)
	if key=="delete" or (mode=="delete" and key=="confirm"):
		_box(r,Color("783e36") if hot else Color("462f2b"),DANGER if hot else Color("a25e50"))
		_text(x,y+20,label,TEXT if hot else DANGER,12,w,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var bg:=GOLD if primary else CARD
	_box(r,bg.lightened(.15) if hot else bg,GOLD if primary or hot else LINE)
	_text(x,y+20,label,BASE if primary else TEXT,12,w,HORIZONTAL_ALIGNMENT_CENTER)

func _draw():
	if entries.is_empty(): return
	origin=((size-PANEL)*.5).floor()
	hits.clear()
	draw_rect(Rect2(Vector2.ZERO,size),Color("091318a8"))
	draw_set_transform(origin)
	draw_rect(Rect2(Vector2(3,5),PANEL),Color("090f14a8"))
	_box(Rect2(Vector2.ZERO,PANEL),BASE)
	draw_rect(Rect2(0,0,PANEL.x,2),GOLD)
	# Small tiered pines beside the title.
	for p in [Vector2(24,20),Vector2(34,15)]:
		for i in 3:
			draw_rect(Rect2(p+Vector2(-2-i*2,i*4),Vector2(4+i*4,4)),LEAF.darkened(i*.13))
		draw_rect(Rect2(p+Vector2(-1,12),Vector2(2,4)),GOLD)
	if mode=="new":
		_text(50,34,"Nueva partida",GOLD,20)
		_text(249,32,"Geografía y vida silvestre",DIM,12)
	else:
		_text(50,34,"Partidas",GOLD,20)
		_text(164,32,"En juego · "+title,DIM,12,321)
	_button("back",494,12,94,"Cerrar  F9" if mode=="list" else "Volver  Esc")
	draw_rect(Rect2(18,53,570,1),LINE)
	if mode=="list": _list()
	else: _form()
	if status: _text(18,331,status,GOLD,12,570,HORIZONTAL_ALIGNMENT_CENTER)

func _list():
	var world:Dictionary=entries[chosen]
	var page:=chosen/PAGE
	var pages:=ceili(float(entries.size())/PAGE)
	_text(18,75,"MUNDOS   %d / %d"%[page+1,pages],DIM,11)
	if page>0: _button("prev",156,56,34,"‹")
	if page+1<pages: _button("next",194,56,34,"›")
	_text(248,75,"GUARDADOS   /   "+world.name,GOLD,11,230)
	if world.id!=active: _button("delete",488,56,100,"Eliminar")
	else: _text(488,75,"En uso",LEAF,11,100,HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(page*PAGE,mini((page+1)*PAGE,entries.size())):
		var row:Dictionary=entries[i]
		var y:=89+i%PAGE*46
		var r:=Rect2(18,y,210,42)
		var hot:=_hot("row"+str(i),r)
		_box(r,Color("304d3e") if i==chosen or hot else CARD,GOLD if i==chosen else LINE)
		_text(28,y+17,row.name,TEXT,12,188)
		var detail:="Sin guardar" if row.latest=="" else "Semilla "+str(row[row.latest].seed)
		if row.id==active: detail="Activa · "+detail
		_text(28,y+33,detail,LEAF if row.id==active else DIM,10,190)
	for k in ["manual","auto"]:
		var data:Dictionary=world[k]
		var y:=89 if k=="manual" else 181
		_box(Rect2(248,y,340,88),CARD)
		_text(261,y+21,"Manual" if k=="manual" else "Automático",GOLD if k=="manual" else LEAF,14)
		if data.has("time"):
			if data.recovered: _text(389,y+21,"Respaldo",GOLD,11)
			var s:int=data.seconds
			_text(261,y+45,"%s   ·   %02d:%02d:%02d"%[data.date,s/3600,(s/60)%60,s%60],TEXT,11)
			_text(261,y+68,"%d habitantes   ·   %d edificios   ·   %d animales"%[data.people,data.huts,data.count],DIM,10)
			_button("load_"+k,498,y+28,78,"Cargar")
		else: _text(261,y+52,data.get("error","Sin guardado todavía"),DIM)
	_button("manual",18,283,210,"Guardar ahora   F5",true)
	_button("copy",248,283,162,"Guardar copia")
	_button("new",418,283,170,"Nueva partida")
	if not status: _text(18,331,"Selecciona una partida anterior para cargarla o eliminarla. La partida activa está protegida.",DIM,11,570,HORIZONTAL_ALIGNMENT_CENTER)

func _form():
	if mode=="delete":
		var world:Dictionary=entries[chosen]
		_text(56,103,"¿Eliminar esta partida?",DANGER,20)
		_text(56,141,world.name,TEXT,17,490)
		if world.latest!="":
			var slot:Dictionary=world[world.latest]
			_text(56,164,"Semilla %d   ·   %s   ·   %d habitantes"%[slot.seed,slot.date,slot.people],DIM,12)
		_text(56,205,"El guardado manual, el automático y sus respaldos irán a la papelera.",TEXT,13,500)
		_text(56,231,"Las demás partidas se conservarán.",LEAF,12)
		_button("back_form",125,279,142,"Cancelar")
		_button("confirm",278,279,203,"Eliminar partida")
		return
	elif mode=="load":
		var world:Dictionary=entries[chosen]
		_text(78,104,"Cargar guardado "+("manual" if kind=="manual" else "automático"),GOLD,19)
		_text(78,146,world.name,TEXT,16)
		_text(78,173,world[kind].date,DIM)
		if world.id==active:
			_text(78,213,"Perderás los cambios posteriores a este punto.",GOLD,14)
			_text(78,235,"Usa Guardar copia si quieres conservarlos en otro mundo.",DIM)
		else: _text(78,213,"Tu partida actual se guardará antes de cambiar de mundo.",LEAF)
	elif mode=="new":
		_world_form()
	else:
		_text(125,89,"Guardar como copia",GOLD,18)
		_text(125,121,"Nombre de la partida",TEXT)
		name_box.position=origin+Vector2(125,131)
		_text(125,199,"La copia se abrirá como partida independiente.",LEAF,13)
		_text(125,222,"El mundo original conservará su progreso.",DIM)
	_button("back_form",125,279,142,"Cancelar")
	_button("confirm",278,279,203,{"load":"Cargar","new":"Crear mundo","copy":"Crear copia"}[mode]+"   ↵",true)

func _world_form():
	_text(18,81,"Nombre",TEXT)
	name_box.position=origin+Vector2(78,62)
	_text(321,81,"Semilla",TEXT)
	seed_box.position=origin+Vector2(376,62)
	_button("roll",494,62,94,"Al azar")
	var fields:=[["size","rivers","lakes","fauna"],Options.REGIONS,["trees","resources","fertility"]]
	var colors:=[Color("bde286"),Color("89ba88"),Color("dba855"),Color("b09c95")]
	for col in 3:
		var x:=18+194*col
		_text(x,114,["MUNDO","RELIEVE · PESOS","ENTORNO"][col],GOLD,11)
		for row in fields[col].size():
			var key:String=fields[col][row]
			var spec:Array=Options.FIELDS[key]
			var y:int=122+28*row
			draw_rect(Rect2(x,y,182,25),CARD)
			if col==1: draw_rect(Rect2(x,y,3,25),colors[row])
			_text(x+7,y+17,spec[0],TEXT,11)
			for sign_text in ["-","+"]:
				var rect:=Rect2(x+(100 if sign_text=="-" else 157),y,25,25)
				var hot:=_hot(sign_text+key,rect)
				var limit:bool=generation[key]==spec[1 if sign_text=="-" else 2]
				_box(rect,LINE if hot and not limit else BASE,GOLD if hot and not limit else LINE)
				_text(int(rect.position.x),y+17,sign_text,LINE if limit else LEAF,15,25,HORIZONTAL_ALIGNMENT_CENTER)
			_text(x+125,y+17,str(generation[key])+("%" if col==2 else ""),TEXT,10,32,HORIZONTAL_ALIGNMENT_CENTER)
	_button("reset",406,206,182,"Restablecer valores")
	var proportions:=Options.shares(generation,Options.phase_for(int(seed_box.text)),.115)
	var start:=18.
	for i in 4:
		var w:=570.*proportions[i]
		draw_rect(Rect2(roundf(start),242,roundf(start+w)-roundf(start),4),colors[i])
		start+=w
	_text(18,264,"Relieve estimado",DIM,11)
	for i in 4:
		_text(144+i*112,264,["Llano","Suave","Colinas","Sierra"][i]+" %d %%"%roundi(proportions[i]*100.),colors[i],11)
	if not status: _text(18,331,"%d × %d m   ·   Empiezas sin humanos. Se guardará el mundo actual."%[generation.size,generation.size],DIM,11,570,HORIZONTAL_ALIGNMENT_CENTER)
