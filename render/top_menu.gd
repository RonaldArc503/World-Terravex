extends Control

# Actions share the same dispatcher as the optional keyboard shortcuts.
const GROUPS:=[
	["Mundo",78,[["Ecosistema",KEY_F2],["Seguir fauna",KEY_TAB],["Sembrar manzano",KEY_P],["Recoger fruta",KEY_F],["Talar o extraer",KEY_X],["Día o noche",KEY_N],["Ciclo solar",KEY_C]]],
	["Aldea",73,[["Centrar aldea",KEY_B],["Aldeas y rutas",KEY_V],["Seguir viaje",KEY_Y],["Habitantes",KEY_F4],["Familias",KEY_L],["Oficios",KEY_O],["Cultivos",KEY_J],["Viviendas",KEY_U]]],
	["Reinos",69,KEY_K],["Atlas",60,KEY_M],
	["Vista",67,[["Volver al río",KEY_H],["Soltar selección",KEY_ESCAPE],["Despejar copas",KEY_T],["Pantalla completa",KEY_F11],["Rendimiento",KEY_F3],["Ayuda",KEY_F1]]],
	["Partida",81,[["Guardar ahora",KEY_F5],["Cargar, copiar o crear",KEY_F9],["Nueva semilla",KEY_R],["Ejemplo de aldeas",KEY_F8],["Ejemplo de reinos",KEY_F7]]],
	["",32,KEY_SPACE],["",35,KEY_G]
]
const GLYPHS:=[
	[8,28,62,28,62,127,8],[8,28,62,127,54,54,54],[8,73,107,127,62,0,62],
	[102,89,89,89,89,89,38],[0,28,54,107,54,28,0],[127,93,93,65,127,99,127],
	[54,54,54,54,54,54,54],[32,48,56,60,56,48,32]]
const GOLD:=Color("ffda83")
const INK:=Color("101d20")
const BASE:=Color("162c2bfa")
const ACTIVE:=Color("42604c")
const TEXT:=Color("fff4d5")
const DIM:=Color("adccba")
var opened:=-1
var headers:Array[Rect2]=[]
var items:Dictionary={}
var paused:=false
var speed:=1

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var x:=9
	for group in GROUPS:
		headers.append(Rect2(x,8,group[1],26))
		x+=group[1]

func refresh(stopped:bool,rate:int):
	if paused==stopped and speed==rate: return
	paused=stopped
	speed=rate
	queue_redraw()

func close():
	opened=-1
	items.clear()
	queue_redraw()

func handle(event:InputEvent) -> bool:
	if event is InputEventKey and event.pressed and opened>=0:
		close()
		return event.keycode==KEY_ESCAPE
	if event is InputEventMouseMotion:
		if event.position.y<40 or opened>=0 or event.position.y-event.relative.y<40: queue_redraw()
		return false
	if not event is InputEventMouseButton or not event.pressed: return false
	if event.button_index==MOUSE_BUTTON_LEFT:
		for i in headers.size():
			if not headers[i].has_point(event.position): continue
			var previous:=opened
			close()
			if GROUPS[i][2] is Array:
				if i!=previous:
					opened=i
					var start:=Vector2(minf(headers[i].position.x,330),38)
					for entry in GROUPS[i][2]:
						items[entry[1]]=Rect2(start,Vector2(174,24))
						start.y+=24
			else: get_parent().command(GROUPS[i][2])
			return true
		for code in items:
			if items[code].has_point(event.position):
				close()
				get_parent().command(code)
				return true
	if opened<0: return false
	close()
	return true

func _label(at:Vector2,label:String,tint:Color,points:=11):
	draw_string(ThemeDB.fallback_font,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,points,tint)

func _draw():
	var mouse:=get_local_mouse_position()
	draw_rect(Rect2(7,6,499,30),INK)
	draw_rect(Rect2(8,7,497,28),BASE)
	draw_rect(Rect2(8,7,497,1),Color("92a577"))
	for i in headers.size():
		var box:=headers[i]
		var pt:=box.position
		if box.has_point(mouse) or opened==i: draw_rect(box,ACTIVE)
		if i>0: draw_rect(Rect2(pt+Vector2(0,5),Vector2(1,16)),Color("47604f"))
		if i==7:
			_label(pt+Vector2(7,17),"×%d"%speed,GOLD,12)
			continue
		var glyph:Array=GLYPHS[7 if i==6 and paused else i]
		var color:=GOLD if i in [1,2,5] else Color("94dfbd")
		for y in 7:
			for x in 7:
				if glyph[y]&(64>>x): draw_rect(Rect2(pt+Vector2(8+2*x,6+2*y),Vector2(2,2)),color)
		_label(pt+Vector2(26,17),GROUPS[i][0],TEXT)
		if GROUPS[i][2] is Array:
			draw_rect(Rect2(box.end-Vector2(10,14),Vector2(5,1)),DIM)
			draw_rect(Rect2(box.end-Vector2(9,13),Vector2(3,1)),DIM)
			draw_rect(Rect2(box.end-Vector2(8,12),Vector2(1,1)),DIM)
	if opened<0: return
	for entry in GROUPS[opened][2]:
		var box:Rect2=items[entry[1]]
		draw_rect(box.grow(2),INK)
		draw_rect(box,ACTIVE if box.has_point(mouse) else BASE)
		_label(box.position+Vector2(9,16),entry[0],TEXT)
		_label(box.position+Vector2(144,16),OS.get_keycode_string(entry[1]).left(4),GOLD,10)
