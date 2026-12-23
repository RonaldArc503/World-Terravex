extends RefCounted

const Network=preload("res://simulation/routes.gd")
const Realms=Network.Realms
var labels:Dictionary[int,Rect2]={}
var fighting:=PackedInt32Array()
var captions:Dictionary={}
enum {LOCAL, VILLAGE, HOUSE, WORLD}
var tier:=-1
var opacity:=1.
var dense:=false
var hovered:=-1
var anchors:Dictionary[int,Vector2]={}

static func amount(value:int) -> String:
	var digits:=str(value)
	var pos:=digits.length()-3
	while pos>0:
		digits=digits.insert(pos,",")
		pos-=3
	return digits

func update(g,delta:float):
	var level:float=g.camera.size
	var far:=maxf(94.,g.sim.map.extent*.92)
	var next:=WORLD if level>=far else (HOUSE if level>=46. else (VILLAGE if level>=13. else LOCAL))
	if tier>=0 and delta>0.:
		# Hysteresis avoids toggling names near a zoom threshold.
		if absf(level-far)<3. and tier in [HOUSE,WORLD]: next=tier
		if absf(level-46.)<2. and tier in [VILLAGE,HOUSE]: next=tier
		if absf(level-13.)<.7 and tier in [LOCAL,VILLAGE]: next=tier
	if tier!=next:
		opacity=.28 if tier>=0 and delta>0. else 1.
		tier=next
	opacity=minf(1.,opacity+delta*6.)

func caption(net:Network,id:int) -> String:
	if not net.inhabited(id): return ""
	var r:=net.realms
	var cap:int=r.seats[id].capital
	var row:=net.census(id)
	var title:=Realms.place_name(id)
	var pop:int=row.own
	if tier==WORLD or (tier==HOUSE and cap==id):
		title=("Imperio " if r.court.active and r.court.houses[cap].empire else "Reino ")+net.heraldry.kingdom_name(cap)
		pop=row.total
	elif tier==HOUSE:
		title=("Reino " if row.houses>0 else "Casa ")+title
		pop=row.total
	elif tier==VILLAGE:
		title=("Ciudad " if pop>=50 else "Aldea ")+title
	if net.strategy.rebellions.has(cap):
		if tier==LOCAL: title="! "+title
		elif tier>=HOUSE and cap==id: title="Reino rebelde "+net.heraldry.kingdom_name(cap)
		else: title+=" · Rebelión"
	return title+" · "+amount(pop)


# HUD clock only. Geometry is drawn directly on the existing canvas.
func _badge(g,c:Vector2,kind:String):
	var time:float=g.strategy_panel.clock
	if kind=="ally":
		var points:=PackedVector2Array([c+Vector2(-7,-6),c+Vector2(7,-6),c+Vector2(6,3),c+Vector2(0,8),c+Vector2(-6,3)])
		g.draw_colored_polygon(points,Color("339fc9"))
		g.draw_polyline(points+PackedVector2Array([points[0]]),Color("a9edff"),1.)
		for i in [-1,1]:
			g.draw_arc(c+Vector2(i*2,-1),3.,0.,TAU,10,g.TEXT,1.6)
		return
	if kind=="war":
		var x:=fposmod(time,2.3)
		var gap:=3.5*(smoothstep(.14,.56,x)-smoothstep(.56,.78,x))
		g.draw_rect(Rect2(c-Vector2(9,8),Vector2(18,16)),Color("753730"))
		for side in [-1,1]:
			var d:=Vector2(side*(.91-gap*.11),-1)
			var n:=Vector2(1,side)
			var o:=c-Vector2(side*gap,0)
			g.draw_line(o-d*7,o+d*6,g.INK,4.)
			g.draw_line(o-d*3,o+d*6,Color("acf0fa"),2.)
			g.draw_line(o-d*3+n,o+d*6+n,g.TEXT,1.)
			g.draw_line(o-d*4-n*2,o-d*4+n*2,g.GOLD,2.)
			g.draw_rect(Rect2(o-d*6-Vector2.ONE,Vector2(2,2)),g.GOLD)
		if x>=.75 and x<1.04:
			var k:=1.-smoothstep(.8,1.04,x)
			for d in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
				g.draw_line(c+d*(1.-k)*4,c+d*5,Color(1.,.91,.43,k),1.6)
		return
	var peace:=kind=="peace"
	var at:=c+Vector2(-5,7)
	var lift:=0. if peace else 3.*sin(time*9.)
	g.draw_line(at,at-Vector2(0,14+lift),g.GOLD,2.)
	at.y-=13+lift
	g.draw_colored_polygon(PackedVector2Array([at,at+Vector2(12,1),at+Vector2(9,5),at+Vector2(12,9),at+Vector2(0,8)]),Color("fffceb") if peace else Color("f55241"))
	if not peace: g._text(at+Vector2(3,8),"!",g.TEXT,9)

func _draw_tag(g,id:int,at:Vector2,limit:Vector2,political:bool,pinned:=false):
	if not g.sim.routes.inhabited(id): return
	var r:Realms=g.sim.routes.realms
	var seat:=id<r.seats.size()
	var cap:int=r.seats[id].capital if seat else id
	var tint:Color=g.sim.routes.towns[id].culture.livery if seat else Realms.tint(id)
	if seat and g.strategy_panel.palette.enabled: tint=g.strategy_panel.tint(g.sim.routes,cap)
	var panel=g.strategy_panel
	if panel.selected>=0 and tint.v<.75: tint=tint.lightened(.46)
	var marks:Array[String]=[]
	if id in fighting: marks.append("declaration" if panel.announcements.get(cap,0.)>panel.clock else "war")
	if panel.truces.get(cap,0.)>panel.clock: marks.append("peace")
	if panel.palette.shields.has(cap) and (panel.selected<0 or not panel.layers.allies or panel.palette.contacts.has(cap) or panel.selected==id or r.seats[panel.selected].capital==cap):
		marks.append("ally")
	var crown:=seat and cap==id and tier>=HOUSE and not political
	var name:=caption(g.sim.routes,id) if seat else Realms.place_name(id)
	var compact:bool=dense and not pinned and id!=hovered and id!=panel.selected
	if compact:
		name=g.sim.routes.heraldry.kingdom_name(cap) if tier==WORLD else Realms.place_name(id)
		if g.sim.routes.strategy.rebellions.has(cap): name="! "+name
	var font_size:=10 if tier==LOCAL or compact else 11
	var w:=ceili(g.font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+(34 if political else 18)
	if crown: w+=14
	w+=marks.size()*21
	var front:Dictionary=g.sim.routes.strategy.districts.get(id,{})
	var progress:bool=front.get("pct",0)>0 and tier!=WORLD and not compact
	var h:=23 if political else (16 if tier==LOCAL else 19)
	if compact: h=17
	var head:=h
	if progress:
		w=maxi(w,128)
		h+=32
		tint=g.strategy_panel.tint(g.sim.routes,cap).lightened(.23)
	var pos:=(at-Vector2(w*.5,h+maxf(12.,minf(94.,1050./g.camera.size)))).round()
	if dense: pos=(at-Vector2(w*.5,h+6)).round()
	if pinned: pos=Vector2(at.x-w*.5,46).round()
	elif pos.y<43: pos.y=43
	pos=pos.clamp(Vector2(4,43),limit-Vector2(w,h))
	var box:=Rect2(pos,Vector2(w,h))
	var placed:=false
	for step in range(2 if dense and not pinned else 1+2*ceili(limit.y/(h+6.))):
		var overlap:=false
		if g.strategy_panel.selected>=0 and box.intersects(Rect2(6,43,208,16*g.strategy_panel.lines.size()+16)): overlap=true
		for other in labels.values():
			if box.grow(4.).intersects(other):
				overlap=true
				break
		if compact or g.strategy_panel.choosing or g.strategy_panel.layers.wars_map:
			for other in anchors:
				if (other!=id or not compact) and box.grow(5).has_point(anchors[other]):
					overlap=true
					break
		if not overlap:
			placed=true
			break
		var row:=(step/2+1)*(h+6)
		var y:=pos.y+row*(1 if step%2==0 else -1)
		if dense and not pinned: y=at.y+6
		box.position.y=clampf(y,43,limit.y-h)
	if not placed: return
	labels[id]=box
	captions[id]=name
	pos=box.position
	if not pinned and not dense and (political or (g.routes_open and not g.realms_open and not g.port_open)):
		g.draw_line(at,box.get_center(),g.INK,2.)
		g.draw_circle(at,4.,g.INK)
		g.draw_circle(at,2.5,tint)
	g.draw_rect(box.grow(1),Color(tint if political and id==g.town.number else g.INK,opacity))
	g.draw_rect(box,Color(g.BASE,opacity))
	if political:
		g.realm_panel._flag(g,pos,cap)
	else:
		g.draw_rect(Rect2(pos,Vector2(3,h)),Color(tint,opacity))
		if cap!=id and seat and id<g.sim.routes.territory.colors.size():
			g.draw_rect(Rect2(pos+Vector2(3,0),Vector2(2,h)),Color(g.sim.routes.heraldry.visible(id),opacity))
	if crown:
		for i in 9:
			var high:=6-mini(abs(i-4),mini(i,8-i))*2
			g.draw_rect(Rect2(pos+Vector2(i+8,12-high),Vector2(1,high)),g.GOLD)
		g.draw_rect(Rect2(pos+Vector2(8,13),Vector2(9,1)),g.GOLD)
	g._text(pos+Vector2(25 if political else (23 if crown else 9),15 if political else (12 if tier==LOCAL else 14)),name,Color(tint,opacity),font_size)
	for j in marks.size(): _badge(g,pos+Vector2(w-11-j*21,head/2),marks[j])
	if progress:
		var ink:Color=g.strategy_panel.tint(g.sim.routes,front.leading)
		var y:=pos.y+head
		var trend:int=front.change
		var state:="Recuperación" if trend<0 else ("Invasión" if trend>0 else "Defensa")
		var text:="Conquista %d %%"%front.pct
		var light:=ink.lightened(.36)
		g._text(Vector2(pos.x+8,y+10),text,g.TEXT,10)
		var mark:=Vector2(pos.x+w-12,y+6)
		var dir:=1 if trend>=0 else -1
		if trend==0:
			g.draw_line(mark-Vector2(4,0),mark+Vector2(4,0),light,2.)
		else:
			g.draw_line(mark+Vector2(-4,2*dir),mark+Vector2(0,-2*dir),light,2.)
			g.draw_line(mark+Vector2(4,2*dir),mark+Vector2(0,-2*dir),light,2.)
		g.draw_rect(Rect2(pos.x+7,y+14,w-14,3),tint)
		g.draw_rect(Rect2(pos.x+7,y+14,roundf((w-14)*front.pct*.01),3),ink)
		g._text(Vector2(pos.x+8,y+28),state+" · "+Realms.place_name(front.leading),light,9)

# When the plaza leaves the frame at close zoom, identify the visible
# neighbourhood from its actual buildings, not the last town selected.
func _neighbourhood(g,limit:Vector2) -> int:
	if g.get_parent().camp_view: return g.town.number
	var area:=Rect2(Vector2.ZERO,limit)
	var nearest:=INF
	var number:=-1
	for local in g.get_parent().camps:
		if not g.sim.routes.inhabited(local.town.number): continue
		for group in [local.meshes,local.workshops,local.plots]:
			for node:MeshInstance3D in group:
				var p:Vector2=g.camera.unproject_position(node.position)
				if not area.has_point(p): continue
				var distance:=p.distance_squared_to(area.get_center())
				if distance<nearest:
					nearest=distance
					number=local.town.number
	return number

func draw(g):
	labels.clear()
	dense=false
	hovered=-1
	anchors.clear()
	captions.clear()
	fighting.clear()
	if not (g.show_names or g.strategy_panel.choosing) or not g.town or g.sim.map.version<2: return
	var net:Network=g.sim.routes
	if net.total()==0: return
	var political:bool=g.realms_open and not g.realm_panel.territorial and not g.realm_panel.culture and not g.realm_panel.districts
	var regional:bool=political or (g.routes_open and not g.realms_open and not g.port_open)
	var limit:Vector2=g.size-Vector2(5,40)
	if g.routes_open: limit.x-=256
	elif g.camp_open or g.opened: limit.x-=208
	if g.followed>=0 or g.hut_id>=0 or g.field_id>=0: limit.y-=54
	var points:=anchors
	for id in ([] if tier>=HOUSE else net.strategy.districts.keys()):
		if not net.inhabited(id): continue
		var d:Dictionary=net.strategy.districts[id]
		if d.pct<=0: continue
		for i in d.posts.size():
			var flag:int=d.holders[i]
			if flag<0 and not d.contested[i]: continue
			var p:Vector2=g.camera.unproject_position(net.towns[id].point(d.posts[i])).round()
			if not Rect2(Vector2(4,43),limit-Vector2(8,48)).has_point(p): continue
			var color:Color=Color("ffcb6b") if d.contested[i] else g.strategy_panel.tint(net,flag)
			g.draw_line(p,p-Vector2(0,14),g.INK,2.)
			g.draw_rect(Rect2(p-Vector2(0,14),Vector2(10,7)),g.INK)
			g.draw_rect(Rect2(p+Vector2(1,-13),Vector2(8,5)),color)
			if d.contested[i]: g.draw_line(p+Vector2(1,-8),p+Vector2(8,-13),g.INK,2.)
	for t in net.towns:
		if t.site.store==t.Site.NONE or not net.inhabited(t.number): continue
		if tier==WORLD and (t.number>=net.realms.seats.size() or net.realms.seats[t.number].capital!=t.number): continue
		var at:Vector2=g.camera.unproject_position(t.point(t.site.store)).round()
		if (regional and tier!=WORLD) or Rect2(Vector2.ZERO,limit+Vector2(8,40)).has_point(at):
			points[t.number]=at
	# Off screen, keep both names together while the player follows the troops.
	for i in net.realms.seats.size():
		if net.inhabited(i) and net.strategy.at_war(net.realms.seats[i].capital): fighting.append(i)
	if net.mode==net.WAR and net.leg!=net.BACK:
		fighting=PackedInt32Array([net.origin,net.dest])
		if not points.has(net.origin) or not points.has(net.dest):
			for i in 2:
				_draw_tag(g,fighting[i],Vector2(limit.x*.5+(i-.5)*112,0),limit,political,true)
	if tier<WORLD and labels.is_empty() and points.is_empty():
		var id:=_neighbourhood(g,limit)
		if id>=0: _draw_tag(g,id,Vector2(limit.x*.5,0),limit,false,true)
	dense=tier>=HOUSE and points.size()>4
	var order:=points.keys()
	var spacing:=clampf(g.camera.size/g.sim.map.extent*18.,32.,68.)
	if dense:
		var mouse:Vector2=g.get_local_mouse_position()
		var nearest:=11.*11.
		for id in order:
			var d:=points[id].distance_squared_to(mouse)
			if d<nearest:
				nearest=d
				hovered=id
		# Keep labels local. A pointer over a capital reveals its full census.
		var priority:={}
		for id in order:
			priority[id]=[int(id==hovered),int(id==g.strategy_panel.selected),int(id in fighting),net.towns[id].living.size(),-id]
		order.sort_custom(func(a,b): return priority[a]>priority[b])
	for id in order:
		if labels.has(id): continue
		var close:=false
		if dense and id!=hovered and id!=g.strategy_panel.selected:
			for other in captions:
				if points.has(other) and points[id].distance_squared_to(points[other])<spacing*spacing:
					close=true
					break
		if not close: _draw_tag(g,id,points[id],limit,political)
	if not dense: return
	for id in order:
		var point:=points[id]
		if not Rect2(Vector2(6,47),limit-Vector2(12,52)).has_point(point): continue
		var dot:=Rect2(point-Vector2(4,4),Vector2(8,8))
		var clear:=true
		for box in labels.values():
			if dot.intersects(box):
				clear=false
				break
		if not clear: continue
		var color:Color=net.towns[id].culture.livery
		if g.strategy_panel.palette.enabled and id<net.realms.seats.size(): color=g.strategy_panel.tint(net,net.realms.seats[id].capital)
		g.draw_circle(point,4.,g.INK)
		g.draw_circle(point,2.6,color)
		if not labels.has(id): labels[id]=dot
