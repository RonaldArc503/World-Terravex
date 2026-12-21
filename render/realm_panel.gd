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
var military:=false
var technology:=false
var culture:=false
var districts:=false
var well_index:=-1
var tower_index:=-1
var buttons:Dictionary={}
var pins:Dictionary={}

func select(g,i:int):
	if i<0 or i>=g.sim.routes.realms.seats.size(): return
	var keep:=military
	var tech:=technology
	var local:=culture
	var neighborhood:=districts
	g.select_town(i)
	military=keep
	technology=tech
	culture=local
	districts=neighborhood
	if districts: g.get_parent().view_landmark("yard" if g.town.wards.yard!=Town.Site.NONE else "village")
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
			"districts": game.command(KEY_8)
			"well","tower","yard","neighborhood","bridge","fire","statue","dock","village":
				if action=="well": well_index=(well_index+1)%g.town.wards.wells.size()
				if action=="tower": tower_index=(tower_index+1)%g.town.wards.towers.size()
				game.view_landmark(action)
				g.queue_redraw()
			"military","technology","government","culture":
				if (culture or districts) and action!="culture": game._frame_routes()
				districts=false
				culture=action=="culture"
				if culture: game.view_landmark("village")
				military=action=="military"
				technology=action=="technology"
				g.queue_redraw()
			"follow": game.follow_party()
			"close","visit": game._camp_focus()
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
			_: select(g,action)
		return
	for i in pins:
		if pins[i].has_point(pos): select(g,i)

func _flag(g,pos:Vector2,id:int):
	g.draw_rect(Rect2(pos+Vector2(-1,-1),Vector2(22,24)),g.INK)
	g.draw_rect(Rect2(pos,Vector2(20,22)),CLOTH[id])
	g.draw_rect(Rect2(pos,Vector2(20,2)),Realms.COLORS[id])
	for y in 7:
		for x in 7:
			if SIGILS[id][y]&(64>>x):
				g.draw_rect(Rect2(pos+Vector2(3+x*2,4+y*2),Vector2(2,2)),Realms.COLORS[id])
	for x in 10:
		g.draw_rect(Rect2(pos+Vector2(x*2,21),Vector2(2,mini(x,9-x)+1)),CLOTH[id])

func map(g):
	pins.clear()
	if culture or districts: return
	var r:Realms=g.sim.routes.realms
	var net=g.sim.routes
	if net.mode==net.WAR and net.leg!=net.GATHER:
		var points:=PackedVector2Array()
		for step in net.roads[net.road(net.origin,net.dest)]:
			points.append(g.camera.unproject_position(g.town.point(Vector2i(step))+Vector3.UP*.2))
		g.draw_polyline(points,g.INK,4.)
		g.draw_polyline(points,Color("ef8158"),2.)
		for id in net.party:
			var p:Town.Person=g.town.people[id]
			var loc:Vector2=g.camera.unproject_position(p.current).round()
			g.draw_circle(loc,5.,g.INK)
			g.draw_circle(loc,3.,g.GOLD)
	for i in r.seats.size():
		var t:Town=g.sim.routes.towns[i]
		var at:Vector2=g.camera.unproject_position(t.point(t.site.store)).round()
		var cap:int=r.seats[i].capital
		var shade:Color=Realms.COLORS[cap]
		var tag:=Rect2(at+Vector2(-41,-38),Vector2(84,23))
		if tag.position.y<56: tag.position.y=at.y+10
		tag.position.x=clampf(tag.position.x,4,g.size.x-348)
		tag.position.y=clampf(tag.position.y,54,g.size.y-31)
		g.draw_line(at,tag.get_center(),g.INK,3.)
		g.draw_circle(at,5.,g.INK)
		g.draw_circle(at,3.,shade)
		g.draw_rect(tag.grow(1),shade if i==g.town.number else g.INK)
		g.draw_rect(tag,g.BASE)
		_flag(g,tag.position,cap)
		g._text(tag.position+Vector2(25,15),Realms.NAMES[i],shade,11)
		pins[i]=tag

func _button(g,action,box:Rect2,label:String,active:=false):
	buttons[action]=box
	var hover:=box.has_point(g.get_local_mouse_position())
	g.draw_rect(box,Color("527058") if hover else (Color("405b49") if active else Color("2c4541")))
	var small:=box.size.x<62 and box.position.y<42
	g._text(box.position+Vector2(4 if small else 7,15),label,g.GOLD if active else g.TEXT,10 if small else 11)

func draw(g):
	buttons.clear()
	var r:Realms=g.sim.routes.realms
	var o:=Vector2(g.size.x-254,12)
	var i:int=g.town.number
	g._panel(Rect2(o,Vector2(242,407)))
	_button(g,"government",Rect2(o+Vector2(5,6),Vector2(53,22)),"Gobierno",not military and not technology and not culture and not districts)
	_button(g,"military",Rect2(o+Vector2(60,6),Vector2(51,22)),"Ejércitos",military)
	_button(g,"technology",Rect2(o+Vector2(113,6),Vector2(60,22)),"Tecnología",technology)
	_button(g,"culture",Rect2(o+Vector2(175,6),Vector2(44,22)),"Cultura",culture)
	_button(g,"close",Rect2(o+Vector2(221,6),Vector2(16,22)),"×")
	var spacing:=56 if r.seats.size()>3 else 75
	for j in r.seats.size():
		_button(g,j,Rect2(o+Vector2(10+j*spacing,35),Vector2(spacing-2,22)),Realms.NAMES[j],i==j)
	if i>=r.seats.size():
		g._text(o+Vector2(10,90),"Los colonos siguen en camino.")
		return
	var s:Dictionary=r.seats[i]
	var cap:int=s.capital
	var color:Color=Realms.COLORS[cap]
	_flag(g,o+Vector2(12,69),cap)
	g._text(o+Vector2(42,79),r.title(i),color,14)
	g._text(o+Vector2(42,94),"%s   ·   %d habitantes"%[Realms.PEOPLES[i],g.town.living.size()],g.DIM,11)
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
		_army(g,o,i)
		return
	g._text(o+Vector2(179,78),"Año %d"%(1+g.town.family.clock/Realms.YEAR),g.DIM,10)
	if s.leader>=0:
		var p:Town.Person=g.town.people[s.leader]
		var role:String=("Reina" if p.female else "Rey") if r.crown(i) else "Portavoz"
		var box:=Rect2(o+Vector2(10,104),Vector2(222,42))
		buttons["leader"]=box
		g.draw_rect(box,Color("435f4a") if box.has_point(g.get_local_mouse_position()) else Color("273e39"))
		g.draw_texture_rect(g.camp.art.portrait(p),Rect2(o+Vector2(10,105),Vector2(40,40)),false)
		g._text(o+Vector2(54,121),"%s %s · %d años"%[role,p.first_name,p.age],g.TEXT,12)
		g._text(o+Vector2(54,138),"En el cargo desde el año %d   ›"%(1+s.since/Realms.YEAR),color,11)
	else: g._text(o+Vector2(10,128),"Sin residentes adultos",g.DIM)
	if cap!=i and r.seats[cap].leader>=0:
		var ruler:Town.Person=g.town.people[r.seats[cap].leader]
		_button(g,"monarch",Rect2(o+Vector2(10,150),Vector2(222,21)),"Corona · "+ruler.first_name+" en "+Realms.NAMES[cap]+"   ›")
	else:
		g._text(o+Vector2(10,165),"Sucesión familiar o elección" if r.crown(i) else "Elecciones cada 8 años",g.DIM,11)
	g._text(o+Vector2(10,190),"Diplomacia",g.GOLD,13)
	g._text(o+Vector2(169,190),"Reputación",g.DIM,10)
	var y:=204 if r.seats.size()>3 else 209
	for j in r.seats.size():
		if j==i: continue
		var link:Dictionary=r.ties[r.pair(i,j)]
		g._text(o+Vector2(10,y),Realms.NAMES[j],Realms.COLORS[j],11)
		var status: String="Mismo reino" if r.seats[j].capital==cap else r.tier(link.score)
		g._text(o+Vector2(78,y),status,g.TEXT,11)
		g._text(o+Vector2(199,y),"%+d"%link.score,g.LEAF if link.score>=0 else Color("ff9278"),10)
		y+=14 if r.seats.size()>3 else 17
	if r.seats.size()==1:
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
	_button(g,"military",Rect2(o+Vector2(10,370),Vector2(110,26)),"Ejércitos ›")
	_button(g,"visit",Rect2(o+Vector2(124,370),Vector2(108,26)),"Visitar aldea")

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
	var available:=[c.fire!=c.NONE,c.statue!=c.NONE,c.dock!=c.NONE,t.crossing.span!=Vector2i.ZERO]
	for j in 4:
		var rect:=Rect2(o+Vector2(10+j%2*113,294+j/2*33),Vector2(109,29))
		var title:String=["Fogata","Estatua","Muelle","Puente"][j]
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
	var available:int=war.recruits(t,6).size()
	var serving:int=net.party.size() if net.mode==net.WAR and i==net.origin else (war.defenders.size() if net.dest==i else 0)
	g._text(o+Vector2(10,115),"En filas  %d    ·    Disponibles  %d"%[serving,available],g.TEXT,11)
	var clock:=t.family.clock
	var years:=maxi(0,ceili(float(war.truce[i]-clock)/Realms.YEAR))
	g._text(o+Vector2(10,134),"Grano libre  %d    ·    Tregua  %d años"%[t.grain-t.held_grain,years],g.DIM,11)
	var independent:bool=net.realms.seats[i].capital==i
	var status:="Sede soberana" if independent else "Independencia  %d %%"%war.autonomy[i]
	g._text(o+Vector2(10,155),status,g.LEAF,11)
	if not independent: g._bar(o+Vector2(10,161),222,war.autonomy[i]*.01,g.LEAF)
	g.draw_line(o+Vector2(10,174),o+Vector2(232,174),g.LINE)
	var active:bool=net.mode==net.WAR
	var heading:="Sin campaña activa"
	if active:
		heading=["Movilización","En marcha","Regreso"][net.leg]
		if war.battle_at>=0: heading="Batalla"
	g._text(o+Vector2(10,196),heading,g.GOLD,14)
	g._text(o+Vector2(172,195),"Año %d"%(1+clock/Realms.YEAR),g.DIM,10)
	if active:
		var p:Town.Person=t.people[net.party[0]]
		var a:int=net.origin
		var b:int=net.dest
		g._text(o+Vector2(10,216),"%s  →  %s"%[Realms.NAMES[a],Realms.NAMES[b]],g.TEXT,12)
		var force:="%d en marcha   ·   %d defensores"%[net.party.size(),war.defenders.size()]
		if net.leg==net.GATHER: force="%d convocados en "%net.party.size()+("el patio" if net.towns[a].wards.yard!=Town.Site.NONE else "la plaza")
		elif net.leg==net.BACK: force="%d regresan a %s"%[net.party.size(),Realms.NAMES[a]]
		g._text(o+Vector2(10,234),force,g.DIM,11)
		var progress:=0.
		if war.battle_at>=0: progress=float(t.tick-war.battle_at)/war.BATTLE
		elif net.leg!=net.GATHER:
			for id in net.party:
				var person:Town.Person=t.people[id]
				progress+=(person.waypoint-1+person.travel)/maxi(1,person.path.size()-1)/net.party.size()
		g._bar(o+Vector2(10,243),222,progress,Color("ed965b"))
		_button(g,"follow",Rect2(o+Vector2(10,256),Vector2(108,23)),"Seguir a "+p.first_name,true)
	else:
		g._text(o+Vector2(10,219),"Para marchar hacen falta rivales,",g.TEXT,11)
		g._text(o+Vector2(10,237),"tres adultos y grano de reserva.",g.TEXT,11)
		g._text(o+Vector2(10,271),"En espera",g.DIM,11)
	_button(g,"districts",Rect2(o+Vector2(121,256),Vector2(111,23)),"Barrios y defensa ›")
	g._text(o+Vector2(10,299),"Balance del valle",g.GOLD,12)
	g._text(o+Vector2(10,316),"Guerras %d   ·   Conquistas %d"%[war.wars,war.conquests],g.TEXT,11)
	var dead:=0
	for town in net.towns: dead+=town.tech.fallen.size()
	g._text(o+Vector2(10,334),"Independencias %d   ·   Bajas %d"%[war.revolts,dead],g.TEXT,11)
	if war.last_result!="":
		var pt:=10
		while pt>8 and g.font.get_string_size(war.last_result,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>222: pt-=1
		g._text(o+Vector2(10,353),war.last_result,g.LEAF,pt)
	_button(g,"territory",Rect2(o+Vector2(10,370),Vector2(110,26)),"Ver fronteras",true)
	_button(g,"visit",Rect2(o+Vector2(124,370),Vector2(108,26)),"Visitar aldea")
