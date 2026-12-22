extends RefCounted

const Realms=preload("res://simulation/realms.gd")
const YEAR=Realms.YEAR
const RED:=Color("ff9b7b")
const TEAL:=Color("87d7cb")
const ROWS:=7
var troops:=preload("res://render/army_markers.gd").new()
var selected:=-1
var focus_revision:=0
var pulse_time:=3.
var clock:=0.
var announcements:Dictionary={}
var truces:Dictionary={}
var lines:=PackedStringArray()
var palette:=preload("res://render/alliance_palette.gd").new()

func tint(net,id:int) -> Color:
	return palette.colors[id] if palette.enabled and id<palette.colors.size() else net.territory.colors[id]

var tab:=""
var layers:={"allies":false,"enemies":false,"wars_map":false,"disputed":false,"columns":false}
var cursor:=0
var page:=0
var history:=false
var count:=0
var buttons:={}
var rows:=[]
var origin:=Vector2.ZERO
var boundaries:={}
var last_key:=Vector3i(-1,-1,-1)

func update(g,delta:float):
	clock+=delta
	pulse_time=minf(3.,pulse_time+delta)
	var n=g.sim.routes
	for k in n.strategy.transitions:
		for i in [k.x,k.y]:
			if n.strategy.transitions[k]:
				announcements[i]=clock+1.55
				truces.erase(i)
			else:
				announcements.erase(i)
				truces[i]=clock+3.
	n.strategy.transitions.clear()

func pulse() -> float:
	return .5-.5*cos(TAU*pulse_time) if selected>=0 and pulse_time<3. else 0.

func select(game,i:int) -> bool:
	if not layers.allies and not layers.enemies: return false
	var n=game.sim.routes
	if i<0 or i>=n.realms.seats.size(): return false
	selected=i
	pulse_time=0.
	focus_revision+=1
	game.political_view.sync(game.guide,0.)
	game.guide.queue_redraw()
	return true

func describe(n):
	lines.clear()
	var r=n.realms
	var cap:int=r.seats[selected].capital
	var categories:=[[],[],[],[],[],[]]
	for i in r.seats.size():
		var label:=Realms.place_name(i)
		if r.seats[i].capital!=i:
			if r.seats[i].capital==cap: categories[3].append(label)
			continue
		if cap==i: continue
		var key:Vector2i=r.pair(cap,i)
		if n.strategy.enemies.has(key): categories[1].append(label+" #"+str(n.strategy.enemies[key]))
		elif r.ties[key].score>=Realms.ALLY: categories[0].append(label)
		else: categories[2].append(label)
		if n.strategy.rebellions.has(i) and n.strategy.rebellions[i][0]==cap: categories[4].append(label)
		if r.court.accords.has(key) or n.strategy.treaties.get(key,0)>n.towns[0].family.clock: categories[5].append(label)
	lines.append(Realms.place_name(selected)+"   ·   Corona de "+Realms.place_name(cap))
	for j in [1,0,2,3,4,5] if layers.enemies else [0,1,2,3,4,5]:
		var title:String=["Aliados","En guerra","Neutrales","Vasallos","Rebeldes","Tratados"][j]
		if categories[j].is_empty():
			if j<2: lines.append("Sin aliados" if j==0 else "Sin enemigos activos")
			continue
		lines.append(title+"   ·   "+", ".join(categories[j]))

func overlay(g):
	if tab!="": return
	if layers.columns: troops.draw(g)
	if not (layers.allies or layers.enemies): return
	var pos:=Vector2(9,46)
	var body:=lines if selected>=0 else PackedStringArray(["Selecciona un reino en el mapa"])
	var box:=Rect2(pos,Vector2(202,body.size()*16+10))
	g._panel(box)
	for j in body.size():
		var color:Color=g.GOLD if j==0 else ((palette.FOE.lightened(.33) if layers.enemies else palette.SKY) if j==1 else g.TEXT)
		g.draw_string(g.font,pos+Vector2(8,16+j*16),body[j],HORIZONTAL_ALIGNMENT_LEFT,187,10,color)

func _point(g,i:int) -> Vector2:
	var t=g.sim.routes.towns[i]
	return g.camera.unproject_position(t.point(t.site.store)).round()

func map(g):
	if not true in layers.values(): return
	var n=g.sim.routes
	var s=n.strategy
	if layers.disputed:
		var grid=n.territory
		var key:=Vector3i(n.towns[0].tick/90,s.diplomacy_revision,grid.incursion_revision)
		if grid.n and key!=last_key:
			last_key=key
			boundaries.clear()
			for k in grid.edges:
				if grid.owner(k)<0 or not grid.contested(k,n): continue
				var cell:Vector2i=grid.cell(k)
				boundaries[k]=n.towns[0].point(cell)+Vector3.UP*.25
			for k in grid.incursions:
				boundaries[k]=n.towns[0].point(grid.cell(k))+Vector3.UP*.25
		for pos in boundaries.values():
			if g.camera.is_position_in_frustum(pos):
				g.draw_rect(Rect2(g.camera.unproject_position(pos).round(),Vector2(4,4)),Color("ffac60cf"))
	if layers.wars_map:
		for k:Vector2i in s.enemies:
			var a:=_point(g,k.x)
			var b:=_point(g,k.y)
			g.draw_line(a,b,Color("7c3028"),3.)
			g.draw_line(a,b,RED,1.)
			var mid:Vector2=(a+b)*.5
			g.draw_circle(mid,10.,g.BASE)
			g._text(mid+Vector2(-6,4),"#"+str(s.enemies[k]),RED,10)

func _button(g,x:int,y:int,width:int,label:String,action,color:Color,selected:=false):
	var box:=Rect2(origin+Vector2(x,y),Vector2(width,22))
	buttons[box]=action
	g.draw_rect(box,Color("425f4e") if selected or box.has_point(g.get_local_mouse_position()) else Color("253e38"))
	g.draw_string(g.font,box.position+Vector2(6,15),label,HORIZONTAL_ALIGNMENT_LEFT,width-10,11,color)

func _wars(g):
	var n=g.sim.routes
	var s=n.strategy
	var list:Array=s.archive.duplicate() if history else s.wars.values()
	if history: list.reverse()
	count=list.size()
	if count==0:
		g._text(origin+Vector2(13,99),"No hay guerras registradas." if history else "Los consejos están en paz.",g.LEAF,13)
		if n.mode==n.WAR: g._text(origin+Vector2(13,125),"Campaña heredada · consulta Ejército",g.GOLD,11)
		return
	cursor=posmod(cursor,count)
	var w:Dictionary=list[cursor]
	var date:int=w.end if history else n.towns[0].family.clock
	g._text(origin+Vector2(13,92),"#%d   %s"%[w.id,w.name],g.GOLD,14)
	g._text(origin+Vector2(13,110),"Año inicial %d   ·   %.1f años   ·   %d batallas"%[1+w.start/YEAR,float(date-w.start)/YEAR,w.battles],g.DIM,11)
	g._text(origin+Vector2(13,127),w.objective+"   ·   "+(w.result if history else "En curso"),g.TEXT,11)
	var starter:int=w.get("initiator",w.participants[0])
	rows.append(["Inició · "+Realms.place_name(starter),["town",starter],g.GOLD])
	var fallen:=0
	for v in w.losses.values(): fallen+=v
	g._text(origin+Vector2(13,145),"%d convocados   ·   %d bajas   ·   %d civiles caídos"%[w.mustered,fallen,w.civil],RED,11)
	g._text(origin+Vector2(13,162),"%d ocupaciones   ·   %d daños   ·   %d participantes"%[w.captures.size(),w.damage,w.participants.size()],g.DIM,11)
	var progress:=0
	for f in s.fronts:
		if f.war!=w.id: continue
		var pct:int=f.control
		progress=maxi(pct,progress)
		rows.append(["›  %s  ·  %s → %s  ·  %d tropas  %d%%"%[s.PHASE[f.phase],Realms.place_name(f.origin),Realms.place_name(f.dest),f.party.size(),pct],["unit",f.party[0]],g.GOLD])
	g._bar(origin+Vector2(13,171),279,1. if history else progress*.01,g.LEAF)
	for k:Vector2i in w.pairs:
		rows.append([Realms.place_name(k.x)+"  ×  "+Realms.place_name(k.y),["town",k.y],RED])
	for i in w.participants:
		var standing:int=n.census(i).army if n.realms.seats[i].capital==i else 0
		var names:=PackedStringArray()
		for j in w.participants:
			if i!=j and n.realms.ties[n.realms.pair(i,j)].score>=Realms.ALLY: names.append(Realms.place_name(j))
		rows.append(["›  %s  ·  %d en pie  ·  %d bajas"%[Realms.place_name(i),standing,w.losses[i]],["town",i],n.territory.colors[i].lightened(.3)])
		if names.size(): rows.append(["Aliados de "+Realms.place_name(i)+" · "+", ".join(names),["town",i],TEAL])
	for c in w.captures:
		rows.append(["›  %s  ·  %s → %s"%[Realms.place_name(c[1]),Realms.place_name(c[2]),Realms.place_name(c[3])],["town",c[1]],g.GOLD])
	for j in range(s.chronicle.size()-1,-1,-1):
		var event:Array=s.chronicle[j]
		if event[1]==w.id: rows.append([str(1+event[0]/YEAR)+"   "+event[2],[],g.DIM])

func _diplomacy(g):
	var n=g.sim.routes
	var s=n.strategy
	var r=n.realms
	var realms:=[]
	for i in r.seats.size():
		if r.seats[i].capital==i: realms.append(i)
	count=realms.size()
	if not count: return
	cursor=posmod(cursor,count)
	var i:int=realms[cursor]
	_button(g,12,78,281,r.title(i,n.towns[i].lodge>=0)+"   ›",["town",i],n.territory.colors[i].lightened(.25))
	var allies:=0
	var enemies:=0
	for j in realms:
		if i==j: continue
		var k:Vector2i=r.pair(i,j)
		var state:String=s.relation(n,i,j)
		if r.ties[k].score>=Realms.ALLY: allies+=1
		if s.enemies.has(k): enemies+=1
		var extra:String="   #"+str(s.enemies[k]) if s.enemies.has(k) else ""
		if state in ["Tregua","Tratado de paz"]: extra="   hasta "+str(1+s.treaties[k]/YEAR)
		rows.append(["›  "+Realms.place_name(j)+"    ·    "+state+extra+"    "+str(r.ties[k].score),["town",j],n.territory.colors[j].lightened(.3)])
	g._text(origin+Vector2(13,120),"%d aliados   ·   %d enemigos   ·   %d gobiernos"%[allies,enemies,count],g.TEXT,12)
	g._text(origin+Vector2(13,143),"Relaciones y antecedentes",g.GOLD,12)
	g._text(origin+Vector2(13,161),"Selecciona una ciudad para localizarla.",g.DIM,11)
	for w in s.wars.values()+s.archive:
		if i in w.participants: rows.append(["#%d  %s · %s"%[w.id,w.name,w.result if w.end>=0 else "Activa"],["war",w.id],g.GOLD])

func draw(g):
	buttons.clear()
	rows.clear()
	origin=Vector2(g.get_viewport_rect().size.x-314,42)
	g._panel(Rect2(origin,Vector2(306,380)))
	_button(g,10,9,78,"Guerras",["wars"],g.TEXT,tab=="wars" and not history)
	_button(g,91,9,97,"Diplomacia",["relations"],g.TEXT,tab=="relations")
	_button(g,191,9,75,"Crónica",["history"],g.TEXT,history)
	_button(g,270,9,25,"×",["close"],RED)
	if tab=="journal":
		var n=g.sim.routes
		count=1
		cursor=0
		var totals:=Vector3i.ZERO
		for town in n.towns: totals+=Vector3i(town.family.births,town.family.deaths,town.tech.fallen.size())
		g._text(origin+Vector2(13,97),"Año %d    ·    %d habitantes"%[1+n.towns[0].family.clock/YEAR,n.total()],g.GOLD,13)
		g._text(origin+Vector2(13,121),"Nacimientos %d    ·    Fallecimientos %d"%[totals.x,totals.y],g.TEXT,11)
		g._text(origin+Vector2(13,140),"Bajas militares %d    ·    Aldeas %d"%[totals.z,n.realms.seats.size()],g.DIM,11)
		g._text(origin+Vector2(13,161),"Año    ·    Últimos acontecimientos",g.LEAF,11)
		var records:int=n.realms.history.size()
		page=clampi(page,0,maxi(0,ceili(records/float(ROWS))-1))
		for j in range(page*ROWS,mini(records,(page+1)*ROWS)):
			rows.append([n.realms.history[records-1-j],[],g.TEXT])
	elif tab=="wars": _wars(g)
	else: _diplomacy(g)
	if tab=="journal":
		g._text(origin+Vector2(13,59),"Anales del mundo",g.GOLD,14)
	else:
		_button(g,10,42,31," ‹",["previous"],g.GOLD)
		_button(g,264,42,31," ›",["next"],g.GOLD)
		var label:="Reino" if tab=="relations" else ("Archivo" if history else "Guerra activa")
		g._text(origin+Vector2(53,58),"%s    %d / %d"%[label,cursor+1 if count else 0,count],g.TEXT,13)
	var length:int=g.sim.routes.realms.history.size() if tab=="journal" else rows.size()
	var pages:=maxi(1,ceili(length/float(ROWS)))
	page=clampi(page,0,pages-1)
	for i in ROWS:
		var ix:=i if tab=="journal" else page*ROWS+i
		if ix>=rows.size(): break
		var row:Array=rows[ix]
		_button(g,11,182+23*i,284,row[0],row[1],row[2])
	_button(g,11,348,72,"‹ Atrás",["back"],g.DIM)
	g._text(origin+Vector2(122,364),"%d / %d"%[page+1,pages],g.TEXT,11)
	_button(g,211,348,84,"Siguiente ›",["more"],g.DIM)

func click(game,pos:Vector2) -> bool:
	var g=game.guide
	if tab=="": return layers.columns and troops.click(game,pos)
	for box:Rect2 in buttons:
		if not box.has_point(pos): continue
		var a:Array=buttons[box]
		if a.is_empty(): return true
		if a[0] not in ["more","back"]: page=0
		match a[0]:
			"more": page+=1
			"back": page=maxi(0,page-1)
			"previous": cursor-=1
			"next": cursor+=1
			"close": tab=""
			"town": game.visit_town(a[1])
			"unit":
				var p=g.town.people[a[1]]
				if not p.alive: return true
				g.clear()
				g.select_town(p.village)
				game.follow=game.population+p.id
				game.camp_view=false
				game.zoom_point=false
				game.target_zoom=10.
			"war":
				var s=g.sim.routes.strategy
				tab="wars"
				history=not s.wars.has(a[1])
				cursor=s.wars.keys().find(a[1])
				if history:
					for j in s.archive.size():
						if s.archive[j].id==a[1]: cursor=s.archive.size()-1-j
			_:
				tab="relations" if a[0]=="relations" else "wars"
				history=a[0]=="history"
				cursor=0
		g.queue_redraw()
		return true
	return Rect2(origin,Vector2(306,380)).has_point(pos)
