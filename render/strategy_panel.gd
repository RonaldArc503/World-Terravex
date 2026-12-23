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
var choice:=""
var choosing:bool:
	get: return choice!=""
var inciting:bool:
	get: return choice=="incite"
var challenger:=-1
var announcements:Dictionary={}
var truces:Dictionary={}
var lines:=PackedStringArray()
var palette:=preload("res://render/alliance_palette.gd").new()

func tint(net,id:int) -> Color:
	return palette.colors[id] if palette.enabled and id<palette.colors.size() else net.heraldry.visible(id)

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
	if selected>=0 and not n.inhabited(selected):
		selected=-1
		lines.clear()
		focus_revision+=1
	if challenger>=0 and not n.inhabited(challenger,true): challenger=-1
	if n.total()==0:
		if g.camp_open or g.routes_open or tab!="":
			g.clear()
			g.camp_open=false
		cancel_choice()
		return
	for k in n.strategy.transitions:
		for i in [k.x,k.y]:
			if n.strategy.transitions[k]:
				announcements[i]=clock+1.55
				truces.erase(i)
			else:
				announcements.erase(i)
				truces[i]=clock+3.
	n.strategy.transitions.clear()
	if not n.strategy.victory_notice.is_empty() and not choosing:
		g.notify(n.strategy.victory_notice)
		g.timeout=4.
		n.strategy.victory_notice=""

func pulse() -> float:
	return .5-.5*cos(TAU*pulse_time) if selected>=0 and pulse_time<3. else 0.

func cancel_choice():
	choice=""
	challenger=-1

func _choose_crown(g,i:int):
	var n=g.sim.routes
	var r=n.realms
	if i<0 or i>=r.seats.size(): return
	var cap:int=r.seats[i].capital
	if not n.inhabited(cap,true):
		g.notify("Elige un reino con habitantes")
		return
	if challenger<0:
		challenger=cap
		g.timeout=0.
	elif r.seats[challenger].capital!=challenger:
		challenger=-1
		g.notify("La corona cambió de manos. Elige otro reino")
	elif challenger==cap: g.notify("Elige un reino distinto")
	elif choice=="peace":
		if r.court.standing_alliance(r.pair(challenger,cap)):
			g.notify("Ya son aliados. Elige otro reino")
			return
		if not n.strategy.alliance(n,challenger,cap):
			g.notify("La alianza requiere dos reinos independientes")
			return
		n.heraldry.sync(n)
		if n.heraldry.same_alliance(challenger,cap):
			g.notify("Alianza · "+n.heraldry.alliance_name(cap))
		else: g.notify("Tratado bilateral · se conservan los grupos actuales")
		focus_revision+=1
		cancel_choice()
	elif n.strategy.enemies.has(r.pair(challenger,cap)): g.notify("Ya están en guerra. Elige otro objetivo")
	else:
		var id:int=n.strategy.incite(n,challenger,cap)
		if not id:
			g.notify("Ya hay una campaña en curso")
			return
		var msg:=Realms.place_name(challenger)+" declara la guerra a "+Realms.place_name(cap)
		var allies:=PackedStringArray()
		for ally in n.strategy.wars[id].participants:
			if ally not in [challenger,cap]: allies.append(Realms.place_name(ally))
		if allies.size()>2: msg+="   ·   %d aliados en defensa"%allies.size()
		elif allies.size(): msg+="   ·   En defensa: "+", ".join(allies)
		if not n.strategy.fronts.any(func(f):return f.war==id and f.crown==challenger):
			msg+="   ·   "+("Reuniendo soldados" if n.strategy.reachable(n,challenger,cap) else "Sin ruta por tierra o mar")
		cancel_choice()
		g.notify(msg)
	g.queue_redraw()

func select(game,i:int) -> bool:
	if choosing:
		_choose_crown(game.guide,i)
		return true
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
	if g.sim.routes.total()==0: return
	if choosing:
		var first:=challenger<0
		var hint:="Elige al atacante" if first else Realms.place_name(challenger)+" declara la guerra a…"
		var color:=RED if inciting else TEAL
		if not inciting: hint="Elige el primer reino de la alianza" if first else Realms.place_name(challenger)+" formará una alianza con…"
		if g.timeout>0.: hint=g.message
		if g.tags.labels.has(challenger): g.draw_rect(g.tags.labels[challenger].grow(2),g.GOLD if inciting else TEAL,false,2.)
		var box:=Rect2(roundf(g.size.x*.5)-213,g.size.y-40,426,30)
		g._panel(box)
		g.draw_rect(Rect2(box.position,Vector2(3,30)),color)
		g._text(box.position+Vector2(10,19),("Incitar a guerra  " if inciting else "Paz  ")+("1/2" if first else "2/2"),color,11)
		g.draw_string(g.font,box.position+Vector2(119,19),hint,HORIZONTAL_ALIGNMENT_CENTER,257,11,g.TEXT)
		g._text(box.position+Vector2(390,19),"Esc",g.GOLD,11)
		return
	if tab!="": return
	if layers.columns: troops.draw(g)
	if not (layers.allies or layers.enemies): return
	var pos:=Vector2(9,46)
	var toolbar=g.get_parent().toolbar
	if toolbar.opened>=0: pos.y=toolbar.panel.end.y+30.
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
	if not true in layers.values() or g.sim.routes.total()==0: return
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

func war_paths(g):
	if not layers.wars_map: return
	var n=g.sim.routes
	var s=n.strategy
	for k:Vector2i in s.enemies:
		var w:Dictionary=s.wars[s.enemies[k]]
		var source:int=w.attacks[k]
		_arrows(g,source,k.y if source==k.x else k.x)
	if n.mode==n.WAR and n.leg!=n.BACK: _arrows(g,n.origin,n.dest)

func _anchor(g,i:int) -> Vector2:
	if g.tags.anchors.has(i) and g.tags.labels.has(i): return g.tags.labels[i].get_center()
	return _point(g,i)

func _clear(g,point:Vector2) -> bool:
	for box:Rect2 in g.tags.labels.values():
		if box.grow(6.).has_point(point): return false
	return true

func _arrows(g,source:int,target:int):
	if not g.sim.routes.inhabited(source,true) or not g.sim.routes.inhabited(target,true): return
	var a:=_anchor(g,source)
	var b:=_anchor(g,target)
	var length:=a.distance_to(b)
	if length<12.: return
	var bend:=Vector2.ZERO
	if absf(a.y-b.y)<37. and g.tags.labels.has(source) and g.tags.labels.has(target):
		bend=Vector2.DOWN*minf(50.,length*.42)
		if (a.y+b.y)*.5>g.size.y*.74: bend=-bend
	var visible:=Rect2(Vector2(-12,-12),g.size+Vector2(24,24))
	if not Rect2(a,b-a).abs().grow(52.).intersects(visible): return
	var gap:=clampf(length*.11,13.,22.)
	var x:=5.+fposmod(clock*27.,gap)
	while x<length-3.:
		var t:=x/length
		var tip:=a.lerp(b,t)+bend*(4.*t*(1.-t))
		var axis:=(b-a+bend*(4.-8.*t)).normalized()
		if visible.has_point(tip) and _clear(g,tip-axis*3.):
			var normal:=axis.orthogonal()
			var fade:=clampf(minf(x-4.,length-x-3.)/10.,.0,1.)
			var tail:=tip-axis*5.
			var arrow:=PackedVector2Array([tail+normal*5.,tip,tail-normal*5.])
			g.draw_polyline(arrow,Color("481813",fade*.94),4.5,true)
			g.draw_polyline(arrow,Color("ff503b",fade),2.5,true)
			g.draw_circle(tip,1.,Color("ffb36c",fade))
		x+=gap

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
		var from:int=w.attacks[k]
		var to:int=k.y if from==k.x else k.x
		rows.append([Realms.place_name(from)+"  →  "+Realms.place_name(to),["town",to],RED])
		if w.has("target") and not s.fronts.any(func(f):return f.pair==k and f.phase!=s.RETURN):
			var status:="Esperando soldados disponibles" if s.reachable(n,from,to) else "Sin ruta por tierra o mar"
			rows.append([status,["town",from],g.DIM])
	for i in w.participants:
		var standing:int=n.census(i).army if n.realms.seats[i].capital==i else 0
		var names:=PackedStringArray()
		for j in w.participants:
			if i!=j and n.realms.ties[n.realms.pair(i,j)].score>=Realms.ALLY: names.append(Realms.place_name(j))
		rows.append(["›  %s  ·  %d en pie  ·  %d bajas"%[Realms.place_name(i),standing,w.losses[i]],["town",i],n.heraldry.visible(i).lightened(.3)])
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
		if r.seats[i].capital==i and n.inhabited(i,true): realms.append(i)
	count=realms.size()
	if not count: return
	cursor=posmod(cursor,count)
	var i:int=realms[cursor]
	_button(g,12,78,281,r.title(i,n.towns[i].lodge>=0)+"   ›",["town",i],n.heraldry.visible(i).lightened(.25))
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
		rows.append(["›  "+Realms.place_name(j)+"    ·    "+state+extra+"    "+str(r.ties[k].score),["town",j],n.heraldry.visible(j).lightened(.3)])
	g._text(origin+Vector2(13,120),"%d aliados   ·   %d enemigos   ·   %d gobiernos"%[allies,enemies,count],g.TEXT,12)
	g._text(origin+Vector2(13,143),"Relaciones y antecedentes",g.GOLD,12)
	g._text(origin+Vector2(13,161),"Selecciona una ciudad para localizarla.",g.DIM,11)
	for w in s.wars.values()+s.archive:
		if i in w.participants: rows.append(["#%d  %s · %s"%[w.id,w.name,w.result if w.end>=0 else "Activa"],["war",w.id],g.GOLD])

# Read-only report for one village. The army still belongs to that village
# when it joins its neighbours, regardless of the shared banner colour.
func _debug(g):
	var n=g.sim.routes
	var r:Realms=n.realms
	var s=n.strategy
	var active:=[]
	for i in r.seats.size():
		if n.inhabited(i): active.append(i)
	count=active.size()
	if count==0: return
	cursor=posmod(cursor,count)
	var i:int=active[cursor]
	var cap:int=r.crown_of(i)
	var t:Realms.Town=n.towns[i]
	var army:=t.guard
	var pop:Dictionary=n.census(i)
	var ink:Color=n.heraldry.visible(i)
	var alliance:String=n.heraldry.alliance_name(i)
	var kingdom:String=n.heraldry.kingdom_name(i)
	var loyalty:="Capital" if cap==i else "Lealtad %d"%n.campaign.loyalty(i)
	var wars:=[]
	for war in s.wars.values():
		if cap in s.members(war): wars.append(war)
	var village:=Realms.place_name(i)
	var title:="Reino de "+kingdom if village==kingdom else village+"  ·  Reino de "+kingdom
	_button(g,12,74,281,title+"  ›",["town",i],ink.lightened(.30))
	g.draw_rect(Rect2(origin+Vector2(14,104),Vector2(10,10)),ink)
	g.draw_string(g.font,origin+Vector2(30,113),alliance if not alliance.is_empty() else "Sin alianza",HORIZONTAL_ALIGNMENT_LEFT,173,12,g.TEXT)
	g.draw_rect(Rect2(origin+Vector2(214,104),Vector2(10,10)),n.heraldry.original(i))
	g._text(origin+Vector2(230,113),"Original",g.DIM,11)
	g._text(origin+Vector2(13,132),"Población %d    ·    Ejército %d / %d"%[pop.own,pop.own_army,army.limit(t,n)],g.GOLD,12)
	g._text(origin+Vector2(13,151),loyalty+"    ·    Guerras activas %d"%wars.size(),RED if n.campaign.loyalty(i)<0 else g.TEXT,12)
	g._text(origin+Vector2(13,170),"Mando y campaña",g.LEAF,11)
	if s.pending_annexations.has(i): rows.append(["Ocupada · pendiente de cupo",[],RED])
	var dest:int=s.objective(n,i)
	var aim:="Sin ejército"
	if pop.own_army:
		if dest==i: aim="Guardia local" if s.siege(i).is_empty() else "Defender la aldea"
		else:
			var opponent:=r.crown_of(dest)
			aim=("Atacar " if s.enemies.has(r.pair(cap,opponent)) else "Auxiliar ")+Realms.place_name(dest)
		if n.mode==n.WAR and n.origin==i:
			dest=n.dest
			aim="Campaña · "+Realms.place_name(dest)
	rows.append(["Objetivo · "+aim,["town",dest],TEAL])
	var officer:int=army.captain
	rows.append(["Capitán · "+(t.people[officer].first_name if officer>=0 else "Sin asignar"),["unit",officer] if officer>=0 else [],g.TEXT])
	var chief:=r.chief(i)
	rows.append(["Jefe · "+(t.people[chief].first_name+"   ·   Guerra "+str(r.war_skill(i)) if chief>=0 else "Vacante"),["unit",chief] if chief>=0 else [],g.TEXT])
	var king:=r.king(i)
	var crown:=t.people[king].first_name if king>=0 else "Vacante"
	if r.vacancies.has(cap): crown+="   ·   %d días"%maxi(0,r.vacancies[cap].y-t.family.clock)
	rows.append(["Corona · "+crown,["unit",king] if king>=0 else [],g.TEXT])
	for w in wars: rows.append(["Guerra #%d  ·  %s"%[w.id,w.name],["war",w.id],RED])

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
	elif tab=="debug": _debug(g)
	elif tab=="wars": _wars(g)
	else: _diplomacy(g)
	if tab=="journal":
		g._text(origin+Vector2(13,59),"Anales del mundo",g.GOLD,14)
	else:
		_button(g,10,42,31," ‹",["previous"],g.GOLD)
		_button(g,264,42,31," ›",["next"],g.GOLD)
		var label:="Depuración" if tab=="debug" else ("Reino" if tab=="relations" else ("Archivo" if history else "Guerra activa"))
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
	if choosing: return false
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
