extends RefCounted

const PAGES:=["Corona","Rasgos","Linaje","Pactos","Anales"]
const ROLES:=["Diplomacia","Mando militar","Administración"]
var page:=0
var offset:=0

func select(g,action:String):
	var net=g.sim.routes
	var r=net.realms
	var c=r.court
	var t=g.town
	match action:
		"court_back": offset=maxi(0,offset-1)
		"court_more": offset+=1
		"court_law":
			var h:Dictionary=c.houses[t.number]
			h.law=(h.law+1)%c.LAWS.size()
			c.councillors(r,t)
			c.record(r,t,"Nueva ley · "+c.LAWS[h.law])
		_:
			page=action.right(1).to_int()
			offset=0
	g.queue_redraw()

func label(g,pos:Vector2,value:String,color:Color,width:=218,size:=11):
	var text:=value
	while text.length()>2 and g.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		text=text.left(-2)+"…"
	g._text(pos,text,color,size)

func row(g,o:Vector2,y:int,title:String,value:String,ink:Color):
	label(g,o+Vector2(12,y),title,g.DIM,103)
	g.draw_string(g.font,o+Vector2(116,y),value,HORIZONTAL_ALIGNMENT_RIGHT,113,11,ink)

func _wrap(g,lines:Array,text:String,ink:Color):
	var line:=""
	for word in text.split(" ",false):
		var next:=line+" "+word if not line.is_empty() else word
		if g.font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>216:
			lines.append([line,ink])
			line=word
		else: line=next
	if not line.is_empty(): lines.append([line,ink])

func relations(g,cap:int,lines:Array):
	var n=g.sim.routes
	var r=n.realms
	var s=n.strategy
	for w in s.wars.values():
		if cap not in s.members(w): continue
		var who:int=w.get("initiator",w.participants[0])
		_wrap(g,lines,"En guerra · inició "+r.place_name(who),Color("ffab91"))
		_wrap(g,lines,w.objective,g.TEXT)
		var names:=PackedStringArray()
		for id in w.participants: names.append(r.place_name(id))
		_wrap(g,lines,", ".join(names),g.DIM)
	_wrap(g,lines,"Diplomacia de "+r.place_name(cap),g.GOLD)
	for j in r.seats.size():
		if j==cap or r.seats[j].capital!=j: continue
		var key:Vector2i=r.pair(cap,j)
		var state:String=s.relation(n,cap,j)
		var tint:Color=Color("ffab91") if s.enemies.has(key) else (g.LEAF if r.ties[key].score>=28 else g.TEXT)
		_wrap(g,lines,r.place_name(j)+" · "+state,tint)
		if r.court.accords.has(key):
			var pact:Dictionary=r.court.accords[key]
			if pact.until>0: _wrap(g,lines,"Vigente hasta el año "+str(pact.until/r.court.YEAR+1),g.DIM)
		if r.court.claims.has(Vector2i(cap,j)): _wrap(g,lines,r.court.claims[Vector2i(cap,j)],g.DIM)
	var count:int=n.census(cap).houses
	_wrap(g,lines,"Casas vasallas · "+str(count),g.GOLD)
	for j in r.branch(cap):
		if j==cap: continue
		_wrap(g,lines,"%s → %s · lealtad %d"%[r.place_name(j),r.place_name(r.lord(j)),n.campaign.loyalty(j)],g.TEXT)

func title(t,r,i:int,person) -> String:
	if not person: return "Vacante"
	if not r.crown(i) and (not r.court.active or t.lodge<0): return "Portavoz"
	if r.seats[i].capital!=i: return "Señora" if person.female else "Señor"
	if r.court.active and r.court.houses[i].empire: return "Emperatriz" if person.female else "Emperador"
	return "Reina" if person.female else "Rey"

func draw(panel,g,o:Vector2,i:int,cap:int):
	var net=g.sim.routes
	var r=net.realms
	var c=r.court
	var t=g.town
	var h:Dictionary=c.houses[i]
	var s:Dictionary=r.seats[i]
	var id:int=s.leader
	var person=t.people[id] if id>=0 else null
	var role:=title(t,r,i,person)
	panel._flag(g,o+Vector2(11,68),i)
	var heading:="%s %s · %d años"%[role,person.first_name,person.age] if person else "Trono vacante"
	label(g,o+Vector2(40,78),heading,g.GOLD,190,14)
	label(g,o+Vector2(40,94),"Dinastía "+c.family_name(r,t,h.dynasty),g.TEXT,190)
	for index in PAGES.size():
		panel._button(g,"court_"+str(index),Rect2(o+Vector2(7+46*index,103),Vector2(44,22)),PAGES[index],index==page)
	var pages:=1
	if page==0:
		var data:Dictionary=net.census(i)
		var since:int=s.since/c.YEAR+1
		var years:int=(t.family.clock-s.since)/c.YEAR
		label(g,o+Vector2(12,143),"Desde el año %d · %d en el poder"%[since,years] if person else "Sede vacante",g.DIM)
		label(g,o+Vector2(12,159),"%d habitantes  ·  %d soldados"%[data.total,data.army],g.TEXT)
		g.draw_rect(Rect2(o+Vector2(9,168),Vector2(224,23)),Color("294941"))
		label(g,o+Vector2(14,184),"Objetivo · "+h.aim,g.GOLD,213)
		var titles:=["Influencia","Legitimidad","Estabilidad","Satisfacción","Prestigio","Autoridad"]
		var values:=[h.influence,h.legitimacy,h.stability,h.approval,h.prestige,h.authority]
		for j in titles.size():
			var y:=206+j*16
			var value:int=values[j]
			var color:Color=g.LEAF if value>=55 else (g.GOLD if value>=30 else Color("ffab91"))
			row(g,o,y,titles[j],str(value),color)
			g.draw_rect(Rect2(o+Vector2(108,y-7),Vector2(86,5)),g.LINE)
			g.draw_rect(Rect2(o+Vector2(108,y-7),Vector2(roundi(.86*value),5)),color)
		row(g,o,307,"Sucesión",c.name_of(t,h.heir) if h.heir>=0 else "Sin heredero",g.TEXT)
		row(g,o,324,"Regencia" if h.regent>=0 else "Casas vasallas",c.name_of(t,h.regent) if h.regent>=0 else str(data.houses),g.TEXT)
		var rate:int=c.houses[r.lord(i)].tax
		row(g,o,341,"Tributo exigido" if cap==i else "Tributo al señor",str(rate)+" %",g.TEXT)
		row(g,o,358,"Prioridad",c.GOALS[h.goal],g.GOLD)
	elif page==1 and person:
		var traits:PackedByteArray=c.nobles[id].traits
		var types:=[]
		_wrap(g,types," · ".join(c.personality(traits)),g.GOLD)
		for j in types.size(): label(g,o+Vector2(12,141+j*14),types[j][0],g.GOLD)
		for j in traits.size():
			var column:=j/8
			var y:=190+21*(j%8)
			var x:=11+column*114
			var v:int=traits[j]
			label(g,o+Vector2(x,y),c.TRAITS[j],g.TEXT,82,10)
			g.draw_string(g.font,o+Vector2(x+82,y),str(v),HORIZONTAL_ALIGNMENT_RIGHT,22,10,g.GOLD)
			g.draw_rect(Rect2(o+Vector2(x,y+4),Vector2(103,3)),g.LINE)
			g.draw_rect(Rect2(o+Vector2(x,y+4),Vector2(v,3)),g.LEAF)
	elif page==2 and person:
		var titles:=["Origen","Madre","Padre","Pareja","Hijos","Heredero","Pretendiente","Regencia"]
		var values:=[r.place_name(c.nobles[id].origin),c.name_of(t,person.mother),c.name_of(t,person.father),c.name_of(t,person.partner),str(person.children.size()),c.name_of(t,h.heir),c.name_of(t,h.rival),c.name_of(t,h.regent)]
		for j in titles.size(): row(g,o,142+j*16,titles[j],"—" if values[j]=="Vacante" else str(values[j]),g.TEXT)
		g.draw_line(o+Vector2(10,263),o+Vector2(231,263),g.LINE)
		for j in 3: row(g,o,278+j*16,ROLES[j],c.name_of(t,h.council[j]),g.LEAF)
		if role!="Portavoz":
			panel._button(g,"court_law",Rect2(o+Vector2(11,323),Vector2(219,26)),"Cambiar ley · "+c.LAWS[h.law])
		else: label(g,o+Vector2(12,342),"Elecciones cada 8 años",g.DIM)
	elif page in [3,4]:
		var lines:=[]
		if page==3: relations(g,cap,lines)
		else:
			for j in range(h.log.size()-1,-1,-1):
				var event:Array=h.log[j]
				_wrap(g,lines,"Año %d · %s"%[event[0]/c.YEAR+1,c.name_of(t,event[1])],g.GOLD)
				_wrap(g,lines,event[2],g.TEXT)
				if lines.size()>(offset+1)*15: break
			if lines.is_empty(): _wrap(g,lines,"Sin decisiones registradas",g.DIM)
		pages=maxi(1,ceili(lines.size()/15.))
		offset=clampi(offset,0,pages-1)
		for j in mini(15,lines.size()-offset*15):
			var line:Array=lines[offset*15+j]
			label(g,o+Vector2(12,144+j*15),line[0],line[1])
	else: label(g,o+Vector2(12,148),"Sin titular en esta sede",g.DIM)
	g.draw_line(o+Vector2(10,365),o+Vector2(231,365),g.LINE)
	panel._button(g,"population",Rect2(o+Vector2(10,373),Vector2(62,23)),"‹ Censo")
	if person: panel._button(g,"leader",Rect2(o+Vector2(75,373),Vector2(60,23)),"Seguir")
	if pages>1:
		if offset>0: panel._button(g,"court_back",Rect2(o+Vector2(143,373),Vector2(25,23)),"‹")
		label(g,o+Vector2(177,389),str(offset+1),g.DIM,26)
		if offset+1<pages: panel._button(g,"court_more",Rect2(o+Vector2(206,373),Vector2(25,23)),"›")
