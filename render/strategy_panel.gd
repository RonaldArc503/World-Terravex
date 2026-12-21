extends RefCounted

const Realms=preload("res://simulation/realms.gd")
const YEAR=Realms.YEAR
const RED:=Color("ff9b7b")
const TEAL:=Color("87d7cb")
const ROWS:=7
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

func _point(g,i:int) -> Vector2:
	var t=g.sim.routes.towns[i]
	return g.camera.unproject_position(t.point(t.site.store)).round()

func map(g):
	if not true in layers.values(): return
	var n=g.sim.routes
	var s=n.strategy
	var r=n.realms
	if layers.allies or layers.enemies:
		for k:Vector2i in r.ties:
			if r.seats[k.x].capital!=k.x or r.seats[k.y].capital!=k.y: continue
			var hostile:bool=s.enemies.has(k) or r.ties[k].score<=Realms.RIVAL
			if not ((hostile and layers.enemies) or (layers.allies and not hostile and r.ties[k].score>=Realms.ALLY)): continue
			var a:=_point(g,k.x)
			var b:=_point(g,k.y)
			g.draw_line(a,b,Color("17292d"),3.)
			g.draw_line(a,b,RED if hostile else TEAL,1.)
			g.draw_circle(a,4.,tint(n,k.x))
			g.draw_circle(b,4.,tint(n,k.y))
	if layers.disputed:
		var grid=n.territory
		var key:=Vector3i(n.towns[0].tick/90,s.serial,s.enemies.size())
		if grid.n and key!=last_key:
			last_key=key
			boundaries.clear()
			for k in grid.edges:
				if grid.owner(k)<0 or not grid.contested(k,n): continue
				var cell:Vector2i=grid.cell(k)
				boundaries[k]=n.towns[0].point(cell)+Vector3.UP*.25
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
	if layers.columns:
		for f in s.fronts:
			var p=n.towns[0].people[f.party[0]]
			var at:Vector2=g.camera.unproject_position(p.service.position if p.service.joined>=0 else p.current)
			at.x=clampf(at.x,50.,g.get_viewport_rect().size.x-65.)
			at.y=clampf(at.y,67.,g.get_viewport_rect().size.y-3.)
			var label:String="#%d  %s · %d"%[f.war,s.PHASE[f.phase],f.party.size()]
			g.draw_rect(Rect2(at-Vector2(49,25),Vector2(112,17)),g.BASE)
			g._text(at-Vector2(44,13),label,tint(n,f.crown).lightened(.25),10)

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
		var troops:=0
		for t in n.towns:
			for p in t.living:
				if p.service.army==i and p.service.health>0: troops+=1
		var names:=PackedStringArray()
		for j in w.participants:
			if i!=j and n.realms.ties[n.realms.pair(i,j)].score>=Realms.ALLY: names.append(Realms.place_name(j))
		rows.append(["›  %s  ·  %d en pie  ·  %d bajas"%[Realms.place_name(i),troops,w.losses[i]],["town",i],n.territory.colors[i].lightened(.3)])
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
	_button(g,12,78,281,r.title(i)+"   ›",["town",i],n.territory.colors[i].lightened(.25))
	var allies:=0
	var enemies:=0
	for j in realms:
		if i==j: continue
		var k:Vector2i=r.pair(i,j)
		var state:String=s.relation(n,i,j)
		if state=="Alianza": allies+=1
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
	if tab=="wars": _wars(g)
	else: _diplomacy(g)
	_button(g,10,42,31," ‹",["previous"],g.GOLD)
	_button(g,264,42,31," ›",["next"],g.GOLD)
	var label:="Reino" if tab=="relations" else ("Archivo" if history else "Guerra activa")
	g._text(origin+Vector2(53,58),"%s    %d / %d"%[label,cursor+1 if count else 0,count],g.TEXT,13)
	var pages:=maxi(1,ceili(rows.size()/float(ROWS)))
	page=clampi(page,0,pages-1)
	for i in ROWS:
		var ix:=page*ROWS+i
		if ix>=rows.size(): break
		var row:Array=rows[ix]
		_button(g,11,182+23*i,284,row[0],row[1],row[2])
	_button(g,11,348,72,"‹ Atrás",["back"],g.DIM)
	g._text(origin+Vector2(122,364),"%d / %d"%[page+1,pages],g.TEXT,11)
	_button(g,211,348,84,"Siguiente ›",["more"],g.DIM)

func click(game,pos:Vector2) -> bool:
	var g=game.guide
	if tab=="": return false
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
