extends RefCounted

# Leave the configuration tabs accessible above the mixer.
const BOX:=Rect2(225,129,278,284)
const CLOSE:=Rect2(474,BOX.position.y+7,22,21)
const MUTE:=Rect2(236,BOX.position.y+239,123,28)
const RESET:=Rect2(368,BOX.position.y+239,123,28)
const LABELS:=["General","Ambiente","Oficios","Fauna","Combate","Música","Interfaz"]
var opened:=false
var dragging:=-1

func bar(i:int) -> Rect2:
	return Rect2(326,BOX.position.y+45+i*28,119,6)

func close(menu):
	if not opened: return
	if dragging>=0: menu.get_parent().soundscape.save_settings()
	dragging=-1
	opened=false
	menu.queue_redraw()
	menu.tray.queue_redraw()

func _slide(menu,mix,x:float):
	var rect:=bar(dragging)
	mix.levels[dragging]=clampi(roundi((x-rect.position.x)*100./rect.size.x),0,100)
	mix.apply_levels()
	menu.queue_redraw()

func handle(menu,event:InputEvent) -> bool:
	if not opened: return false
	var mix=menu.get_parent().soundscape
	if event is InputEventKey and event.pressed: return true
	if event is InputEventMouseMotion:
		if dragging>=0: _slide(menu,mix,event.position.x)
		else: menu.queue_redraw()
		return dragging>=0
	if not event is InputEventMouseButton: return false
	if dragging<0 and not BOX.grow(2).has_point(event.position): return false
	if event.button_index!=MOUSE_BUTTON_LEFT: return true
	if not event.pressed:
		if dragging>=0:
			dragging=-1
			mix.save_settings()
			mix.ui()
		return true
	var p:Vector2=event.position
	if CLOSE.has_point(p):
		close(menu)
	elif MUTE.has_point(p) or RESET.has_point(p):
		if MUTE.has_point(p): mix.muted=not mix.muted
		else:
			mix.levels=mix.DEFAULTS.duplicate()
			mix.muted=false
		mix.apply_levels()
		mix.save_settings()
		mix.ui()
		menu.queue_redraw()
	else:
		for i in LABELS.size():
			if bar(i).grow(8).has_point(p):
				dragging=i
				_slide(menu,mix,p.x)
				break
	return true

func draw(menu,mouse:Vector2):
	var mix=menu.get_parent().soundscape
	menu.draw_rect(BOX.grow(2),menu.INK)
	menu.draw_rect(BOX,menu.BASE)
	menu.draw_rect(Rect2(BOX.position,Vector2(BOX.size.x,2)),menu.GOLD)
	menu._label(BOX.position+Vector2(12,22),"Sonido",menu.GOLD,14)
	menu._label(BOX.position+Vector2(79,21),"Silenciado" if mix.muted else "Volumen del juego",menu.DIM)
	for i in LABELS.size():
		var rect:=bar(i)
		var y:=rect.position.y
		var tone:Color=menu.GOLD if i==0 else Color("94dfbd")
		if mix.muted or not mix.levels[i]: tone=menu.DIM
		if dragging==i or rect.grow(8).has_point(mouse):
			menu.draw_rect(Rect2(231,y-8,265,22),menu.ACTIVE)
		menu._label(Vector2(237,y+7),LABELS[i],menu.TEXT)
		menu.draw_rect(rect,menu.INK)
		rect.size.x=roundf(rect.size.x*mix.levels[i]*.01)
		menu.draw_rect(rect,tone)
		menu.draw_rect(Rect2(rect.end-Vector2(2,9),Vector2(5,12)),menu.TEXT)
		menu.draw_string(ThemeDB.fallback_font,Vector2(450,y+7),str(mix.levels[i])+" %",HORIZONTAL_ALIGNMENT_RIGHT,41,11,tone)
	var captions:=["×","Activar sonido" if mix.muted else "Silenciar","Restablecer"]
	for i in 3:
		var b:Rect2=[CLOSE,MUTE,RESET][i]
		menu.draw_rect(b,menu.ACTIVE if b.has_point(mouse) else Color("2a4842"))
		menu.draw_string(ThemeDB.fallback_font,b.position+Vector2(0,b.size.y*.5+4),captions[i],HORIZONTAL_ALIGNMENT_CENTER,b.size.x,11,menu.TEXT)
