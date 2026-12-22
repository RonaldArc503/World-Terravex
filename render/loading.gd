extends CanvasLayer

# Draw between synchronous stages without advancing the world, animation
# clocks or the save timer. Avoid drawing a half-built valley behind the card.
var panel:=Node2D.new()
var previous:=false

func _ready():
	layer=100
	add_child(panel)
	hide()

func stage(text:String,progress:float):
	if not visible:
		previous=get_viewport().disable_3d
		get_viewport().disable_3d=true
		show()
	var canvas:=panel.get_canvas_item()
	var size:=get_viewport().get_visible_rect().size
	var pos:=(size*.5).floor()
	var font:=ThemeDB.fallback_font
	var gold:=Color("ffda83")
	RenderingServer.canvas_item_clear(canvas)
	RenderingServer.canvas_item_add_rect(canvas,Rect2(Vector2.ZERO,size),Color("142a29"))
	for i in 3:
		var point:=pos+Vector2((i-1)*13,-48+absi(i-1)*5)
		RenderingServer.canvas_item_add_rect(canvas,Rect2(point-Vector2(3,3),Vector2(6,6)),gold if i==1 else Color("8aceb1"))
	font.draw_string(canvas,pos+Vector2(-160,-11),"Cuenca del Ámbar",HORIZONTAL_ALIGNMENT_CENTER,320,21,gold)
	font.draw_string(canvas,pos+Vector2(-160,17),text,HORIZONTAL_ALIGNMENT_CENTER,320,13,Color("c8dfcd"))
	RenderingServer.canvas_item_add_rect(canvas,Rect2(pos+Vector2(-120,35),Vector2(240,4)),Color("385750"))
	RenderingServer.canvas_item_add_rect(canvas,Rect2(pos+Vector2(-120,35),Vector2(roundf(240.*progress),4)),gold)
	RenderingServer.force_draw()

func prepare_view():
	# Present the card before submitting the first full 3D frame.
	stage("Preparando la primera vista…",.98)
	get_viewport().disable_3d=false

func finish():
	if not visible: return
	hide()
	get_viewport().disable_3d=previous
