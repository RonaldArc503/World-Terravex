extends RefCounted

const Realms=preload("res://simulation/realms.gd")
const Town=Realms.Town
const SIGILS:=[
	[8,42,28,119,28,42,8],
	[1,15,29,58,116,104,16],
	[8,28,54,107,8,28,62],[8,12,14,47,127,62,85]]
const CLOTH:=[Color("924427"),Color("246459"),Color("824151"),Color("6b4d8a")]
const PAGE:=5
var offset:=0
var relations_page:=0
const Land=preload("res://world/territory.gd")
var territorial:=false
var population:=false
var court_open:=false
var royal:=preload("res://render/royal_panel.gd").new()
var house_page:=0
var parcel:=Town.Site.NONE
var link_page:=0
var last_contact:=Vector2i(-1,-1)
var disputed:=0
var linked:Array[int]=[]
var military:=false
var roster:=false
var squad:=0
var technology:=false
var culture:=false
var districts:=false
var forts:=false
var gate_index:=-1
var road_index:=-1
var milling:=false
var workshop_index:=-1
var well_index:=-1
var tower_index:=-1
var buttons:Dictionary={}

func select(g,i:int):
	if i<0 or i>=g.sim.routes.realms.seats.size() or not g.sim.routes.inhabited(i): return
	if population:
		g.get_parent().inspect_house(i)
		return
	if territorial:
		g.get_parent().inspect_territory(i,g.sim.routes.towns[i].site.store)
		return
	var was_roster:=roster
	var keep:=military
	var tech:=technology
	var local:=culture
	var neighborhood:=districts
	var workshop:=milling
	var defenses:=forts
	g.select_town(i)
	military=keep
	roster=was_roster
	technology=tech
	culture=local
	districts=neighborhood
	milling=workshop
	forts=defenses
	gate_index=-1
	road_index=-1
	workshop_index=-1
	if forts: visit_fort(g)
	elif milling: g.get_parent().view_landmark("mill" if not g.town.mill.sites.is_empty() else "village")
	elif districts: g.get_parent().view_landmark("yard" if g.town.wards.yard!=Town.Site.NONE else "village")
	if local: g.get_parent().view_landmark("village")
	g.routes_open=true
	g.realms_open=true
	g.queue_redraw()

func scroll(g,direction:int):
	var count:int=g.sim.routes.realms.history.size()
	offset=clampi(offset+direction*PAGE,0,((count-1)/PAGE)*PAGE)
	g.queue_redraw()

func click(g,pos:Vector2):
	var game=g.get_parent()
	var r:Realms=g.sim.routes.realms
	for action in buttons:
		if not buttons[action].has_point(pos): continue
		match action:
			"list","report":
				if action=="report" and g.sim.routes.strategy.serial>0:
					game.toggle_politics("wars")
					g.strategy_panel.history=g.sim.routes.strategy.wars.is_empty()
					return
				roster=action=="list"
				g.queue_redraw()
			"prev","next":
				squad+=1 if action=="next" else -1
				g.queue_redraw()
			"court":
				population=true
				court_open=true
				royal.select(g,"court_0")
			"population": game.inspect_house(g.town.number)
			"holdings": game.inspect_territory(g.town.number,g.town.site.store)
			"houses_next": house_page+=1
			"houses_prev": house_page-=1
			"links": link_page+=1
			"linked0","linked1":
				select(g,linked[int(action.right(1))])
			"districts": game.command(KEY_8)
			"milling": game.open_mills()
			"forts": game.open_forts()
			"road":
				var choices:=_links(g)
				if not choices.is_empty():
					road_index=choices[(choices.find(road_index)+1)%choices.size()]
					game.view_landmark("road")
			"work": game.view_landmark("work")
			"gate0","gate1","gate2":
				gate_index=int(action.right(1))
				game.view_landmark("gate")
			"mill","oven","silo","stable","manor":
				game.view_landmark(action)
				g.queue_redraw()
			"well","tower","yard","neighborhood","bridge","fire","statue","dock","village":
				if action=="well": well_index=(well_index+1)%g.town.wards.wells.size()
				if action=="tower": tower_index=(tower_index+1)%g.town.wards.towers.size()
				game.view_landmark(action)
				g.queue_redraw()
			"military","technology","government","culture":
				if (culture or districts) and action!="culture": game._frame_routes()
				territorial=false
				population=false
				districts=false
				milling=false
				forts=false
				culture=action=="culture"
				if culture: game.view_landmark("village")
				military=action=="military"
				technology=action=="technology"
				g.queue_redraw()
			"follow": game.follow_party()
			"close":
				if territorial: game.close_territory()
				else: game._camp_focus()
			"visit": game._camp_focus()
			"relations":
				var peers:=0
				for id in r.seats.size():
					if id!=g.town.number and g.sim.routes.inhabited(id): peers+=1
				relations_page=(relations_page+1)%maxi(1,ceili(peers/3.))
				g.queue_redraw()
			"older": scroll(g,1)
			"newer": scroll(g,-1)
			"territory":
				game.atlas.selected=8
				game.atlas.open(g.sim,game.focus)
			"leader","monarch":
				var i:int=g.town.number
				if action=="monarch": i=r.seats[i].capital
				var id:int=r.seats[i].leader
				if id<0: return
				g.select_town(i)
				g.clear()
				g.family_open=true
				g.page=g.town.living.find(g.town.people[id])/6
				game.follow=game.population+id
				game.camp_view=false
				game.target_zoom=8.
			_:
				if action is int: select(g,action)
				elif action is String and action.begins_with("court_"): royal.select(g,action)
				elif action is String and action.begins_with("house"):
					game.inspect_house(int(action.trim_prefix("house")))
				elif action is String and action.begins_with("unit"):
					var id:=int(action.trim_prefix("unit"))
					var soldier:Town.Person=g.town.people[id]
					if not soldier.alive: return
					g.clear()
					g.select_town(soldier.village)
					g.page=g.town.living.find(soldier)/6
					game.follow=game.population+id
					game.camp_view=false
					game.zoom_point=false
					game.target_zoom=8.
		return
	for i in g.tags.labels:
		if g.tags.labels[i].has_point(pos): select(g,i)

func _flag(g,pos:Vector2,id:int):
	g.draw_rect(Rect2(pos+Vector2(-1,-1),Vector2(22,24)),g.INK)
	g.draw_rect(Rect2(pos,Vector2(20,22)),CLOTH[id%CLOTH.size()])
	g.draw_rect(Rect2(pos,Vector2(20,2)),g.sim.routes.towns[id].culture.livery)
	for y in 7:
		for x in 7:
			if SIGILS[id%SIGILS.size()][y]&(64>>x):
				g.draw_rect(Rect2(pos+Vector2(3+x*2,4+y*2),Vector2(2,2)),g.sim.routes.towns[id].culture.livery)
	for x in 10:
		g.draw_rect(Rect2(pos+Vector2(x*2,21),Vector2(2,mini(x,9-x)+1)),CLOTH[id%CLOTH.size()])

func map(g):
	if territorial:
		if g.sim.routes.territory.at(parcel)==g.town.number:
			var dot:Vector2=g.camera.unproject_position(g.town.point(parcel)).round()
			g.draw_arc(dot,5.,0.,TAU,16,g.INK,3.)
			g.draw_arc(dot,5.,0.,TAU,16,g.GOLD,1.)
		return
	if culture or districts: return
	var net=g.sim.routes
	if net.mode==net.WAR and net.leg!=net.GATHER:
		var points:=PackedVector2Array()
		for step in net.war_path():
			points.append(g.camera.unproject_position(g.town.point(Vector2i(step))+Vector3.UP*.2))
		g.draw_polyline(points,g.INK,4.)
		g.draw_polyline(points,Color("ef8158"),2.)
		for id in net.party:
			var p:Town.Person=g.town.people[id]
			var loc:Vector2=g.camera.unproject_position(p.current).round()
			g.draw_circle(loc,5.,g.INK)
			g.draw_circle(loc,3.,g.GOLD)

func _button(g,action,box:Rect2,label:String,active:=false):
	buttons[action]=box
	var hover:=box.has_point(g.get_local_mouse_position())
	g.draw_rect(box,Color("527058") if hover else (Color("405b49") if active else Color("2c4541")))
	var small:bool=box.size.x<62 and (box.position.y<42 or (action is String and action.begins_with("court_")))
	g._text(box.position+Vector2(4 if small else 7,15),label,g.GOLD if active else g.TEXT,10 if small else 11)

func draw(g):
	buttons.clear()
	var r:Realms=g.sim.routes.realms
	var o:=Vector2(g.size.x-254,12)
	var i:int=g.town.number
	g._panel(Rect2(o,Vector2(242,407)))
	_button(g,"government",Rect2(o+Vector2(5,6),Vector2(53,22)),"Gobierno",not territorial and not military and not technology and not culture and not districts)
	_button(g,"military",Rect2(o+Vector2(60,6),Vector2(51,22)),"Ejército",military)
	_button(g,"technology",Rect2(o+Vector2(113,6),Vector2(60,22)),"Tecnología",technology)
	_button(g,"culture",Rect2(o+Vector2(175,6),Vector2(44,22)),"Cultura",culture)
	_button(g,"close",Rect2(o+Vector2(221,6),Vector2(16,22)),"×")
	var active:Array[int]=[]
	for id in r.seats.size():
		if g.sim.routes.inhabited(id): active.append(id)
	var count:=active.size()
	var start:=clampi(active.find(i)-1,0,count-3) if count>4 else 0
	var spacing:=58 if count>4 else (56 if count==4 else 75)
	var left:=35 if count>4 else 10
	if start>0: _button(g,active[start-1],Rect2(o+Vector2(10,35),Vector2(23,22)),"‹")
	if count>4 and start+3<count: _button(g,active[start+3],Rect2(o+Vector2(209,35),Vector2(23,22)),"›")
	for j in range(start,start+3 if count>4 else count):
		_button(g,active[j],Rect2(o+Vector2(left+(j-start)*spacing,35),Vector2(spacing-2,22)),Realms.place_name(active[j]),i==active[j])
	if i>=r.seats.size():
		g._text(o+Vector2(10,90),"Los colonos siguen en camino.")
		return
	var s:Dictionary=r.seats[i]
	var cap:int=s.capital
	var color:Color=g.town.culture.livery
	if population:
		if court_open and r.court.active: royal.draw(self,g,o,i,cap)
		else: _population(g,o,i,cap)
		return
	_flag(g,o+Vector2(12,69),cap)
	royal.label(g,o+Vector2(42,79),r.title(i,g.town.lodge>=0),color,131,13)
	var own:int=g.sim.routes.census(i).own
	g._text(o+Vector2(42,94),"%s · %s hab."%[Realms.demonym(i),g.tags.amount(own)],g.DIM,10)
	_button(g,"population",Rect2(o+Vector2(175,82),Vector2(57,18)),"Censo ›")
	if territorial:
		_land(g,o)
		return
	if forts:
		_forts(g,o)
		return
	if milling:
		_milling(g,o)
		return
	if districts:
		_districts(g,o)
		return
	if culture:
		_culture(g,o)
		return
	if technology:
		_technology(g,o)
		return
	if military:
		if roster: _roster(g,o,cap)
		else: _army(g,o,i)
		return
	g._text(o+Vector2(179,78),"Año %d"%(1+g.town.family.clock/Realms.YEAR),g.DIM,10)
	if s.leader>=0:
		var p:Town.Person=g.town.people[s.leader]
		var role:=royal.title(g.town,r,i,p)
		var box:=Rect2(o+Vector2(10,104),Vector2(222,42))
		buttons["leader"]=box
		g.draw_rect(box,Color("435f4a") if box.has_point(g.get_local_mouse_position()) else Color("273e39"))
		g.draw_texture_rect(g.camp.art.portrait(p),Rect2(o+Vector2(10,105),Vector2(40,40)),false)
		royal.label(g,o+Vector2(54,121),"%s %s · %d años"%[role,p.first_name,p.age],g.TEXT,171,12)
		g._text(o+Vector2(54,138),"En el cargo desde el año %d   ›"%(1+s.since/Realms.YEAR),color,11)
	else: g._text(o+Vector2(10,128),"Sin residentes adultos",g.DIM)
	if cap!=i and r.seats[cap].leader>=0:
		var ruler:Town.Person=g.town.people[r.seats[cap].leader]
		_button(g,"monarch",Rect2(o+Vector2(10,150),Vector2(222,21)),"Corona · "+ruler.first_name+" en "+Realms.place_name(cap)+"   ›")
	elif r.court.active:
		var law:String=r.court.LAWS[r.court.houses[i].law] if r.crown(i) or g.town.lodge>=0 else "Elecciones cada 8 años"
		royal.label(g,o+Vector2(10,165),law,g.DIM,150)
		_button(g,"court",Rect2(o+Vector2(167,150),Vector2(65,21)),"Corte ›",true)
	else:
		g._text(o+Vector2(10,165),"Sucesión familiar o elección" if r.crown(i) else "Elecciones cada 8 años",g.DIM,11)
	g._text(o+Vector2(10,190),"Diplomacia",g.GOLD,13)
	g._text(o+Vector2(169,190),"Reputación",g.DIM,10)
	var y:=204 if r.seats.size()>3 else 209
	var other:=active
	other.erase(i)
	if count<=4: relations_page=0
	if count>4:
		var total:=ceili(other.size()/3.)
		relations_page=clampi(relations_page,0,total-1)
		_button(g,"relations",Rect2(o+Vector2(102,174),Vector2(54,21)),"%d/%d  ›"%[relations_page+1,total])
	for j in other.slice(relations_page*3,relations_page*3+3):
		var link:Dictionary=r.ties[r.pair(i,j)]
		g._text(o+Vector2(10,y),Realms.place_name(j),g.sim.routes.towns[j].culture.livery,11)
		var status:String=g.sim.routes.strategy.relation(g.sim.routes,i,j)
		royal.label(g,o+Vector2(78,y),status,g.TEXT,117)
		g._text(o+Vector2(199,y),"%+d"%link.score,g.LEAF if link.score>=0 else Color("ff9278"),10)
		y+=14 if r.seats.size()>3 else 17
	if count==1:
		g._text(o+Vector2(10,y),"Sin otras aldeas. Las familias",g.DIM,11)
		g._text(o+Vector2(10,y+16),"pueden fundarlas al crecer.",g.DIM,11)
	g.draw_line(o+Vector2(10,237),o+Vector2(232,237),g.LINE)
	g._text(o+Vector2(10,258),"Crónica del valle",g.GOLD,13)
	if offset>0: _button(g,"newer",Rect2(o+Vector2(181,243),Vector2(23,20)),"‹")
	if offset+PAGE<r.history.size(): _button(g,"older",Rect2(o+Vector2(208,243),Vector2(23,20)),"›")
	for j in mini(PAGE,r.history.size()-offset):
		var text:=r.history[-1-offset-j].replace("(fallecimiento)","(relevo por muerte)").replace("(mudanza)","(tras mudanza)")
		var pt:=11
		while pt>8 and g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>222: pt-=1
		g._text(o+Vector2(10,279+18*j),text,g.TEXT if j==0 else g.DIM,pt)
	_button(g,"territory",Rect2(o+Vector2(10,370),Vector2(110,26)),"Ver fronteras",true)
	_button(g,"visit",Rect2(o+Vector2(124,370),Vector2(108,26)),"Visitar aldea")

func _milling(g,o:Vector2):
	var t:Town=g.town
	var m:=t.mill
	g.draw_line(o+Vector2(10,102),o+Vector2(232,102),g.LINE)
	g._text(o+Vector2(10,122),"Edificios y oficios",g.GOLD,14)
	g._text(o+Vector2(180,121),"%d de %d"%[m.completed,m.NAMES.size()],g.LEAF,11)
	var labels:=["Grano","Harina","Pan"]
	var stores:=[t.grain,m.flour,m.bread]
	var limits:=[t.grain_capacity(),m.capacity(),m.capacity()]
	for i in 3:
		var pt:=o+Vector2(10+i*75,132)
		g.draw_rect(Rect2(pt,Vector2(71,49)),Color("263e39"))
		var ink:Color=[g.GOLD,g.TEXT,g.LEAF][i]
		g._text(pt+Vector2(7,15),labels[i],ink,11)
		g._text(pt+Vector2(7,34),str(stores[i])+" / "+str(limits[i]),g.TEXT,12)
		g._bar(pt+Vector2(7,40),56,float(stores[i])/limits[i],ink)
	for i in m.NAMES.size():
		var pt:=o+Vector2(10,186+i*26)
		var key:String=m.LANDMARKS[i]
		var cost:Vector2i=m.COST[i]
		if i<m.sites.size():
			_button(g,key,Rect2(pt,Vector2(222,23)),m.NAMES[i]+"  ›",i==workshop_index)
			g._text(pt+Vector2(159,16),"Listo" if i<m.completed else "En obra",g.LEAF if i<m.completed else g.GOLD,10)
		else:
			g.draw_rect(Rect2(pt,Vector2(222,23)),Color("223834"))
			g._text(pt+Vector2(7,16),m.NAMES[i],g.DIM,11)
			g._text(pt+Vector2(109,16),"%d madera · %d piedra"%[cost.x,cost.y],g.DIM,10)
	var state:="Esperando cereal de reserva"
	if m.worker>=0:
		var p:=t.people[m.worker]
		state=p.first_name+" · "+p.activity()
		if not p.walking():
			var ticks:int=m.LABOR[m.completed] if p.task==Town.RAISE else (42 if p.task==Town.GRIND else 32)
			g._bar(o+Vector2(10,334),222,1.-float(p.remaining)/ticks,g.LEAF)
	elif m.sites.size()>m.completed: state="Se necesita un constructor"
	elif m.completed<m.NAMES.size():
		if m.completed==m.MANOR and t.tech.era()<3: state="Mansión · falta Fortificación"
		elif t.lodge<0: state="Falta la casa comunal"
		elif t.living.size()<8: state="Se necesitan ocho habitantes"
		elif t.fields.size()<(6 if m.completed==2 else 4): state="Se necesitan más cultivos"
		elif not t.tech.known(t.tech.LAMELLAR): state="Falta estudiar Ensamblaje"
		elif t.family.expected(t)>t.family.beds(t) or t.completed<t.huts.size(): state="Primero se terminan las viviendas"
		elif m.survey.project>=0: state="Buscando un solar con espacio"
		else: state="Reuniendo materiales"
	elif m.bread>=m.capacity(): state="Despensa llena"
	elif t.grain-t.held_grain>maxi(8,t.living.size()/3) or m.flour>0: state="A la espera de un trabajador"
	g._text(o+Vector2(10,329),state,g.GOLD,11)
	g._text(o+Vector2(10,347),"Molido %d   ·   Pan %d   ·   Comido %d"%[m.ground,m.baked,m.eaten],g.TEXT,10)
	g._text(o+Vector2(10,361),"%d campos    ·    %d madera    ·    %d piedra"%[t.fields.size(),t.stock.x,t.stock.y],g.DIM,10)
	_button(g,"districts",Rect2(o+Vector2(10,370),Vector2(111,26)),"Barrios y defensa")
	_button(g,"visit",Rect2(o+Vector2(125,370),Vector2(107,26)),"Visitar aldea")

func _population(g,o:Vector2,i:int,cap:int):
	var net=g.sim.routes
	var r:Realms=net.realms
	var row:Dictionary=net.census(cap)
	var local:Dictionary=net.census(i)
	var ink:Color=net.heraldry.visible(cap)
	var rebel:bool=net.strategy.rebellions.has(cap)
	_flag(g,o+Vector2(11,68),i)
	var title:String=("Rebelión de " if rebel else ("Imperio de " if r.court.active and r.court.houses[cap].empire else "Reino de "))+net.heraldry.kingdom_name(cap)
	royal.label(g,o+Vector2(40,78),title,Color("ff997d") if rebel else ink,128,13)
	if r.court.active: _button(g,"court",Rect2(o+Vector2(172,70),Vector2(60,24)),"Corte ›",true)
	var leader:int=r.seats[i].leader
	var who:String=g.town.people[leader].first_name if leader>=0 else "Sin titular"
	royal.label(g,o+Vector2(40,94),"Casa %s  ·  %s"%[Realms.place_name(i),who],g.DIM,128)
	g.draw_rect(Rect2(o+Vector2(10,103),Vector2(222,51)),Color("25423d"))
	for j in 3:
		var x:int=18+72*j
		g._text(o+Vector2(x,125),g.tags.amount([row.total,row.total-row.army,row.army][j]),ink if j==0 else g.TEXT,16)
		g._text(o+Vector2(x,143),["Habitantes","Civiles","Soldados"][j],g.DIM,10)
	var rows:=[["Población propia",row.own],["Población vasalla",row.total-row.own],
		["Soldados propios",row.own_army],["Soldados vasallos",row.army-row.own_army],
		["Capacidad militar",row.capacity],["Ciudades  ·  Aldeas","%d   ·   %d"%[row.cities,row.villages]]]
	for j in rows.size():
		g._text(o+Vector2(12,169+15*j),rows[j][0],g.LEAF if j==4 else g.DIM,11)
		g.draw_string(g.font,o+Vector2(154,169+15*j),str(rows[j][1]),HORIZONTAL_ALIGNMENT_RIGHT,74,11,g.TEXT)
	g.draw_line(o+Vector2(10,251),o+Vector2(232,251),g.LINE)
	var loyalty:int=net.campaign.loyalty(i)
	var status:="Sede de la corona" if cap==i else ("Lealtad %d/100 · %s"%[loyalty,"aporta tropas" if net.campaign.willing(r,i) else "rechaza la leva"])
	if rebel and cap==i: status="En armas contra "+Realms.place_name(net.strategy.rebellions[cap][0])
	g._text(o+Vector2(11,265),status,g.LEAF if loyalty>=40 and not rebel else Color("ff997d"),11)
	var note:="Población local %d · %d soldados"%[local.own,local.own_army]
	if i!=cap: note="%d hab. · %d tropas · Sirve a %s"%[local.own,local.own_army,Realms.place_name(r.lord(i))]
	g._text(o+Vector2(11,280),note,g.DIM,10)
	var houses:=r.branch(cap).filter(func(id):return net.inhabited(id))
	var pages:=maxi(1,ceili(houses.size()/2.))
	house_page=posmod(house_page,pages)
	g._text(o+Vector2(11,301),"Casas vasallas   ·   %d"%(houses.size()-int(cap in houses)),g.GOLD,12)
	if pages>1:
		_button(g,"houses_prev",Rect2(o+Vector2(179,286),Vector2(23,20)),"‹")
		_button(g,"houses_next",Rect2(o+Vector2(207,286),Vector2(23,20)),"›")
	for j in 2:
		var slot:=house_page*2+j
		if slot>=houses.size(): break
		var id:int=houses[slot]
		var label:="Corona" if id==cap else "%d %%"%net.campaign.loyalty(id)
		var rect:=Rect2(o+Vector2(10,310+j*27),Vector2(222,24))
		_button(g,"house"+str(id),rect,Realms.place_name(id),i==id)
		g.draw_rect(Rect2(rect.position,Vector2(3,24)),net.heraldry.visible(id))
		g._text(rect.position+Vector2(84,16),"%s hab."%g.tags.amount(net.census(id).own),g.TEXT,10)
		g._text(rect.position+Vector2(165,16),label,g.DIM,10)
	_button(g,"holdings",Rect2(o+Vector2(10,370),Vector2(111,26)),"Ver territorio")
	_button(g,"visit",Rect2(o+Vector2(125,370),Vector2(107,26)),"Visitar aldea")

func _land(g,o:Vector2):
	var net=g.sim.routes
	var grid:Land=net.territory
	var t:Town=g.town
	var id:=t.number
	var cap:=grid.crowns[id]
	var color:Color=net.heraldry.visible(cap)
	var area:=0
	var links:Array[int]=[]
	for i in grid.sizes.size():
		if grid.crowns[i]==cap and net.inhabited(i):
			area+=grid.sizes[i]
			if i!=id: links.append(i)
	var current:=grid.at(parcel)==id
	var c:=parcel if current else t.site.store
	var zone:=grid.zone(c) if grid.at(c)==id else -1
	var title:String=Land.Use.NAMES[zone] if zone>=0 else "Territorio abandonado"
	if zone>=0 and grid.contested(t.nav.index(c),net): title="Frontera en disputa"
	var contact:=Vector2i(id,t.tick)
	if last_contact!=contact:
		last_contact=contact
		disputed=0
		for k:int in grid.edges:
			if grid.owner(k)==id and grid.contested(k,net): disputed+=1
		for k in grid.patrols.get(id,{}):
			if not grid.edges.has(k): disputed+=1
	var delta:=grid.trend[id]
	var trend:="Estable"
	if delta>0: trend="Expansión"
	if delta<0: trend="Contracción"
	g.draw_line(o+Vector2(10,102),o+Vector2(232,102),g.LINE)
	g._text(o+Vector2(10,121),Realms.place_name(id),g.GOLD,14)
	g._text(o+Vector2(105,120),title,color,11)
	g.draw_rect(Rect2(o+Vector2(10,130),Vector2(222,50)),Color("233a37"))
	g.draw_rect(Rect2(o+Vector2(10,130),Vector2(3,50)),color)
	g._text(o+Vector2(20,150),"%d m²"%grid.sizes[id],g.TEXT,15)
	g._text(o+Vector2(117,149),trend,color,12)
	g._text(o+Vector2(20,169),"Dominio local",g.DIM,11)
	g._text(o+Vector2(117,169),"%+d m² por año"%delta,g.DIM,11)
	var ruler:int=net.realms.seats[cap].leader
	var leader:String=t.people[ruler].first_name if ruler>=0 else "Sin titular"
	var rows:=[["Gobernante",leader],["Familias",str(Land.Use.families(t))],
		["Construcciones",str(Land.Use.buildings(t))],["Era tecnológica",t.tech.ERAS[t.tech.era()]],
		["Influencia local",str(grid.strength(c)) if zone>=0 else "0"],["Área en disputa","%d m²"%disputed],["Territorio total","%d m²"%area]]
	for j in rows.size():
		g._text(o+Vector2(11,196+j*16),rows[j][0],g.DIM,11)
		g._text(o+Vector2(137,196+j*16),rows[j][1],g.TEXT,11)
	g.draw_line(o+Vector2(10,305),o+Vector2(232,305),g.LINE)
	g._text(o+Vector2(10,322),"Aldeas vinculadas   ·   %d"%links.size(),g.GOLD,11)
	if links.is_empty():
		g._text(o+Vector2(10,347),"Concejo independiente",g.DIM,11)
	else:
		var page:=link_page%ceili(links.size()/2.)
		linked=links.slice(page*2,page*2+2)
		for j in linked.size():
			var dest:int=links[page*2+j]
			_button(g,"linked"+str(j),Rect2(o+Vector2(10+96*j,330),Vector2(93,23)),Realms.place_name(dest)+" ›")
		if links.size()>2: _button(g,"links",Rect2(o+Vector2(204,330),Vector2(28,23)),"›")
	_button(g,"territory",Rect2(o+Vector2(10,370),Vector2(111,26)),"Atlas político")
	_button(g,"visit",Rect2(o+Vector2(125,370),Vector2(107,26)),"Visitar aldea")

func _links(g) -> Array[int]:
	var result:Array[int]=[]
	var net=g.sim.routes
	for e in net.links.size():
		var pair:Vector2i=net.links[e]
		if g.town.number==pair.x or g.town.number==pair.y: result.append(e)
	return result

func visit_fort(g):
	var w=g.town.works
	var game=g.get_parent()
	if gate_index<0 and not w.gates.is_empty(): gate_index=maxi(0,w.alarm)
	if gate_index>=0: game.view_landmark("gate")
	elif w.job!=w.IDLE: game.view_landmark("work")
	else:
		var links:=_links(g)
		if links.is_empty(): game.view_landmark("village")
		else:
			road_index=links[0]
			game.view_landmark("road")

func _forts(g,o:Vector2):
	var net=g.sim.routes
	var t:Town=g.town
	var w:=t.works
	var links:=_links(g)
	g.draw_line(o+Vector2(10,102),o+Vector2(232,102),g.LINE)
	g._text(o+Vector2(10,120),"Caminos y murallas",g.GOLD,13)
	if not links.is_empty():
		var e:=road_index if road_index in links else links[0]
		var pair:Vector2i=net.links[e]
		var total:=w.blocks(net.roads[e])
		var finished:=0
		for j in total:
			if t.nav.built.get(Vector2i(e,j),false): finished+=1
		var other:=Realms.place_name(pair.x+pair.y-t.number)
		_button(g,"road",Rect2(o+Vector2(10,128),Vector2(222,23)),"Hacia "+other+"   ›")
		g._text(o+Vector2(156,143),"%d/%d tramos"%[finished,total],g.LEAF,10)
		g._bar(o+Vector2(10,155),222,float(finished)/total,g.GOLD)
		g._text(o+Vector2(10,174),("%d caminos" %links.size() if links.size()>1 else "1 camino")+"   ·   Velocidad +25 %",g.DIM,10)
	else:
		g._text(o+Vector2(10,145),"Sin conexión terrestre",g.TEXT,11)
		g._text(o+Vector2(10,165),"Hace falta otra plaza accesible.",g.DIM,10)
	g._text(o+Vector2(10,196),"Puertas",g.GOLD,12)
	g._text(o+Vector2(120,195),"1 torre de vigía" if t.wards.towers.size()==1 else "%d torres de vigía"%t.wards.towers.size(),g.DIM,10)
	for i in w.gates.size():
		var gate:=w.gates[i]
		var title:String=["En obra","Empalizada","Muralla"][gate.level]
		if not w.portal(i): title="Paso cubierto"
		var status:="Abierta"
		if gate.level==0: status="Cimientos"
		elif gate.damaged: status="Dañada"
		elif w.alarm==i and t.nav.barred.has(gate.cell): status="Cerrada"
		var pt:=o+Vector2(10,203+i*26)
		_button(g,"gate"+str(i),Rect2(pt,Vector2(222,23)),str(i+1)+"   "+title+"   ›",i==gate_index)
		g._text(pt+Vector2(125,15),"%d m"%w.length(gate),g.DIM,10)
		g._text(pt+Vector2(164,15),status,g.LEAF if status=="Abierta" else g.GOLD,10)
	if w.gates.is_empty():
		g._text(o+Vector2(10,219),"Todavía sin murallas",g.TEXT,11)
		g._text(o+Vector2(10,238),"Requieren patio de armas, ensamblaje",g.DIM,10)
		g._text(o+Vector2(10,253),"y un acceso con suelo libre.",g.DIM,10)
	g.draw_line(o+Vector2(10,284),o+Vector2(232,284),g.LINE)
	if w.job!=w.IDLE:
		_button(g,"work",Rect2(o+Vector2(10,291),Vector2(222,23)),w.NAME[w.job]+"   ›")
		var label:="En espera"
		if w.worker>=0:
			var p:=t.people[w.worker]
			label=p.first_name
			g._bar(o+Vector2(10,317),222,1.-float(p.remaining)/w.LABOR[w.job],g.LEAF)
		g._text(o+Vector2(164,306),label,g.GOLD,10)
	elif w.alarm>=0 and (net.leg==net.OUT or net.strategy.siege(t.number)):
		g._text(o+Vector2(10,307),"Alerta   ·   %d defensores convocados"%(net.strategy.siege(t.number).get("defenders",net.campaign.defenders).size()),Color("ffac80"),11)
	else: g._text(o+Vector2(10,307),"Sin obras en curso",g.DIM,11)
	g._text(o+Vector2(10,339),"%d %s    ·    %d %s"%[w.sieges,"asedio" if w.sieges==1 else "asedios",w.breaches,"brecha" if w.breaches==1 else "brechas"],g.TEXT,11)
	g._text(o+Vector2(10,357),"%d %s    ·    %d %s"%[w.repairs,"reparación" if w.repairs==1 else "reparaciones",w.sections.size(),"tramo propio" if w.sections.size()==1 else "tramos propios"],g.DIM,10)
	_button(g,"districts",Rect2(o+Vector2(10,370),Vector2(111,26)),"Barrios y defensa")
	_button(g,"visit",Rect2(o+Vector2(125,370),Vector2(107,26)),"Visitar aldea")

func _districts(g,o:Vector2):
	var t:Town=g.town
	var w:=t.wards
	var tech:=t.tech
	g.draw_line(o+Vector2(10,102),o+Vector2(232,102),g.LINE)
	g._text(o+Vector2(10,120),"Barrios y defensa",g.GOLD,13)
	g._text(o+Vector2(157,119),tech.ERAS[tech.era()],g.LEAF,11)
	_button(g,"neighborhood",Rect2(o+Vector2(10,128),Vector2(222,22)),"%d camas  ·  %d campos  ·  Afueras ›"%[t.family.beds(t),t.fields.size()])
	if w.wells.is_empty(): g._text(o+Vector2(10,172),"Sin pozo",g.DIM,11)
	else: _button(g,"well",Rect2(o+Vector2(10,156),Vector2(108,22)),"Pozos  %d  ›"%w.wells.size() if well_index<0 else "Pozo %d/%d   ›"%[well_index+1,w.wells.size()])
	if w.towers.is_empty(): g._text(o+Vector2(128,172),"Sin torre",g.DIM,11)
	else: _button(g,"tower",Rect2(o+Vector2(123,156),Vector2(109,22)),"Torres  %d  ›"%w.towers.size() if tower_index<0 else "Torre %d/%d   ›"%[tower_index+1,w.towers.size()])
	g._text(o+Vector2(10,194),"Del pozo   ·   %d bebidas   ·   %d riegos"%[w.draws,w.irrigated],g.DIM,10)
	if w.yard!=Town.Site.NONE:
		_button(g,"yard",Rect2(o+Vector2(10,203),Vector2(222,23)),"Patio de armas   ·   Ir al patio ›",true)
	else: g._text(o+Vector2(10,219),"Patio pendiente de construcción",g.GOLD,11)
	g._text(o+Vector2(10,241),"%d prácticas   ·   %d disparos en batalla"%[w.drills,w.volleys],g.DIM,10)
	g.draw_line(o+Vector2(10,249),o+Vector2(232,249),g.LINE)
	g._text(o+Vector2(10,265),"Tropa",g.GOLD,11)
	g._text(o+Vector2(109,265),"En uso",g.GOLD,10)
	g._text(o+Vector2(157,265),"Arsenal total",g.GOLD,10)
	for j in 3:
		var k:int=[2,3,0][j]
		var p:=o+Vector2(17,281+j*19)
		if j==0:
			g.draw_polyline(PackedVector2Array([p+Vector2(-5,-6),p+Vector2(2,-4),p+Vector2(4,0),p+Vector2(2,4),p+Vector2(-5,6)]),g.GOLD,2.)
			g.draw_line(p+Vector2(-5,-6),p+Vector2(-5,6),g.DIM)
			g.draw_line(p+Vector2(-5,0),p+Vector2(7,0),g.TEXT)
		else:
			g.draw_line(p+Vector2(-5,6),p+Vector2(5,-6),g.TEXT if j==1 else g.GOLD,2.)
			if j==1: g.draw_line(p+Vector2(-5,-1),p+Vector2(1,5),g.GOLD,2.)
			else: g.draw_rect(Rect2(p+Vector2(3,-6),Vector2(4,4)),g.TEXT)
		g._text(p+Vector2(13,4),["Arqueros","Caballeros","Lanceros"][j],g.TEXT,11)
		g._text(p+Vector2(104,4),str(tech.holders(k).size()),g.LEAF,11)
		g._text(p+Vector2(140,4),("%d "%tech.total(k)+tech.ITEMS[k].to_lower()+("s" if tech.total(k)!=1 else "")) if tech.unlocked(k) else "Sin estudiar",g.DIM,10)
	var next:="Herramientas de oficio   +%d %%"%(5*maxi(0,tech.era()-1))
	if t.depot<0: next="Los pozos necesitan un almacén"
	elif w.wells.is_empty(): next="Pozo · 3 madera y 3 piedra"
	elif w.yard==Town.Site.NONE: next="Patio · Casa comunal, sílex y materiales"
	elif not tech.known(tech.LAMELLAR): next="Ensamblaje desbloquea arcos y torres"
	elif not tech.known(tech.DRILL): next="Formaciones desbloquea las espadas"
	g._text(o+Vector2(10,343),next,g.LEAF,10)
	g._text(o+Vector2(10,359),"Corazas %d   ·   En uso %d"%[tech.total(1),tech.armor.size()],g.DIM,10)
	_button(g,"forts",Rect2(o+Vector2(10,370),Vector2(110,26)),"Murallas ›")
	_button(g,"milling",Rect2(o+Vector2(124,370),Vector2(108,26)),"Molino y pan ›")

func _culture(g,o:Vector2):
	var t:Town=g.town
	var c:=t.culture
	var tint:Color=c.COLORS[c.group].lightened(.42) if c.group>=0 else g.DIM
	var card:=o+Vector2(10,108)
	g.draw_rect(Rect2(card,Vector2(222,50)),Color("263e39"))
	g.draw_rect(Rect2(card,Vector2(3,50)),tint)
	g._text(card+Vector2(10,19),c.nombre(),g.GOLD,14)
	g._text(card+Vector2(10,37),c.STYLES[c.style],g.TEXT,11)
	for i in 3:
		var pt:=card+Vector2(164+i*16,29-i*4)
		g.draw_rect(Rect2(pt,Vector2(12,11+i*4)),tint if i<=c.style else g.LINE)
		for j in 5:
			g.draw_rect(Rect2(pt+Vector2(j-2,-1-j*2),Vector2(16-j*2,2)),g.GOLD if i<=c.style else g.LINE)
		g.draw_rect(Rect2(pt+Vector2(4,4+i*4),Vector2(4,7)),g.INK)
	g._text(o+Vector2(10,179),"Creencia",g.DIM,11)
	g._text(o+Vector2(82,179),c.creencia(),g.TEXT,12)
	g._text(o+Vector2(10,198),"Rito",g.DIM,11)
	g._text(o+Vector2(82,198),c.rito(),g.TEXT,11)
	g._text(o+Vector2(10,221),"Devoción  %d %%"%c.devotion,g.LEAF,11)
	g._text(o+Vector2(130,221),"%d ceremonias"%c.rites,g.DIM,11)
	g._bar(o+Vector2(10,228),222,c.devotion*.01,g.LEAF)
	var hint:="Las costumbres nacen en la aldea."
	if t.depot<0: hint="El culto surge al abrir el almacén."
	elif c.fire==c.NONE: hint="La fogata necesita madera y piedra."
	elif c.last_rite>=0: hint="Última ceremonia en el año %d"%(1+c.last_rite/t.Family.YEAR)
	g._text(o+Vector2(10,250),hint,g.DIM,10)
	g.draw_line(o+Vector2(10,262),o+Vector2(232,262),g.LINE)
	g._text(o+Vector2(10,283),"Lugares de la aldea",g.GOLD,13)
	var owner:Town=t.crossing.landmark(t,g.sim.routes)
	var available:=[c.fire!=c.NONE,c.statue!=c.NONE,c.dock!=c.NONE,owner.crossing.exists()]
	for j in 4:
		var rect:=Rect2(o+Vector2(10+j%2*113,294+j/2*33),Vector2(109,29))
		var title:String=["Fogata","Estatua","Muelle","Puente"][j]
		if j==3 and not owner.crossing.gaps.is_empty():
			title="Puente en llamas" if owner.crossing.burning() else "Puente cortado"
		elif j==3 and owner.crossing.seaway:
			var work:=owner.crossing.seaway
			if work.broken: title="Puente roto"
			elif not work.complete(): title="Puente %d %%" % (100*(work.laid.x+work.laid.y)/owner.crossing.length())
		if available[j]:
			_button(g,["fire","statue","dock","bridge"][j],rect,title,true)
			g._text(rect.position+Vector2(92,18),"›",g.GOLD,14)
		else:
			g.draw_rect(rect,Color("233632"))
			g._text(rect.position+Vector2(7,18),title+"  ·  pendiente",g.DIM,9)
	_button(g,"village",Rect2(o+Vector2(10,366),Vector2(222,27)),"Vista de la aldea")

func _technology(g,o:Vector2):
	var t:Town=g.town
	var tech:=t.tech
	var title:="Avances  %d / 5"%tech.progress.count(100)
	g._text(o+Vector2(10,117),title,g.GOLD,13)
	g._text(o+Vector2(174,116),"Año %d"%(1+t.family.clock/Realms.YEAR),g.DIM,10)
	for k in tech.progress.size():
		var y:=136+k*24
		var color:Color=g.LEAF if tech.known(k) else (g.GOLD if tech.project==k else g.DIM)
		g._text(o+Vector2(10,y),tech.NAMES[k],color,11)
		var effect:String=tech.EFFECTS[k]
		if tech.project==k: effect="Estudio   %d %%"%tech.progress[k]
		g._text(o+Vector2(127,y),effect,color,10)
		g._bar(o+Vector2(10,y+4),222,tech.progress[k]*.01,color)
	g._text(o+Vector2(10,261),"Arsenal",g.GOLD,13)
	g._text(o+Vector2(80,261),"%d madera   ·   %d piedra"%[t.stock.x,t.stock.y],g.DIM,10)
	for k in 2:
		var pos:=o+Vector2(10+113*k,270)
		g.draw_rect(Rect2(pos,Vector2(109,43)),Color("263f39"))
		var icon:Array=[4,14,14,31,4,4,4,4,4,4,4] if k==0 else [99,119,127,62,62,62,62,62,127]
		for y in icon.size():
			for x in 7:
				if icon[y]&(1<<x):
					var tint:=Color("dfae69") if y%3 else Color("ae6f43")
					if k==0 and y<4: tint=Color("c1d8cb")
					g.draw_rect(Rect2(pos+Vector2(5+x*2,10+y*2),Vector2(2,2)),tint)
		g._text(pos+Vector2(23,17),"%s  %d"%[tech.ITEMS[k]+"s",tech.total(k)],g.TEXT,11)
		var issued:=tech.spears.size() if k==0 else tech.armor.size()
		g._text(pos+Vector2(23,33),"En uso  %d"%issued if tech.known(k) else "Sin estudiar",g.DIM,10)
	var work:="Reservas completas"
	if t.lodge<0: work="Hace falta la casa comunal"
	elif tech.order>=0: work=t.people[t.trades.crafter].first_name+(" fabrica un " if tech.order==2 else " fabrica una ")+tech.ITEMS[tech.order].to_lower()
	elif not tech.known(0): work="Pendiente de talla de sílex"
	elif tech.total(0)<tech.CAP or tech.total(1)<tech.CAP: work="Taller a la espera de recursos o personal"
	g._text(o+Vector2(10,332),work,g.TEXT,10)
	_button(g,"districts",Rect2(o+Vector2(10,340),Vector2(222,23)),"Arcos %d   ·   Espadas %d   ·   Ver patio ›"%[tech.total(2),tech.total(3)],true)
	g.draw_line(o+Vector2(10,373),o+Vector2(232,373),g.LINE)
	var memorial:="Caídos en batalla   %d"%tech.fallen.size()
	if not tech.fallen.is_empty():
		var last:=t.people[tech.fallen[-1]]
		memorial+="   ·   %s, año %d"%[last.first_name,1+last.died/Realms.YEAR]
	g._text(o+Vector2(10,393),memorial,Color("ffc4a2"),11)

func _army(g,o:Vector2,i:int):
	var net=g.sim.routes
	var war=net.campaign
	var t:Town=g.town
	_button(g,"list",Rect2(o+Vector2(119,282),Vector2(113,22)),"Ver soldados ›",true)
	var available:int=war.recruits(t,t.living.size()).size()
	var serving:int=net.census(i).own_army
	g._text(o+Vector2(10,115),"En filas  %d    ·    Disponibles  %d"%[serving,available],g.TEXT,11)
	var clock:=t.family.clock
	var years:=maxi(0,ceili(float(war.truce[i]-clock)/Realms.YEAR))
	g._text(o+Vector2(10,134),"Grano libre  %d    ·    Tregua  %d años"%[t.grain-t.held_grain,years],g.DIM,11)
	var independent:bool=net.realms.seats[i].capital==i
	var status:="Sede soberana" if independent else "Lealtad a la corona  %d %%"%war.loyalty(i)
	g._text(o+Vector2(10,155),status,g.LEAF,11)
	if not independent: g._bar(o+Vector2(10,161),222,war.loyalty(i)*.01,g.LEAF)
	g.draw_line(o+Vector2(10,174),o+Vector2(232,174),g.LINE)
	var active:bool=net.mode==net.WAR
	var heading:="En guerra" if net.strategy.at_war(net.realms.seats[i].capital) else "Sin campaña activa"
	if active:
		heading=["Movilización","En marcha","Regreso"][net.leg]
		if war.battle_at>=0: heading="Batalla"
	g._text(o+Vector2(10,196),heading,g.GOLD,14)
	g._text(o+Vector2(172,195),"Año %d"%(1+clock/Realms.YEAR),g.DIM,10)
	if active:
		var p:Town.Person=t.people[net.party[0]]
		var a:int=net.origin
		var b:int=net.dest
		g._text(o+Vector2(10,216),"%s  →  %s"%[Realms.place_name(a),Realms.place_name(b)],g.TEXT,12)
		var force:="%d en marcha   ·   %d defensores"%[net.party.size(),war.defenders.size()]
		if net.leg==net.GATHER: force="%d convocados en "%net.party.size()+("el patio" if net.towns[a].wards.yard!=Town.Site.NONE else "la plaza")
		elif net.leg==net.BACK: force="%d regresan a %s"%[net.party.size(),Realms.place_name(a)]
		g._text(o+Vector2(10,234),force,g.DIM,11)
		var progress:=0.
		if war.battle_at>=0: progress=float(t.tick-war.battle_at)/war.BATTLE
		elif net.leg!=net.GATHER:
			for id in net.party:
				var person:Town.Person=t.people[id]
				progress+=(person.waypoint-1+person.travel)/maxi(1,person.path.size()-1)/net.party.size()
		g._bar(o+Vector2(10,243),222,progress,Color("ed965b"))
		_button(g,"follow",Rect2(o+Vector2(10,256),Vector2(108,23)),"Seguir a "+p.first_name,true)
	elif net.strategy.at_war(net.realms.seats[i].capital):
		var ready:bool=net.campaign.willing(net.realms,i)
		g._text(o+Vector2(10,219),"Leva disponible" if ready else "Leva rechazada · defensa local",g.TEXT,11)
		g._text(o+Vector2(10,237),"Capacidad de la corona · %d"%net.census(net.realms.seats[i].capital).capacity,g.DIM,11)
		_button(g,"report",Rect2(o+Vector2(10,256),Vector2(108,23)),"Ver frentes ›",true)
	else:
		g._text(o+Vector2(10,219),"Para marchar hacen falta rivales,",g.TEXT,11)
		g._text(o+Vector2(10,237),"tres adultos y grano de reserva.",g.TEXT,11)
		g._text(o+Vector2(10,271),"En espera",g.DIM,11)
	_button(g,"districts",Rect2(o+Vector2(121,256),Vector2(111,23)),"Barrios y defensa ›")
	g._text(o+Vector2(10,299),"Balance del valle",g.GOLD,12)
	g._text(o+Vector2(10,316),"Guerras %d   ·   Conquistas %d"%[war.wars,war.conquests],g.TEXT,11)
	var dead:=0
	for town in net.towns: dead+=town.tech.fallen.size()
	g._text(o+Vector2(10,334),"Rebeliones %d   ·   Bajas %d"%[war.revolts,dead],g.TEXT,11)
	if war.last_result!="":
		var pt:=10
		while pt>8 and g.font.get_string_size(war.last_result,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>222: pt-=1
		g._text(o+Vector2(10,353),war.last_result,g.LEAF,pt)
	_button(g,"territory",Rect2(o+Vector2(10,370),Vector2(110,26)),"Ver fronteras",true)
	_button(g,"visit",Rect2(o+Vector2(124,370),Vector2(108,26)),"Visitar aldea")

func _roster(g,o:Vector2,cap:int):
	var net=g.sim.routes
	var units:Array[Town.Person]=[]
	var count:=[0,0,0,0,0,0,0,0,0]
	var fallen:=0
	var ready:=0
	var deployed:=0
	var defense:=0
	for j in net.realms.seats.size():
		if net.realms.seats[j].capital!=cap: continue
		var t:Town=net.towns[j]
		fallen+=t.tech.fallen.size()
		for p in t.living:
			if not p.service.unit or p.service.health==0: continue
			units.append(p)
			count[p.service.unit]+=1
			if net.strategy.deployed.has(p.id):
				if p.task==Town.MEET and net.strategy.deployed[p.id].origin!=j: defense+=1
				else: deployed+=1
			elif net.mode==net.WAR and p.id in net.party: deployed+=1
			elif p.id in net.campaign.defenders or p.service.post in [1,3,4,5]: defense+=1
			elif p.service.health>=55 and net.campaign.willing(net.realms,j): ready+=1
	var active:bool=net.mode==net.WAR and net.leg!=net.BACK
	var title:="En paz"
	if net.strategy.at_war(cap):
		active=true
		var assigned:=PackedStringArray()
		for w in net.strategy.wars.values():
			if cap in net.strategy.members(w): assigned.append("#"+str(w.id))
		title="En guerra   ·   "+", ".join(assigned)
	elif active:
		title=("Batalla" if net.campaign.battle_at>=0 else "Campaña")+" · "+Realms.place_name(net.origin)+" → "+Realms.place_name(net.dest)
	g.draw_line(o+Vector2(10,101),o+Vector2(232,101),g.LINE)
	g._text(o+Vector2(10,116),title,Color("ffac80") if active else g.LEAF,12)
	g._text(o+Vector2(10,135),"%d soldados   ·   %d disponibles   ·   %d bajas"%[units.size(),ready,fallen],g.TEXT,11)
	g._text(o+Vector2(10,151),"%d desplegados   ·   %d defensores"%[deployed,defense],g.TEXT,11)
	g._text(o+Vector2(10,169),"Arqueros %d   ·   Espadas %d   ·   Lanzas %d"%[count[2],count[1],count[3]],g.GOLD,10)
	g._text(o+Vector2(10,183),"Guardias %d   ·   Escuderos %d   ·   Caballeros %d"%[count[6],count[4],count[5]],g.DIM,10)
	g._text(o+Vector2(10,197),"Comandantes %d   ·   Generales %d"%[count[7],count[8]],g.DIM,10)
	var pages:=maxi(1,ceili(units.size()/3.))
	squad=clampi(squad,0,pages-1)
	if units.is_empty():
		g._text(o+Vector2(11,238),"Sin efectivos. El consejo recluta",g.TEXT,11)
		g._text(o+Vector2(11,255),"al crecer la población adulta.",g.TEXT,11)
	for row in 3:
		var ix:=squad*3+row
		if ix>=units.size(): break
		var p:=units[ix]
		var s:=p.service
		var at:=o+Vector2(9,204+row*53)
		var box:=Rect2(at,Vector2(224,51))
		buttons["unit"+str(p.id)]=box
		g.draw_rect(box,Color("435f4a") if box.has_point(g.get_local_mouse_position()) else Color("263f39"))
		g.draw_texture_rect(g.camp.art.portrait(p),Rect2(at+Vector2(1,3),Vector2(41,41)),false)
		g._text(at+Vector2(43,14),p.first_name+" · "+Town.Army.UNITS[s.unit]+("  #"+str(net.strategy.deployed[p.id].war) if net.strategy.deployed.has(p.id) else "  ›"),g.TEXT,11)
		g._text(at+Vector2(43,29),s.pieces(p.gear).replace("coraza y casco","coraza/casco"),g.DIM,10)
		g._text(at+Vector2(43,43),"%d exp.   Moral %d   Salud %d"%[s.xp,s.morale,s.health],g.GOLD,10)
		g._bar(at+Vector2(5,44),32,s.condition*.01,g.LEAF)
	_button(g,"report",Rect2(o+Vector2(9,371),Vector2(116,24)),"Parte de guerra ›",true)
	if squad>0: _button(g,"prev",Rect2(o+Vector2(132,371),Vector2(26,24)),"‹")
	g._text(o+Vector2(164,388),"%d / %d"%[squad+1,pages],g.TEXT,10)
	if squad+1<pages: _button(g,"next",Rect2(o+Vector2(206,371),Vector2(26,24)),"›")
