extends RefCounted

const Realms=preload("res://simulation/realms.gd")
const Town=Realms.Town
const SIGILS:=[
	[8,42,28,119,28,42,8],
	[1,15,29,58,116,104,16],
	[8,28,54,107,8,28,62]]
const CLOTH:=[Color("924427"),Color("246459"),Color("824151")]
const PAGE:=5
var offset:=0
var buttons:Dictionary={}
var pins:Dictionary={}

func select(g,i:int):
	if i<0 or i>=g.sim.routes.realms.seats.size(): return
	g.select_town(i)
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
	var r:Realms=g.sim.routes.realms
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
	g._text(box.position+Vector2(7,15),label,g.GOLD if active else g.TEXT,11)

func draw(g):
	buttons.clear()
	var r:Realms=g.sim.routes.realms
	var o:=Vector2(g.size.x-254,12)
	var i:int=g.town.number
	g._panel(Rect2(o,Vector2(242,407)))
	g._text(o+Vector2(10,22),"Reinos",g.GOLD,16)
	g._text(o+Vector2(85,21),"Año %d"%(1+g.town.family.clock/Realms.YEAR),g.LEAF,11)
	_button(g,"close",Rect2(o+Vector2(182,6),Vector2(50,21)),"Cerrar")
	for j in r.seats.size():
		_button(g,j,Rect2(o+Vector2(10+j*75,35),Vector2(72,22)),Realms.NAMES[j],i==j)
	if i>=r.seats.size():
		g._text(o+Vector2(10,90),"Los colonos siguen en camino.")
		return
	var s:Dictionary=r.seats[i]
	var cap:int=s.capital
	var color:Color=Realms.COLORS[cap]
	_flag(g,o+Vector2(12,69),cap)
	g._text(o+Vector2(42,79),r.title(i),color,14)
	g._text(o+Vector2(42,94),"%s   ·   %d habitantes"%[Realms.PEOPLES[i],g.town.living.size()],g.DIM,11)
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
	var y:=209
	for j in r.seats.size():
		if j==i: continue
		var link:Dictionary=r.ties[r.pair(i,j)]
		g._text(o+Vector2(10,y),Realms.NAMES[j],Realms.COLORS[j],11)
		var status: String="Mismo reino" if r.seats[j].capital==cap else r.tier(link.score)
		g._text(o+Vector2(78,y),status,g.TEXT,11)
		g._text(o+Vector2(199,y),"%+d"%link.score,g.LEAF if link.score>=0 else Color("ff9278"),10)
		y+=17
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
