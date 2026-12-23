extends RefCounted

const Network=preload("res://simulation/routes.gd")
const Town=Network.Town
const AQUA:=Color("8fe1d9")
const DEEP:=Color("112e31")
const BLUE:=Color("396e75")
var buttons:Dictionary={}
var tracking:=false
var _sea:ImageTexture
var _chart_map:=0
var _revision:=-1
var _cuts:=-1

func click(g,pos:Vector2):
	var game=g.get_parent()
	for action in buttons:
		if not buttons[action].has_point(pos): continue
		match action:
			"follow": game.view_boat()
			"port":
				tracking=false
				game.view_landmark("dock" if g.town.culture.dock!=Town.Site.NONE else "village")
			"close": game.visit_town(g.town.number)
			"routes": game.show_routes()
			_: game.open_port(action)
		return

func _button(g,key,box:Rect2,label:String,active:=false):
	buttons[key]=box
	var bg:=Color("275d5c") if active else Color("304943")
	if box.has_point(g.get_local_mouse_position()): bg=Color("487361")
	g.draw_rect(box,bg)
	if active: g.draw_rect(Rect2(box.position+Vector2(0,box.size.y-2),Vector2(box.size.x,2)),AQUA)
	var pt:=11 if box.size.x>65 else 10
	var width:float=g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	g._text(box.position+Vector2(floor((box.size.x-width)/2.),box.size.y*.5+4),label,g.TEXT if active else g.DIM,pt)

func _chart(g,t:Town,o:Vector2):
	var h:=t.port
	var w:=t.eco.map.channels[h.lane(t)]
	var scale:=210./(w.limit*2.)
	g.draw_rect(Rect2(o,Vector2(222,68)),DEEP)
	g._text(o+Vector2(7,14),"Cauce explorado",g.DIM,10)
	g._text(o+Vector2(175,14),"%d m"%(h.reach.y-h.reach.x),AQUA,10)
	for i in 210:
		var z:=i/scale-w.limit
		var s:=w.section(z)
		var y:=o.y+39+roundf((s.x-w.origin)*.85)
		var known:=h.surveys>0 and z>=h.reach.x and z<=h.reach.y
		var a:=roundf(s.y*.83)
		var b:=roundf(s.z*.83)
		g.draw_rect(Rect2(o.x+6+i,y-a-1,1,a+b+2),Color("587667"))
		g.draw_rect(Rect2(o.x+6+i,y-a,1,a+b),Color("499da6") if known else BLUE)
	for z in w.falls:
		var x:=o.x+6+roundf((z+w.limit)*scale)
		for j in 3: g.draw_rect(Rect2(x-2+j*2,o.y+29+j%2*3,1,16),Color("f6ae75"))
	for local in g.sim.routes.towns:
		if local.settled() and local.living.is_empty(): continue
		if local.inland() or local.port.lane(local)!=h.lane(t): continue
		var c:Vector2i=local.site.water
		var pt:=o+Vector2(6+roundf((c.y+w.limit)*scale),39+roundf((c.x-w.origin)*.85))
		g.draw_rect(Rect2(pt-Vector2.ONE*3,Vector2.ONE*7),g.INK)
		g.draw_rect(Rect2(pt-Vector2.ONE*2,Vector2.ONE*5),local.culture.livery)
	if h.built==h.LABOR:
		var p:=h.sample(t,h.fraction())
		var at:=o+Vector2(6+roundf((p.z+w.limit)*scale),39+roundf((p.x-w.origin)*.85))
		g.draw_circle(at,3.6,g.INK)
		g.draw_circle(at,2.5,g.TEXT)
	g._text(o+Vector2(7,63),"← Aguas arriba",g.DIM,9)
	g._text(o+Vector2(149,63),"Aguas abajo →",g.DIM,9)

func _sea_chart(g,t:Town,o:Vector2):
	var m:=t.eco.map
	var h:=t.port
	var area:=t.nav.area
	var scale:=60./area.size.x
	var center:=o+Vector2(34,34)
	if not _sea or _chart_map!=m.get_instance_id() or _revision!=m.edits.revision or _cuts!=m.craters.centers.size():
		_chart_map=m.get_instance_id()
		_revision=m.edits.revision
		_cuts=m.craters.centers.size()
		var chart:=Image.create(60,60,false,Image.FORMAT_RGB8)
		for y in 60:
			for x in 60:
				var c:=area.position+Vector2i((Vector2(x,y)+Vector2(.5,.5))/scale)
				var depth:=m.edits.depth_at(m,c)
				chart.set_pixel(x,y,Color("82985e") if depth<=0. else (BLUE if depth>.7 else Color("62afad")))
		_sea=ImageTexture.create_from_image(chart)
	g.draw_rect(Rect2(o,Vector2(222,68)),DEEP)
	g.draw_texture(_sea,o+Vector2(4,4))
	if h.underway():
		var path:=h.passage(t,h.target)
		if path.size()>1:
			g.draw_polyline(Transform2D(0.,Vector2.ONE*scale,0.,center)*path,AQUA)
	for local in g.sim.routes.towns:
		if local.settled() and local.living.is_empty(): continue
		var mark:Vector2=(center+Vector2(local.port.pier(local))*scale).round()
		g.draw_rect(Rect2(mark-Vector2.ONE*3,Vector2.ONE*7),g.INK)
		g.draw_rect(Rect2(mark-Vector2.ONE*2,Vector2.ONE*5),local.culture.livery)
	if h.built==h.LABOR:
		var p:=h.sample(t,h.fraction())
		var mark:=(center+Vector2(p.x,p.z)*scale).round()
		g.draw_circle(mark,2.8,g.INK)
		g.draw_circle(mark,2.,g.TEXT)
	g._text(o+Vector2(73,19),"Carta marítima",AQUA,12)
	g._text(o+Vector2(73,38),"Exploraciones  ·  %d"%h.surveys,g.TEXT,11)
	g._text(o+Vector2(73,55),"Viajes de pesca  ·  %d"%h.trips,g.DIM,11)

func _foundation(t:Town) -> String:
	var distance:=t.port.reach.y-t.port.reach.x
	if t.port.Coast.is_sea(t.eco.map):
		if t.port.surveys==0: return "Para fundar · explorar la costa"
	elif distance<Network.FOUND_REACH: return "Para fundar · %d/%d m explorados"%[distance,Network.FOUND_REACH]
	if t.living.size()<Network.FOUND_POPULATION: return "Para fundar · %d/%d habitantes"%[t.living.size(),Network.FOUND_POPULATION]
	if t.completed<Network.FOUND_BUILDINGS: return "Para fundar · %d/%d edificios"%[t.completed,Network.FOUND_BUILDINGS]
	var free:=t.trades._free(t)
	if free.x<Network.FOUND_MATERIALS.x: return "Para fundar · %d/%d de madera"%[free.x,Network.FOUND_MATERIALS.x]
	if free.y<Network.FOUND_MATERIALS.y: return "Para fundar · %d/%d de piedra"%[free.y,Network.FOUND_MATERIALS.y]
	var grain:=t.grain-t.held_grain
	if grain<Network.founding_grain(t): return "Para fundar · %d/%d de grano"%[grain,Network.founding_grain(t)]
	return "Reservas listas para fundar"

func draw(g):
	buttons.clear()
	var t:Town=g.town
	var h:=t.port
	var r:Network=g.sim.routes
	var offshore:=h.Coast.is_sea(t.eco.map)
	var o:=Vector2(g.size.x-254,12)
	g._panel(Rect2(o,Vector2(242,407)))
	g._text(o+Vector2(10,23),"Puerto de mar" if offshore else "Navegación fluvial",g.TEXT,15)
	g._text(o+Vector2(157,22),"Año %d"%(1+t.family.clock/Network.YEAR),g.DIM,10)
	_button(g,"close",Rect2(o+Vector2(214,6),Vector2(20,23)),"×")
	var count:=r.towns.size()
	var start:=clampi(t.number-1,0,count-3) if count>4 else 0
	var width:=58 if count>4 else floori(224./count)
	var left:=35 if count>4 else 10
	if start>0: _button(g,start-1,Rect2(o+Vector2(10,34),Vector2(23,23)),"‹")
	if count>4 and start+3<count: _button(g,start+3,Rect2(o+Vector2(209,34),Vector2(23,23)),"›")
	for i in range(start,start+3 if count>4 else count):
		_button(g,i,Rect2(o+Vector2(left+(i-start)*width,34),Vector2(width-2,23)),Network.Realms.place_name(i),i==t.number)
	var at:=o+Vector2(10,65)
	g.draw_rect(Rect2(at,Vector2(222,74)),Color("203d38"))
	var tint:Color=t.culture.livery
	for y in 11:
		g.draw_rect(Rect2(at+Vector2(10,7+2*y),Vector2(2*y+1,2)),g.TEXT if y%4 else tint)
		if y>2: g.draw_rect(Rect2(at+Vector2(35-y,7+2*y),Vector2(y,2)),tint)
	for j in 4: g.draw_rect(Rect2(at+Vector2(5+2*j,31+j*2),Vector2(34-j*4,2)),Color("cd884b") if j%2 else Color("92532d"))
	g.draw_rect(Rect2(at+Vector2(7,40),Vector2(32,1)),AQUA)
	var dock:=t.culture.dock!=Town.Site.NONE
	var title:String="La "+h.boat_name(t.number) if h.built>0 else ("Astillero" if dock else "Sin muelle")
	g._text(at+Vector2(49,18),title,g.GOLD,14)
	var info:="Hace falta un muelle en la orilla."
	var status:="Esperando la obra de la aldea"
	var progress:=0.
	if offshore:
		info="Hace falta costa accesible"
		status="Casa comunal y 10 de madera"
	elif t.inland():
		info="Agua de manantial"
		status="Sin acceso al río desde la aldea"
	if dock:
		info="Madera libre  %d   ·   Coste  8"%t.trades._free(t).x
		status="La aldea conserva 4 de madera"
	if h.job==h.BUILD:
		progress=float(h.built)/h.LABOR
		info="Construcción   ·   %d %%"%roundi(progress*100.)
		status=t.people[h.crew[0]].first_name+" trabaja en el muelle" if h.built else "El constructor va al muelle"
	elif h.built==h.LABOR:
		info=h.JOBS[h.job]
		progress=h.fraction()
		status="A la espera de tripulación"
		if h.job!=h.REST:
			status="Tripulación hacia el muelle"
			if h.job==h.COLONY and r.dest<0: status="Reuniendo colonos y provisiones"
			if h.phase!=h.WAIT:
				if h.phase==h.BACK:
					progress=1.-progress
					info+="  ·  Vuelta"
				if h.phase==h.NET:
					progress=float(h.elapsed)/48.
					status="Recogiendo la red"
				elif h.job==h.BARTER:
					var p:=t.people[h.crew[0]]
					status="%d de %s a %s"%[p.load_count,Town.GOODS[p.cargo],Network.Realms.place_name(r.origin if h.phase==h.BACK else r.dest)]
				elif h.job==h.COLONY:
					status=("%d colonos hacia %s" if r.mode==Network.FOUND else "%d vecinos hacia %s")%[h.crew.size()-1,Network.Realms.place_name(r.dest)]
				elif h.catch_size>0: status="Regreso con %d peces"%h.catch_size
				else: status="Al timón · "+t.people[h.crew[0]].first_name
		if h.job==h.REST:
			if r.automatic_count()<Network.LIMIT: status=_foundation(t)
			elif h.limits(t)==h.reach: status="Tramo navegable explorado"
	g._text(at+Vector2(49,36),info,AQUA,11)
	g._bar(at+Vector2(9,48),204,progress,AQUA)
	g._text(at+Vector2(9,67),status,g.TEXT,11)
	if offshore: _sea_chart(g,t,o+Vector2(10,146))
	elif t.inland():
		g.draw_rect(Rect2(o+Vector2(10,146),Vector2(222,68)),DEEP)
		g._text(o+Vector2(18,169),"Aldea de interior",AQUA,12)
		g._text(o+Vector2(18,187),"El manantial sirve para beber",g.TEXT,11)
		g._text(o+Vector2(18,202),"y regar los cultivos.",g.TEXT,11)
	else: _chart(g,t,o+Vector2(10,146))
	g._text(o+Vector2(10,235),"Pesca",g.GOLD,13)
	g._text(o+Vector2(120,235),"Despensa  %d / %d"%[h.fish,h.CAPACITY],AQUA,11)
	g._text(o+Vector2(10,252),"Capturas  %d    ·    Consumo  %d"%[h.caught,h.eaten],g.TEXT,11)
	g.draw_line(o+Vector2(10,263),o+Vector2(232,263),g.LINE)
	g._text(o+Vector2(10,281),"Actividad del puerto",g.GOLD,13)
	g._text(o+Vector2(10,299),"Trueques  %d    ·    Colonias  %d"%[h.sales,h.colonies],g.TEXT,11)
	var news:=h.last
	if news.is_empty() and h.parent>=0: news="Colonos de "+Network.Realms.place_name(h.parent)
	if news.is_empty(): news="Sin viajes completados"
	g._text(o+Vector2(10,317),news,g.DIM,10)
	_button(g,"port",Rect2(o+Vector2(10,331),Vector2(108,28)),"Ver muelle" if dock else "Ver aldea")
	_button(g,"routes",Rect2(o+Vector2(124,331),Vector2(108,28)),"Aldeas y rutas")
	var button:=Rect2(o+Vector2(10,366),Vector2(222,29))
	if h.built>0: _button(g,"follow",button,"Siguiendo a la "+h.boat_name(t.number) if tracking else "Seguir barco  ›",true)
	else: g._text(o+Vector2(16,386),"Aún no hay barco para seguir",g.DIM,11)
