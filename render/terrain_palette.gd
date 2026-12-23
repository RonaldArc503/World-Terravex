extends RefCounted

const Editor=preload("res://render/terrain_editor.gd")
const Catalog=preload("res://render/tool_catalog.gd")
const MODES:=[
	["Pincel","free","stroke","Pincel libre · Mantén pulsado para dibujar"],
	["Contorno","outline","outline","Contorno · Vuelve al inicio y suelta para rellenar"],
	["Relleno","fill","fill","Relleno · Transforma una zona conectada en un clic"]
]
const FORMS:=[
	["Círculo","round","round","Pincel circular"],
	["Cuadrado","square","square","Pincel cuadrado"],
	["Irregular","wild","wild","Pincel irregular para costas naturales"],
	["Suave","soft","soft","Pincel de bordes suaves"]
]
const ACTIONS:=[
	["Deshacer","undo","undo","Deshacer el último trazo de terreno · Ctrl+Z"],
	["Rehacer","redo","redo","Rehacer el último trazo · Ctrl+Y"],
	["Océano nuevo","ocean","ocean","Empezar un mundo de agua sin habitantes"]
]
const DESCRIPTIONS:={
	"size":"Radio en casillas · Arrastra la barra o usa Ctrl + rueda",
	"strength":"Intensidad · Arrastra la barra o usa Mayús + rueda",
	"confirm":"Crear una partida nueva con un océano vacío",
	"back":"Volver a las herramientas",
	"edit":"Volver a Edición del mundo",
	"stop":"Desactivar herramienta · Esc"
}
const COMPACT:=Rect2(309,6,438,32)
const FONT_SIZE:=10
var compact:={
	"edit":Rect2(312,9,332,26),
	"undo":Rect2(644,9,33,26),
	"redo":Rect2(677,9,33,26),
	"stop":Rect2(710,9,33,26)
}
var confirming:=false
var sliding:=""
var panel_width:=628

func reset():
	confirming=false
	sliding=""

func layout(bar):
	var items:Dictionary=bar.items
	var columns:=5
	var stride:=61
	var x:=13+columns*stride+6
	var w:=panel_width-5-x+8
	bar.panel=Rect2(8,43,panel_width,153)
	bar.row_end=bar._room()
	var tabs:Array=Catalog.WORLD.keys()
	for i in tabs.size():
		var edge:=13+i*(panel_width-10)/tabs.size()
		bar.tabs[tabs[i]]=Rect2(edge,47,13+(i+1)*(panel_width-10)/tabs.size()-edge,21)
	if confirming:
		items.back=Rect2(173,143,135,29)
		items.confirm=Rect2(313,143,151,29)
		return
	for i in Catalog.TERRAIN.size():
		items[Catalog.TERRAIN[i][1]]=Rect2(13+(i%5)*stride,72+(i/5)*47,stride,45)
	for i in 3:
		items[ACTIONS[i][1]]=Rect2(13+[0,92,184][i],166,[92,92,121][i],25)
		items[MODES[i][1]]=Rect2(x+i*w/3,72,(i+1)*w/3-i*w/3,26)
	for i in 4:
		items[FORMS[i][1]]=Rect2(x+i*w/4,100,(i+1)*w/4-i*w/4,24)
	for i in 2:
		items[["size","strength"][i]]=Rect2(x,128+32*i,w,30)

func _index(group:Array,code:String) -> int:
	for i in group.size():
		if group[i][1]==code: return i
	return -1

func description(code:String) -> String:
	for group in [Catalog.TERRAIN,MODES,FORMS,ACTIONS]:
		var i:=_index(group,code)
		if i>=0: return group[i][3]
	return DESCRIPTIONS.get(code,"")

func _show_tab(bar):
	if bar.opened!=bar.WORLD: bar._open(bar.WORLD)
	bar.section=Catalog.EDIT
	bar.entries=Catalog.TERRAIN
	bar.offset=0
	bar._layout()

func _track(box:Rect2) -> Rect2:
	return Rect2(box.position+Vector2(77,6),Vector2(box.size.x-126,18))

func move_slider(bar,pos:Vector2):
	var editor:Editor=bar.get_parent().editor
	var track:=_track(bar.items[sliding])
	var t:=clampf((pos.x-track.position.x)/track.size.x,0.,1.)
	if sliding=="size": editor.radius=roundi(t*Editor.MAX_RADIUS)
	else: editor.intensity=clampf(snappedf(t,.05),.05,1.)
	editor.invalidate(bar.get_parent())

func choose(bar,code:String,pos:Vector2):
	var game=bar.get_parent()
	var editor:Editor=game.editor
	var i:=_index(Catalog.TERRAIN,code)
	if editor.busy() and code not in ["stop","edit"]:
		game.guide.notify("Terminando el trazo anterior")
		return
	if i>=0:
		var id:int=Catalog.EDIT_IDS[i]
		if editor.tool==id: editor.cancel(game)
		else: editor.select(game,id)
	elif code=="edit": _show_tab(bar)
	elif code=="stop":
		editor.cancel(game)
		bar.close()
	elif code in ["undo","redo"]: editor.history(game,code=="redo")
	elif code=="ocean" or code=="back":
		confirming=code=="ocean"
		bar._layout()
	elif code=="confirm":
		confirming=false
		bar._layout()
		game.new_ocean()
		return
	elif code in ["size","strength"]:
		if code=="size" and editor.mode!=Editor.FREE: return
		sliding=code
		move_slider(bar,pos)
	elif _index(MODES,code)>=0:
		editor.mode=_index(MODES,code)
		editor.invalidate(game)
	elif _index(FORMS,code)>=0:
		editor.mode=Editor.FREE
		editor.shape=_index(FORMS,code)
		editor.invalidate(game)
	bar.targeting=editor.active() and not confirming
	bar.queue_redraw()
	bar.tray.queue_redraw()
	bar._hover(pos)

func disabled(game,code:String) -> bool:
	if code=="undo": return game.sim.map.edits.undo_stack.is_empty() or game.editor.busy()
	if code=="redo": return game.sim.map.edits.redo_stack.is_empty() or game.editor.busy()
	return code=="size" and game.editor.mode!=Editor.FREE

func _text(c,at:Vector2,s:String,color:Color,w:float,px:=FONT_SIZE,alignment:=HORIZONTAL_ALIGNMENT_LEFT):
	c.draw_string(ThemeDB.fallback_font,at,s,alignment,w,px,color)

func _small_button(bar,c,box:Rect2,entry:Array,on:bool,action:=false):
	var muted:=disabled(bar.get_parent(),entry[1])
	bar._button(c,box,on)
	var shade:Color=bar.GOLD if on else bar.TEXT
	var pad:=32 if action else 24
	if muted:
		c.draw_rect(box.grow(-1),Color("162c2b92"))
		shade=bar.EDGE
	bar._symbol(c,entry[2],Vector2(box.position.x+pad*.5,box.get_center().y),bar.GOLD if on else bar.DIM)
	_text(c,box.position+Vector2(pad,box.size.y/2+4),entry[0],shade,box.size.x-pad-1)
	if muted: c.draw_rect(box.grow(-1),Color("162c2b77"))

func _slider(bar,c,box:Rect2,title:String,s:String,t:float,muted:bool):
	var line:=_track(box)
	var middle:float=roundf(box.get_center().y)
	var text:Color=bar.EDGE if muted else bar.DIM
	var tint:Color=bar.RIM if muted else bar.GOLD
	c.draw_rect(box.grow(-1),bar.FACE)
	_text(c,Vector2(box.position.x+7,middle+4),title,text,69)
	c.draw_rect(Rect2(line.position.x-1,middle-3,line.size.x+2,7),bar.INK)
	var end:=roundf(t*line.size.x)
	c.draw_rect(Rect2(line.position.x,middle-2,end,5),bar.EDGE if muted else Color("669b73"))
	c.draw_rect(Rect2(line.position.x+end-4,middle-7,9,15),bar.INK)
	c.draw_rect(Rect2(line.position.x+end-3,middle-6,7,13),tint)
	_text(c,Vector2(line.end.x+5,middle+4),s,tint,38,11,HORIZONTAL_ALIGNMENT_CENTER)

func draw(bar):
	var game=bar.get_parent()
	var editor:Editor=game.editor
	var c:Control=bar.tray
	if confirming:
		bar._symbol(c,"ocean",Vector2(322,86))
		_text(c,Vector2(8,115),"¿Crear un océano vacío?",bar.GOLD,panel_width,13,HORIZONTAL_ALIGNMENT_CENTER)
		_text(c,Vector2(8,132),"Empezarás en una partida nueva sin tierra, animales ni aldeas.",bar.TEXT,panel_width,11,HORIZONTAL_ALIGNMENT_CENTER)
		for key in ["back","confirm"]:
			var box:Rect2=bar.items[key]
			bar._button(c,box,key=="confirm")
			_text(c,box.position+Vector2(0,19),"Crear océano" if key=="confirm" else "Cancelar",bar.TEXT,box.size.x,11,HORIZONTAL_ALIGNMENT_CENTER)
		return
	for i in Catalog.TERRAIN.size():
		var entry:Array=Catalog.TERRAIN[i]
		var box:Rect2=bar.items[entry[1]]
		var on:bool=editor.tool==Catalog.EDIT_IDS[i]
		bar._button(c,box,on)
		bar._symbol(c,entry[2],Vector2(box.get_center().x,box.position.y+15))
		bar._caption(box,entry[0],bar.GOLD if on else bar.TEXT,FONT_SIZE)
	for entry in ACTIONS: _small_button(bar,c,bar.items[entry[1]],entry,false,true)
	for i in MODES.size():
		var entry:Array=MODES[i]
		_small_button(bar,c,bar.items[entry[1]],entry,editor.mode==i)
	for i in FORMS.size():
		var entry:Array=FORMS[i]
		_small_button(bar,c,bar.items[entry[1]],entry,editor.mode==Editor.FREE and editor.shape==i)
	_slider(bar,c,bar.items.size,"Radio",str(editor.radius),float(editor.radius)/Editor.MAX_RADIUS,editor.mode!=Editor.FREE)
	_slider(bar,c,bar.items.strength,"Intensidad","%d %%"%roundi(editor.intensity*100.),editor.intensity,false)

func draw_compact(bar):
	var game=bar.get_parent()
	var editor:Editor=game.editor
	var entry:Array=Catalog.TERRAIN[Catalog.EDIT_IDS.find(editor.tool)]
	bar._frame(bar,COMPACT)
	for key in compact:
		var box:Rect2=compact[key]
		bar._button(bar,box,false)
		if key=="edit":
			bar._symbol(bar,entry[2],box.position+Vector2(16,13))
			var note:String=MODES[editor.mode][0]
			if editor.measuring(): note="Midiendo la zona…"
			elif editor.busy(): note="Aplicando · %d pendientes"%editor.pending()
			elif editor.rejected!="": note=editor.rejected
			elif editor.mode==Editor.FREE: note="%s · Radio %d · %d %%"%[FORMS[editor.shape][0],editor.radius,roundi(editor.intensity*100)]
			elif editor.mode==Editor.OUTLINE: note="Suelta para rellenar" if editor.closed else "Une los extremos y suelta"
			elif editor.mode==Editor.FILL: note="Rellenar · %d casillas"%editor.preview.size()
			_text(bar,box.position+Vector2(33,17),entry[0],bar.GOLD,69,11)
			_text(bar,box.position+Vector2(104,17),note,bar.TEXT,226,10)
		else:
			bar._symbol(bar,"cross" if key=="stop" else key,box.get_center())
			if disabled(game,key): bar.draw_rect(box.grow(-1),Color("162c2b99"))
