extends Control

# Actions share the same dispatcher as the optional keyboard shortcuts.
const Sim=preload("res://simulation/walkers.gd")
const CREATURES:=8
const GROUPS:=[
	["Mundo",67,[["Ecosistema",KEY_F2],["Seguir fauna",KEY_TAB],["Sembrar manzano",KEY_P],["Recoger fruta",KEY_F],["Talar o extraer",KEY_X],["Día o noche",KEY_N],["Ciclo solar",KEY_C],["Clima","weather"],["Prender fuego",KEY_F15],["Apagar incendio",KEY_F16]]],
	["Aldea",50,[["Centrar aldea",KEY_B],["Aldeas y rutas",KEY_V],["Seguir viaje",KEY_Y],["Habitantes",KEY_F4],["Familias",KEY_L],["Oficios",KEY_O],["Tecnología",KEY_I],["Cultura y religión",KEY_Z],["Puerto y navegación",KEY_0],["Barrios y defensa",KEY_8],["Caminos y murallas",KEY_BRACKETLEFT],["Molino, establo y mansión",KEY_COMMA],["Cultivos",KEY_J],["Viviendas",KEY_U]]],
	["Reinos",55,[["Gobierno",KEY_K],["Casas y población","houses"],["Guerras","wars"],["Diplomacia","relations"],["Ejército",KEY_BRACKETRIGHT],["Mostrar territorios","land"],["Mostrar fronteras","lines"],["Mostrar nombres de reinos y aldeas","names"],["Mostrar información territorial","info"],["Mostrar alianzas","allies"],["Mostrar enemigos","enemies"],["Mostrar guerras activas","wars_map"],["Mostrar regiones disputadas","disputed"],["Ver ejércitos","columns"],["Anales del mundo","journal"],["Ejemplo de guerra civil",KEY_F14]]],["Atlas",40,KEY_M],
	["Vista",44,[["Mundo completo",KEY_HOME],["Margen exterior","margin"],["Volver al río",KEY_H],["Soltar selección",KEY_ESCAPE],["Despejar copas",KEY_T],["Pantalla completa",KEY_F11],["Sonido","sound"],["Rendimiento",KEY_F3],["Ayuda",KEY_F1]]],
	["Partida",57,[["Guardar ahora",KEY_F5],["Cargar, copiar o crear",KEY_F9],["Nueva semilla",KEY_R],["Ejemplo de aldeas",KEY_F8],["Ejemplo de reinos",KEY_F7],["Ejemplo de guerra",KEY_F6],["Ejemplo de tecnología",KEY_F10],["Ejemplo de culturas",KEY_F12],["Ejemplo de navegación",KEY_9],["Ejemplo de barrios",KEY_7],["Ejemplo de molino",KEY_PERIOD],["Batalla de arqueros",KEY_MINUS],["Asedio de la muralla",KEY_EQUAL],["Ejemplo territorial",KEY_BACKSLASH],["Dos guerras",KEY_F13]]],
	["",30,KEY_SPACE],["",32,KEY_G],["Criaturas",81,[]],["Río",39,KEY_0]
]
const GLYPHS:=[
	[8,28,62,28,62,127,8],[8,28,62,127,54,54,54],[8,73,107,127,62,0,62],
	[102,89,89,89,89,89,38],[0,28,54,107,54,28,0],[127,93,93,65,127,99,127],
	[54,54,54,54,54,54,54],[32,48,56,60,56,48,32],[34,85,85,8,28,62,54],[8,12,14,47,127,62,85]]
const GOLD:=Color("ffda83")
const INK:=Color("101d20")
const BASE:=Color("162c2bfa")
const ACTIVE:=Color("42604c")
const TEXT:=Color("fff4d5")
const DIM:=Color("adccba")
const CLIMATE:=["weather_auto","weather_clear","weather_rain","weather_storm","weather_last"]
var opened:=-1
var headers:Array[Rect2]=[]
var items:Dictionary={}
var paused:=false
var speed:=1
var weather_state:=-1
var audio_panel:=preload("res://render/audio_panel.gd").new()

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var x:=9
	headers.resize(GROUPS.size())
	for i in [0,CREATURES,1,9,2,3,4,5,6,7]:
		headers[i]=Rect2(x,8,GROUPS[i][1],26)
		x+=GROUPS[i][1]

func refresh(stopped:bool,rate:int):
	var state:=-1
	if opened==0:
		var w=get_parent().sim.weather
		state=w.sky*2+int(w.strikes>0)
	if paused==stopped and speed==rate and state==weather_state: return
	weather_state=state
	paused=stopped
	speed=rate
	queue_redraw()

func close():
	audio_panel.opened=false
	audio_panel.dragging=-1
	opened=-1
	items.clear()
	queue_redraw()

func handle(event:InputEvent) -> bool:
	if audio_panel.handle(self,event): return true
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
			get_parent().soundscape.ui()
			var previous:=opened
			close()
			if GROUPS[i][2] is Array:
				if i!=previous:
					opened=i
					var start:=Vector2(minf(headers[i].position.x,330),38)
					if i==CREATURES:
						for kind in Sim.SPECIES.size()+1:
							items[kind]=Rect2(start,Vector2(164,31))
							start.y+=31
					for entry in GROUPS[i][2]:
						items[entry[1]]=Rect2(start,Vector2(236 if i in [1,2] else 174,24))
						start.y+=24
			else: get_parent().command(GROUPS[i][2])
			return true
		for code in items.keys():
			if items[code].has_point(event.position):
				if code is String and code=="weather":
					var pos:Vector2=items[code].position+Vector2(178,-12)
					var hide:=items.has(CLIMATE[0])
					for key in CLIMATE:
						if hide: items.erase(key)
						else: items[key]=Rect2(pos,Vector2(159,24))
						pos.y+=24
					queue_redraw()
					return true
				var creature:=opened==CREATURES
				close()
				if creature: get_parent().choose_creature(code)
				elif code is String and code in CLIMATE: get_parent().select_weather(CLIMATE.find(code))
				elif code is String and code=="sound":
					audio_panel.opened=true
					get_parent().soundscape.ui()
				elif code is String and code=="margin": get_parent().cycle_margin()
				elif code is String: get_parent().toggle_politics(code)
				else: get_parent().command(code)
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
		if box.has_point(mouse) or opened==i or (i==CREATURES and get_parent().guide.creature>=0): draw_rect(box,ACTIVE)
		if i>0: draw_rect(Rect2(pt+Vector2(0,5),Vector2(1,16)),Color("47604f"))
		if i==7:
			_label(pt+Vector2(7,17),"×%d"%speed,GOLD,12)
			continue
		var glyph:Array=GLYPHS[7 if i==6 and paused else i]
		var color:=GOLD if i in [1,2,5] else Color("94dfbd")
		var icon:=i in [0,9,6,CREATURES]
		if icon:
			for y in 7:
				for x in 7:
					if glyph[y]&(64>>x): draw_rect(Rect2(pt+Vector2(5+2*x,6+2*y),Vector2(2,2)),color)
		_label(pt+Vector2(21 if icon else 7,17),GROUPS[i][0],TEXT)
		if GROUPS[i][2] is Array:
			draw_rect(Rect2(box.end-Vector2(10,14),Vector2(5,1)),DIM)
			draw_rect(Rect2(box.end-Vector2(9,13),Vector2(3,1)),DIM)
			draw_rect(Rect2(box.end-Vector2(8,12),Vector2(1,1)),DIM)
	if audio_panel.opened:
		audio_panel.draw(self,mouse)
		return
	if opened<0: return
	if opened==CREATURES:
		_draw_creatures(mouse)
		return
	for entry in GROUPS[opened][2]:
		var box:Rect2=items[entry[1]]
		draw_rect(box.grow(2),INK)
		draw_rect(box,ACTIVE if box.has_point(mouse) else BASE)
		_label(box.position+Vector2(9,16),entry[0],TEXT)
		if entry[1] is String and entry[1]=="weather":
			var w=get_parent().sim.weather
			var state:String=w.NAMES[w.sky]+"  ›"
			draw_string(ThemeDB.fallback_font,box.position+Vector2(64,16),state,HORIZONTAL_ALIGNMENT_RIGHT,100,11,GOLD)
			continue
		if entry[1] is String and entry[1]=="margin":
			var nav=get_parent().navigation
			_label(box.position+Vector2(123,16),"%d %% ›"%nav.MARGINS[nav.margin],GOLD)
			continue
		if entry[1] is String and entry[1] in ["wars","relations","houses","sound"]: continue
		if entry[1] is String:
			var p:=box.end-Vector2(22,18)
			draw_rect(Rect2(p-Vector2.ONE,Vector2(14,14)),INK)
			var on:bool=get_parent().political_option(entry[1])
			draw_rect(Rect2(p,Vector2(12,12)),GOLD if on else DIM,false,1.)
			if on:
				draw_polyline(PackedVector2Array([p+Vector2(2,6),p+Vector2(5,9),p+Vector2(10,3)]),GOLD,2.)
			continue
		_label(box.position+Vector2(box.size.x-30,16),{KEY_HOME:"Inicio",KEY_BRACKETRIGHT:"]",KEY_COMMA:",",KEY_PERIOD:".",KEY_MINUS:"-",KEY_BRACKETLEFT:"[",KEY_EQUAL:"=",KEY_BACKSLASH:"\\"}.get(entry[1],OS.get_keycode_string(entry[1]).left(4)),GOLD,10)

	if items.has(CLIMATE[0]):
		var w=get_parent().sim.weather
		for i in CLIMATE.size():
			var box:Rect2=items[CLIMATE[i]]
			var enabled:bool=i!=4 or w.strikes>0
			draw_rect(box.grow(2),INK)
			draw_rect(box,ACTIVE if box.has_point(mouse) and enabled else BASE)
			var title:String=w.NAMES[i] if i<4 else "Ir al último rayo"
			_label(box.position+Vector2(10,16),title,TEXT if enabled else DIM)
			if w.mode==i:
				var p:=box.end-Vector2(20,12)
				draw_polyline(PackedVector2Array([p+Vector2(-4,0),p+Vector2(-1,3),p+Vector2(5,-4)]),GOLD,2.)
			if i==4: draw_line(box.position,box.position+Vector2(box.size.x,0),DIM)

func _draw_creatures(mouse:Vector2):
	var game=get_parent()
	var counts:=PackedInt32Array()
	counts.resize(Sim.SPECIES.size()+1)
	for a in game.sim.animals:
		if a.action!=Sim.ABSENT: counts[a.kind]+=1
	counts[Sim.HUMAN]=game.sim.routes.total()
	for kind in items:
		var box:Rect2=items[kind]
		var pt:=box.position
		draw_rect(box.grow(2),INK)
		draw_rect(box,ACTIVE if box.has_point(mouse) or game.guide.creature==kind else BASE)
		var sprite:Texture2D
		if kind==Sim.HUMAN:
			if game.has_camp(): sprite=game.camp.art.portrait(game.sim.town.people[0])
		else: sprite=game.forest.fauna[kind].mesh.material.get_shader_parameter("atlas")
		if sprite:
			var w:=roundf(26*sprite.get_size().aspect())
			draw_texture_rect(sprite,Rect2(pt+Vector2(roundf(22-w/2),2),Vector2(w,26)),false)
		_label(pt+Vector2(46,20),"Humano" if kind==Sim.HUMAN else Sim.SPECIES[kind],TEXT,12)
		draw_string(ThemeDB.fallback_font,pt+Vector2(125,20),str(counts[kind]),HORIZONTAL_ALIGNMENT_RIGHT,30,10,GOLD)
