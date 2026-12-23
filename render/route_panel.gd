extends RefCounted

const Network=preload("res://simulation/routes.gd")
const Town=Network.Town
const GOODS:=["","Fruta","Madera","Piedra","Grano"]
var cards:Dictionary[int,Rect2]={}
var traveler:=Rect2()
var close:=Rect2()
var example:=Rect2()
var box:=Rect2()
var page:=0
var pages:Dictionary[int,Rect2]={}

func click(g,pos:Vector2) -> bool:
	var game=g.get_parent()
	if example.has_point(pos):
		game.saves.open_example()
		return true
	if close.has_point(pos):
		game._camp_focus()
		return true
	for index in pages:
		if pages[index].has_point(pos):
			page=index
			g.queue_redraw()
			return true
	for id in cards:
		if cards[id].has_point(pos):
			game.visit_town(id)
			return true
	if traveler.has_point(pos):
		game.follow_party()
		return true
	if box.has_point(pos): return true
	for id in g.tags.labels:
		if g.tags.labels[id].has_point(pos):
			game.visit_town(id)
			return true
	return false

func map(g):
	var r:Network=g.sim.routes
	for i in r.roads.size():
		var path:=PackedVector2Array()
		for point in r.roads[i]:
			path.append(g.camera.unproject_position(g.town.point(Vector2i(point))+Vector3.UP*.18))
		var active:=r.leg!=Network.GATHER and not r.by_river() and r.road(r.origin,r.dest)==i
		g.draw_polyline(path,Color("1e271fd0"),4. if active else 3.)
		g.draw_polyline(path,Color("ffe896") if active else Color("d7c389"),2. if active else 1.)
	if r.by_river() and r.leg!=Network.GATHER:
		var source:=r.towns[r.origin]
		var line:=PackedVector2Array()
		for j in 101:
			line.append(g.camera.unproject_position(source.port.sample(source,j*.01)))
		g.draw_polyline(line,g.INK,4.)
		g.draw_polyline(line,Color("84e7dd"),2.)
	if r.leg!=Network.GATHER or r.scouting:
		var p:Town.Person=g.town.people[r.party[0]]
		var pos:Vector2=g.camera.unproject_position(p.current).round()
		g.draw_circle(pos,5.,g.INK)
		g.draw_circle(pos,3.,Color.WHITE)
		g.draw_arc(pos,8.,0.,TAU,16,g.GOLD,2.)

func _card(g,t:Town,o:Vector2):
	var id:=t.number
	var accent:Color=t.culture.livery
	var card:=Rect2(o,Vector2(206,53))
	cards[id]=card
	var hover:=card.has_point(g.get_local_mouse_position())
	g.draw_rect(card,Color("3a5549") if hover else Color("293f39"))
	g.draw_rect(Rect2(o,Vector2(3,53)),accent)
	g._text(o+Vector2(10,16),"%d   %s"%[id+1,Network.Realms.place_name(id)],accent,12)
	var title:="En fundación" if not t.settled() else "%d hab.   ·   %d casas"%[g.sim.routes.census(id).own if id<g.sim.routes.realms.seats.size() else t.living.size(),_homes(t)]
	g._text(o+Vector2(102,16),title,g.TEXT,10)
	g._text(o+Vector2(10,33),"Grano  %d    Fruta  %d"%[t.grain,t.pantry],g.TEXT,10)
	g._text(o+Vector2(10,46),"Madera  %d    Piedra  %d"%[t.stock.x,t.stock.y],g.DIM,10)
	var offer:String="Inicio" if t.specialty==0 else GOODS[t.specialty]
	g._text(o+Vector2(151,40),offer,accent,10)

func _homes(t:Town) -> int:
	var n:=0
	for h in t.huts:
		if h.stage==4 and h.kind in [Town.HOUSE,Town.SHELTER]: n+=1
	return n

func _journey(g,r:Network,o:Vector2):
	traveler=Rect2()
	if r.mode==Network.IDLE:
		g._text(o+Vector2(0,13),"En las plazas",g.GOLD,12)
		if r.towns.size()==1:
			g._text(o+Vector2(0,31),"La expedición necesita 16 vecinos,",g.TEXT,11)
			g._text(o+Vector2(0,46),"7 edificios, familias y provisiones.",g.TEXT,11)
		else:
			g._text(o+Vector2(0,31),"Sin viajeros en este momento",g.TEXT,11)
			g._text(o+Vector2(0,46),"Las aldeas evalúan sus reservas.",g.DIM,11)
		return
	var p:Town.Person=g.town.people[r.party[0]]
	var a:=r.dest if r.leg==Network.BACK else r.origin
	var b:=r.origin if r.leg==Network.BACK else r.dest
	var title:String=["","Fundación","Mudanza","Trueque","Guerra"][r.mode]
	if r.scouting: title="Exploración"
	if r.mode==Network.MOVE and r.party.size()>6: title="Mudanza imperial"
	else: title+=" por río" if r.by_river() else "   ·   "+p.first_name
	g._text(o+Vector2(0,13),title,g.GOLD,12)
	var route:String=Network.Realms.place_name(a)+" → "+(Network.Realms.place_name(b) if b>=0 else "Buscando tierras")
	g._text(o+Vector2(0,31),route,g.TEXT,11)
	var status:="Reunión en el puerto" if r.by_river() else "Reunión en la plaza"
	if r.mode==Network.MOVE and r.party.size()>6: status="Se reúnen %d personas"%r.party.size()
	var progress:=0.
	if r.scouting:
		status="Busca tierras libres" if r.surveyed==Town.Site.NONE else "Explora "+str(r.surveyed)
		progress=(p.waypoint-1+p.travel)/maxi(1,p.path.size()-1)
	if r.leg!=Network.GATHER:
		progress=(p.waypoint-1+p.travel)/maxi(1,p.path.size()-1)
		if r.by_river():
			var h:=r.towns[r.origin].port
			progress=float(h.elapsed)/maxi(1,h.duration)
		if r.mode==Network.WAR:
			status="Batalla" if r.campaign.battle_at>=0 else ("Marcha" if r.leg==Network.OUT else "Regreso")
			status+=" · %d soldados"%r.party.size()
		elif r.mode==Network.TRADE:
			status="%s  ·  %d de %s"%["Ida" if r.leg==Network.OUT else "Regreso",p.load_count,Town.GOODS[p.cargo]]
		else: status="%d personas en camino"%r.party.size()
	g._text(o+Vector2(0,48),status,g.LEAF,11)
	g._bar(o+Vector2(0,55),206,progress,g.GOLD)
	traveler=Rect2(o+Vector2(141,-2),Vector2(65,19))
	g.draw_rect(traveler,Color("577c4d") if traveler.has_point(g.get_local_mouse_position()) else Color("415d46"))
	g._text(traveler.position+Vector2(6,14),"Y  Seguir",g.TEXT,11)

func draw(g):
	example=Rect2()
	var r:Network=g.sim.routes
	var o:=Vector2(g.size.x-238,13)
	box=Rect2(o,Vector2(226,406))
	g._panel(box)
	g._text(o+Vector2(10,21),"Aldeas y rutas",g.TEXT,15)
	close=Rect2(o+Vector2(157,6),Vector2(59,20))
	g.draw_rect(close,Color("415d46"))
	g._text(close.position+Vector2(6,14),"V  Salir",g.TEXT,11)
	g._text(o+Vector2(10,40),"Año %d   ·   %d habitantes   ·   ×%d"%[1+g.town.family.clock/Network.YEAR,r.total(),g.speed],g.LEAF,11)
	cards.clear()
	pages.clear()
	var visible:Array[Town]=[]
	for t in r.towns:
		if not t.settled() or not t.living.is_empty(): visible.append(t)
	var last:=(visible.size()-1)/4
	page=clampi(page,0,last)
	for delta in [-1,1]:
		var index:int=page+delta
		if index<0 or index>last: continue
		var tab:=Rect2(o+Vector2(181+delta*12,28),Vector2(22,18))
		pages[index]=tab
		g.draw_rect(tab,Color("415d46"))
		g._text(tab.position+Vector2(8,13),"‹" if delta<0 else "›",g.GOLD,12)
	var height:=55 if visible.size()>=4 else 58
	var count:=mini(4,visible.size()-page*4)
	for i in count: _card(g,visible[page*4+i],o+Vector2(10,49+height*i))
	var y:=49+count*height
	_journey(g,r,o+Vector2(10,y+4))
	y+=70 if r.towns.size()>=4 else 77
	g.draw_line(o+Vector2(10,y),o+Vector2(216,y),g.LINE)
	g._text(o+Vector2(10,y+18),"Trueques  %d   ·   Rutas  %d"%[r.swaps,r.links.size()],g.GOLD,12)
	g._text(o+Vector2(10,y+34),"Colonos  %d   ·   Migrantes  %d"%[r.settlers,r.migrants],g.DIM,11)
	if r.towns.size()>=4: return
	g._text(o+Vector2(10,y+51),"Últimos sucesos",g.LEAF,11)
	if r.towns.size()==1 and g.get_parent().saves.enabled:
		example=Rect2(o+Vector2(10,366),Vector2(206,27))
		g.draw_rect(example,Color("577c4d") if example.has_point(g.get_local_mouse_position()) else Color("415d46"))
		g._text(example.position+Vector2(10,18),"F8   Crear copia con tres aldeas",g.TEXT,11)
	if r.notices.is_empty(): g._text(o+Vector2(10,y+67),"Aún no han salido expediciones.",g.DIM,10)
	for i in mini(r.notices.size(),(393-y-51)/15):
		var label:=r.notices[-1-i]
		var pt:=10 if g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x<206 else 9
		g._text(o+Vector2(10,y+67+i*15),label,g.TEXT if i==0 else g.DIM,pt)
