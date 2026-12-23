extends Control

# One pixel per simulation cell. Static layers live as long as the valley.
const Basin=preload("res://world/basin.gd")
const Town=preload("res://simulation/settlement.gd")
const Sim=preload("res://simulation/walkers.gd")
const LABELS:=["Elevación","Geografía","Humedad","Temperatura","Fertilidad","Densidad forestal","Pendiente","Recursos naturales","Territorios"]
const LEGENDS:=["Tierras bajas · Mesetas · Cumbres","Llanura · Suave · Colina · Sierra","Seco · Templado · Húmedo","Frío · Templado · Cálido","Pobre · Media · Fértil","Claro · Arboleda · Bosque","Llano · Inclinado · Escarpado","Piedra · Madera · Fruta","Fronteras · Gris sin reclamar"]
const PALETTES:=[
	[Color("477956"),Color("cdaa63"),Color("f5eddb")],
	[Color("a8d476"),Color("539965"),Color("d6a054"),Color("a37f78")],
	[Color("bd8454"),Color("b6c977"),Color("398b98")],
	[Color("689dbe"),Color("edd491"),Color("bb5f45")],
	[Color("855548"),Color("d2bc6d"),Color("3da051")],
	[Color("cfdc8b"),Color("4c9b53"),Color("17463e")],
	[Color("8ec878"),Color("dec25e"),Color("aa5145")],
	[Color("e1dcce"),Color("91bc60"),Color("fb9248")],
	Sim.Routes.Realms.COLORS
]
const GOLD:=Color("ffda83")
const DIM:=Color("b1c7b9")
const TEXT:=Color("fff3d2")
const RECT:=Rect2(18,18,352,352)
const WATER:=Color("315e88")
const Territory=preload("res://world/territory.gd")
const FRAME_US:=4000
var source:=0
var crater_count:=0
var geography_revision:=-1
var palette:=preload("res://render/alliance_palette.gd").new()
var images:Dictionary[int,Image]={}
var blocks:Array[Rect2i]=[]
var cursor:=0
var image:Image
var model:Sim
var layers:Dictionary={}
var origin:=Vector2.ZERO
var selected:=1
var pointer:=Vector2(-1,-1)
var eye:=Vector2i.ZERO
var inhabited_crowns:=PackedByteArray()
var inhabited_villages:=PackedByteArray()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	hide()

func open(sim:Sim,focus:Vector3,allies:=false,seat:=-1,foes:=false):
	if source!=sim.get_instance_id() or crater_count!=sim.map.craters.centers.size() or geography_revision!=sim.map.edits.revision:
		reset()
		source=sim.get_instance_id()
		crater_count=sim.map.craters.centers.size()
		geography_revision=sim.map.edits.revision
	model=sim
	var crowns:=PackedByteArray()
	var villages:=PackedByteArray()
	for id in sim.routes.realms.seats.size():
		crowns.append(int(sim.routes.inhabited(id,true)))
		villages.append(int(sim.routes.inhabited(id)))
	if palette.sync(sim.routes,allies,seat,foes) or crowns!=inhabited_crowns or villages!=inhabited_villages:
		inhabited_crowns=crowns
		inhabited_villages=villages
		layers.erase(8)
		images.erase(8)
	eye=Vector2i(roundi(focus.x),roundi(focus.z))
	pointer=Vector2(-1,-1)
	show()
	_layer(selected)

func close():
	hide()
	model=null
	blocks.clear()
	image=null

func reset():
	close()
	layers.clear()
	palette=preload("res://render/alliance_palette.gd").new()
	images.clear()
	source=0

func _changes() -> Dictionary:
	if selected==7: return model.eco.atlas_dirty
	if selected==8: return model.routes.territory.atlas_dirty
	return {}

func _layer(k:int):
	selected=posmod(k,LABELS.size())
	queue_redraw()
	blocks.clear()
	cursor=0
	image=null
	var dirty:=_changes()
	if layers.has(selected) and dirty.is_empty(): return
	var size_px:=model.nav.area.size
	var bounds:=Rect2i(Vector2i.ZERO,size_px)
	var side:=Territory.CHUNK if selected==8 else model.eco.ATLAS_SIDE
	if images.has(selected):
		# An edge also shades the neighbouring realm, even across sectors.
		image=images[selected]
		for key:Vector2i in dirty:
			var rect:=Rect2i(key*side,Vector2i.ONE*side)
			blocks.append((rect.grow(1) if selected==8 else rect).intersection(bounds))
		layers.erase(selected)
	else:
		image=Image.create(size_px.x,size_px.y,false,Image.FORMAT_RGB8)
		for y in range(0,size_px.y,side):
			for x in range(0,size_px.x,side):
				blocks.append(Rect2i(x,y,side,side).intersection(bounds))

# The world stays paused while surveying. Interrupted layers retain their
# dirty sets until a complete texture can be published.
func pump():
	if not image or not model: return
	var deadline:=Time.get_ticks_usec()+FRAME_US
	while cursor<blocks.size():
		_paint(blocks[cursor])
		cursor+=1
		if Time.get_ticks_usec()>=deadline:
			queue_redraw()
			return
	images[selected]=image
	layers[selected]=ImageTexture.create_from_image(image)
	_changes().clear()
	image=null
	queue_redraw()

func _paint(rect:Rect2i):
	var area:=model.nav.area
	var m:=model.map
	var colors:Array=PALETTES[selected]
	var eco:=model.eco
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c:=area.position+Vector2i(x,y)
			var i:=m.index(c.x,c.y)
			if m.margin[i]<0. or m.craters.flood.has(c):
				var color:=WATER
				if m.edits.ocean or m.edits.cells.has(c):
					color=Color("669ea9").lerp(Color("1c3b60"),smoothstep(.1,5.4,m.edits.depth_at(m,c)))
				image.set_pixel(x,y,color)
				continue
			var value:=0.
			match selected:
				8:
					var cap:=_realm(c)
					var shade:=Color("485956")
					if cap>=0:
						shade=palette.colors[cap]
						if model.routes.territory.disputed.has(model.nav.index(c)) and (x+y)%4<2: shade=shade.lerp(Color("ffcb6b"),.54)
						for dir:Vector2i in model.nav.DIRS:
							if _realm(c+dir)!=cap:
								shade=shade.darkened(.50)
								break
					image.set_pixel(x,y,shade.darkened(clampf(m.slope[i]*.26+m.forest[i]*.28,0.,.4)))
					continue
				0: value=m.edits.bed_at(m,c)/20.
				1:
					image.set_pixel(x,y,colors[m.geography[i]])
					continue
				2: value=m.moisture_map[i]
				3: value=m.temperature[i]
				4: value=m.fertility[i]
				5: value=m.forest[i]*1.8
				6: value=m.slope[i]*.65
				7:
					var shade:=Color("263f36").lerp(Color("786853"),m.minerals[i]*.8)
					if eco.stones.has(c): shade=colors[0]
					if eco.trees.has(c):
						var t:=eco.trees[c]
						if t.timber()>0: shade=colors[1]
						if t.fruit>t.reserved: shade=colors[2]
					image.set_pixel(x,y,shade)
					continue
			var t:=clampf(value,0.,1.)*2.
			var a:=mini(int(t),1)
			var color:Color=colors[a]
			image.set_pixel(x,y,color.lerp(colors[a+1],t-a))

func _realm(cell:Vector2i) -> int:
	var id:=model.routes.territory.at(cell)
	if id<0 or id>=inhabited_villages.size() or not inhabited_villages[id]: return -1
	var cap:=model.routes.territory.flag(model.nav.index(cell))
	return cap if cap>=0 and cap<inhabited_crowns.size() and inhabited_crowns[cap] else -1

func _cell(pos:Vector2) -> Vector2i:
	var area:=model.nav.area
	return area.position+Vector2i((pos-RECT.position)/RECT.size*Vector2(area.size))

func _pin(c:Vector2i) -> Vector2:
	return (RECT.position+(Vector2(c-model.nav.area.position)+Vector2.ONE*.5)/Vector2(model.nav.area.size)*RECT.size).round()

func _gui_input(event:InputEvent):
	if event is InputEventMouseMotion:
		pointer=event.position-origin
		queue_redraw()
	if not event is InputEventMouseButton or not event.pressed: return
	accept_event()
	pointer=event.position-origin
	if event.button_index==MOUSE_BUTTON_WHEEL_UP: _layer(selected-1)
	if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: _layer(selected+1)
	if event.button_index!=MOUSE_BUTTON_LEFT: return
	if Rect2(572,15,64,27).has_point(pointer): close()
	elif RECT.has_point(pointer):
		var c:=_cell(pointer)
		close()
		get_parent()._locate(c)
	elif Rect2(388,52,248,216).has_point(pointer):
		_layer(int((pointer.y-52)/24.))

func _text(x:int,y:int,label:String,color:=TEXT,points:=12):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

func _lot(anchor:Vector2i,kind:int,color:Color):
	var scale_cell:=RECT.size/Vector2(model.nav.area.size)
	var corner:=RECT.position+Vector2(anchor-model.nav.area.position)*scale_cell
	var end:=corner+Vector2(Town.Plan.SIZES[kind])*scale_cell
	var rect:=Rect2(corner.round(),end.round()-corner.round())
	draw_rect(rect,Color("51372e"))
	draw_rect(rect.grow(-1),color)

func _village(town:Town,c:Vector2i) -> String:
	var label:=""
	for i in town.huts.size():
		if town.damage.leveled(Town.Damage.HOUSE,i): continue
		var hut:=town.huts[i]
		_lot(hut.origin,hut.kind,Color("d57847") if hut.stage==4 else DIM)
		if Rect2i(hut.origin,Town.Plan.SIZES[hut.kind]).has_point(c):
			label=hut.title(i)+"   ·   "+Town.STAGES[hut.stage]
	for i in town.fields.size():
		if town.damage.leveled(Town.Damage.CROP,i): continue
		var f:=town.fields[i]
		_lot(f.origin,Town.Plan.FIELD,GOLD if f.stage==Town.Field.RIPE else Color("c9e970"))
		if Rect2i(f.origin,Town.Plan.SIZES[Town.Plan.FIELD]).has_point(c):
			label="%s %d   ·   %s"%[f.title(),f.crop+1,Town.Field.STAGES[f.stage]]
	return label

func _draw():
	if not model: return
	origin=((size-Vector2(654,388))*.5).floor()
	draw_rect(Rect2(Vector2.ZERO,size),Color("081616b8"))
	draw_set_transform(origin)
	draw_rect(Rect2(0,0,654,388),Color("152929"))
	draw_rect(Rect2(0,0,654,2),GOLD)
	if layers.has(selected): draw_texture_rect(layers[selected],RECT,false)
	else: draw_rect(RECT,Color("203d39"))
	draw_rect(RECT,Color("c3bc87"),false,1.)
	var c:=_cell(pointer) if RECT.has_point(pointer) else eye
	var lot:=""
	for path in model.routes.roads:
		var points:=PackedVector2Array()
		for step in path: points.append(_pin(Vector2i(step)))
		draw_polyline(points,Color("423b2d"),3.)
		draw_polyline(points,GOLD,1.)
	if model.nav.area.has_point(eye):
		draw_circle(_pin(eye),8.,Color("243134"),false,3.)
		draw_circle(_pin(eye),8.,Color.WHITE,false,1.)
	for camp in model.routes.towns:
		if not model.routes.inhabited(camp.number): continue
		var detail:=_village(camp,c)
		var title:String=Sim.Routes.Realms.place_name(camp.number)
		if not detail.is_empty(): lot=title+" · "+detail
		elif c.distance_to(camp.site.store)<12. and camp.number<model.routes.realms.seats.size():
			lot=title+" · "+str(model.routes.census(camp.number).own)+" habitantes"
		var pin:=_pin(camp.site.store)
		draw_circle(pin,5.,Color("623730"))
		draw_circle(pin,3.,GOLD)
		if camp.number<model.routes.realms.seats.size():
			title+=" · "+str(model.routes.census(camp.number).own)
		var width:=ceili(ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+9
		var tag:=Vector2(clampf(pin.x-width*.5,19,368-width),clampf(pin.y-32,19,353))
		draw_rect(Rect2(tag,Vector2(width,15)),Color("19302cf0"))
		var ink:=GOLD
		if selected==8 and camp.number<model.routes.realms.seats.size():
			ink=palette.colors[model.routes.realms.seats[camp.number].capital]
		_text(int(tag.x+4),int(tag.y+11),title,ink,10)
	if image:
		var progress:=float(cursor)/maxi(1,blocks.size())
		draw_rect(Rect2(74,164,240,50),Color("142a29"))
		_text(91,186,"Trazando el mapa   %d %%"%roundi(100.*progress),GOLD)
		draw_rect(Rect2(91,198,204,3),Color("43605b"))
		draw_rect(Rect2(91,198,204*progress,3),GOLD)
	_text(388,34,"Atlas del valle",GOLD,18)
	draw_rect(Rect2(572,15,64,27),Color("354f46"))
	_text(582,33,"Salir  M")
	for i in LABELS.size():
		var y:=52+i*24
		var r:=Rect2(388,y,248,22)
		draw_rect(r,Color("39563f") if selected==i or r.has_point(pointer) else Color("1e3432"))
		_text(398,y+17,str(i+1),GOLD,11)
		_text(420,y+17,LABELS[i],GOLD if i==selected else TEXT)
		var count:int=PALETTES[i].size()
		for j in count:
			draw_rect(Rect2(628-(count-j)*10,y+9,9,8),PALETTES[i][j])
	if selected==8:
		var labels:={}
		var flags:=model.routes.heraldry
		for i in model.routes.realms.seats.size():
			if model.routes.realms.seats[i].capital!=i or not model.routes.inhabited(i,true): continue
			var group:=flags.alliance_name(i) if not flags.show_original and palette.focus<0 else ""
			var name_tag:=flags.kingdom_name(i) if group.is_empty() else group
			if labels.has(name_tag): continue
			labels[name_tag]=palette.colors[i]
		var stride:=124 if labels.size()>1 else 246
		for i in mini(4,labels.size()):
			var label:String=labels.keys()[i]
			var x:=389+stride*(i%2)
			var y:=277+13*(i/2)
			var tint:Color=labels[label]
			draw_rect(Rect2(x,y-8,9,9),tint)
			if i==3 and labels.size()>4: label+="  +%d"%(labels.size()-4)
			draw_string(ThemeDB.fallback_font,Vector2(x+13,y),label,HORIZONTAL_ALIGNMENT_LEFT,stride-14,10,tint)
		_text(389,305,"Rojo · enemigos activos" if palette.hostile and palette.focus>=0 else ("Colores de alianzas y reinos" if palette.enabled else "Colores originales de los reinos"),DIM,10)
	else: _text(389,286,LEGENDS[selected],GOLD,12)
	if not model.nav.area.has_point(c):
		_text(389,321,"Cámara fuera del área jugable",GOLD,12)
		_text(389,342,"Señala el mapa para explorar una zona.",DIM,11)
		_text(389,365,"Clic para ir   ·   Rueda para cambiar capa",DIM,11)
		return
	var m:=model.map
	var id:=m.index(c.x,c.y)
	var wet:bool=m.margin[id]<0. or m.craters.flood.has(c)
	var biome:String="Agua" if wet else Basin.BIOMES[m.habitat[id]]
	_text(389,316,"%s   ·   %d, %d   ·   %.1f m"%[biome,c.x,c.y,m.height(c.x,c.y)],TEXT)
	if not wet:
		_text(389,331,"Fertilidad %d %%   ·   Pendiente %.0f°"%[roundi(m.fertility[id]*100.),rad_to_deg(atan(m.slope[id]))],DIM)
	elif m.edits.ocean or m.edits.cells.has(c):
		_text(389,331,"Profundidad %.2f m"%m.edits.depth_at(m,c),DIM)
	if selected==8 and not wet:
		var cap:=_realm(c)
		lot="Sin reclamar"
		if cap>=0:
			var local:=model.routes.territory.at(c)
			lot="%s · %d"%[model.routes.realms.title(cap),model.routes.census(cap).total]
			if model.routes.inhabited(local): lot+="   /   %s · %d"%[Sim.Routes.Realms.place_name(local),model.routes.census(local).own]
	if not lot.is_empty(): _text(389,348,lot,GOLD,11)
	_text(389,365,"Clic para ir   ·   Rueda para cambiar capa",DIM,11)
