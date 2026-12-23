extends RefCounted

const Realms=preload("res://simulation/realms.gd")
const Town=Realms.Town
const Army=Town.Army
var groups:Dictionary={}
var boxes:Dictionary={}
var selected:=""
var stamp:=Vector4i(-1,-1,-1,-1)
var details:={}
var detail_tick:=-1
var detail_id:=""
var total:=0

func reset():
	stamp.x=-1
	groups.clear()
	boxes.clear()
	selected=""
	details.clear()
	detail_tick=-1
	total=0

func _add(net,key:String,ids:Array,home:int,role:String,f:Dictionary):
	if ids.is_empty(): return
	var r=net.realms
	var cap:int=r.seats[home].capital
	groups[key]={"home":home,"cap":cap,"ids":ids,"role":role,"front":f,"size":ids.size(),"at":Vector3.ZERO,"dir":Vector3.ZERO,"state":""}
	total+=ids.size()

func refresh(net):
	var s=net.strategy
	var r=net.realms
	if not r.seats.size(): return
	var key:=Vector4i(net.towns[0].tick/3,net.roster_revision,s.deployed.size(),r.revision)
	if stamp==key: return
	stamp=key
	groups.clear()
	total=0
	var assigned:={}
	var people=net.towns[0].people
	var fronts:Array=s.fronts.duplicate()
	if net.mode==net.WAR:
		fronts.append({"war":0,"origin":net.origin,"dest":net.dest,"party":net.party,"defenders":net.campaign.defenders,
			"phase":s.ASSEMBLE if net.leg==net.GATHER else (s.RETURN if net.leg==net.BACK else (s.BATTLE if net.campaign.battle_at>=0 else s.MARCH))})
	for f in fronts:
		for side in ["party","defenders"]:
			var by_home:={}
			for id in f[side]:
				var p:Town.Person=people[id]
				if not p.alive or not p.service.unit or p.service.health<=0 or assigned.has(id): continue
				assigned[id]=true
				if not by_home.has(p.village): by_home[p.village]=[]
				by_home[p.village].append(id)
			for i in by_home:
				var ids:Array=by_home[i]
				_add(net,"%s/%d/%d/%d/%d"%[side,f.war,i,f.dest,f.get("banner",ids[0])],ids,i,side,f)
	net.census(0)
	for i in r.seats.size():
		var ids:Array=[]
		for id in net.soldiers.get(i,[]):
			if not assigned.has(id): ids.append(id)
		_add(net,"guard/"+str(i),ids,i,"guard",{})
	if not groups.has(selected): selected=""

# Sample a representative section of each formation, independent of its size.
func _track(net,row:Dictionary):
	var s=net.strategy
	var f:Dictionary=row.front
	var at:=Vector3.ZERO
	var dir:=Vector3.ZERO
	var n:=mini(12,row.size)
	var engaging:=false
	var chasing:=false
	var moving:=false
	for j in n:
		var p:Town.Person=net.towns[0].people[row.ids[j*row.size/n]]
		var service:=p.service
		var field:=service.joined>=0
		var pos:=service.position if field else p.current
		at+=pos
		dir+=pos-(service.previous if field else p.previous)
		moving=moving or p.walking()
		if field and service.target>=0:
			engaging=true
			var q:Town.Person=net.towns[0].people[service.target]
			if q.alive and q.service.alert in [Army.FLEE,Army.RALLY,Army.RETURN,Army.EXILE]: chasing=true
	row.at=at/n
	row.dir=dir
	row.state="Defendiendo"
	if row.role=="guard": return
	if f.phase==s.RETURN: row.state="Reagrupándose"
	elif f.phase==s.ASSEMBLE: row.state="Reuniendo tropas"
	elif chasing: row.state="Persiguiendo"
	elif engaging: row.state="En combate"
	elif row.role=="defenders": row.state="En movimiento" if moving else "Defendiendo"
	elif f.phase==s.MARCH: row.state="Contraofensiva" if f.get("counter",false) else "En movimiento"
	elif f.phase==s.OCCUPY: row.state="Conquistando"
	elif f.phase==s.SIEGE: row.state="Asediando"
	else: row.state="Atacando"

func _inspect(g):
	if not groups.has(selected):
		details.clear()
		return
	var row:Dictionary=groups[selected]
	if details.is_empty() or detail_id!=selected or detail_tick!=g.sim.tick:
		detail_tick=g.sim.tick
		detail_id=selected
		var hp:=0
		var archers:=0
		var rank:=0
		for id in row.ids:
			var s=g.sim.town.people[id].service
			hp+=s.health
			archers+=int(s.unit==Army.ARCHER)
			rank=maxi(rank,s.rank)
		details={"count":row.size,"health":hp/row.size,"archers":archers,"rank":rank}
	var box:=Rect2(10,g.size.y-78,257,66)
	g._panel(box)
	var o:=box.position+Vector2(9,17)
	var route:=Realms.place_name(row.home)
	if row.role=="party": route+=" → "+Realms.place_name(row.front.dest)
	g._text(o,route+" · "+row.state,g.GOLD,11)
	g._text(o+Vector2(0,19),"%d soldados · %d arqueros · salud %d %%"%[row.size,details.archers,details.health],g.TEXT,10)
	g._text(o+Vector2(0,37),"Mando · "+Army.RANKS[details.rank]+"    ›   seguir",g.DIM,10)
	boxes[box]=selected

func click(game,pos:Vector2) -> bool:
	for box:Rect2 in boxes:
		if not box.has_point(pos): continue
		var id:String=boxes[box]
		if not groups.has(id): return false
		if selected==id:
			game.follow=game.population+groups[id].ids[0]
			game.camp_view=false
			game.target_zoom=10.
			game.zoom_point=false
		selected=id
		game.guide.queue_redraw()
		return true
	selected=""
	return false

func draw(g):
	var net=g.sim.routes
	refresh(net)
	boxes.clear()
	if not groups.size():
		g._text(Vector2(16,60),"Sin ejércitos · aún no hay soldados",g.GOLD,12)
		return
	var far:bool=g.tags.tier==g.tags.WORLD or g.tags.dense
	var visible:={}
	for id in groups:
		var row:Dictionary=groups[id]
		_track(net,row)
		var pt:Vector2=g.camera.unproject_position(row.at).round()
		if not Rect2(Vector2.ZERO,g.size).has_point(pt): continue
		var merge:=""
		if far:
			for existing in visible:
				var other:Dictionary=groups[existing]
				if other.role!=row.role or other.front.get("dest")!=row.front.get("dest"): continue
				if other.cap==row.cap and pt.distance_to(visible[existing].pt)<38.:
					merge=existing
					break
		if merge!="": visible[merge].count+=row.size
		else: visible[id]={"pt":pt,"count":row.size}
	for id in visible:
		var row:Dictionary=groups[id]
		var item:Dictionary=visible[id]
		var ink:Color=net.heraldry.visible(row.cap)
		var title:=("Guardia " if row.role!="party" else "Ejército ")+Realms.place_name(row.home)
		var tiny:bool=far and g.tags.dense and selected!=id and g.get_local_mouse_position().distance_to(item.pt)>15.
		var label:=str(item.count) if far else title+" · "+str(item.count)
		var w:=ceili(g.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x)+36
		var h:=18 if far else 32
		if tiny:
			w=17
			h=14
		var anchor:Vector2=item.pt
		var pos:=Vector2(clampf(anchor.x-w*.5,5.,g.size.x-w-6.),anchor.y+11).round()
		var area:=Rect2(4,44,g.size.x-8,g.size.y-52)
		var box:=Rect2(pos,Vector2(w,h))
		var placed:=false
		for step in (8 if far else 6):
			var offset:=Vector2(0,(step+1)/2*(h+3)*(1 if step%2 else -1))
			if step>=4: offset=Vector2((w+4)*(1 if step%2 else -1),-h if step>=6 else 0)
			box.position=pos+offset
			if not area.encloses(box): continue
			var collision:=false
			for other in boxes.keys()+g.tags.labels.values():
				if box.grow(2).intersects(other):
					collision=true
					break
			if not collision:
				placed=true
				break
		if not placed: continue
		boxes[box]=id
		if not far or box.get_center().distance_to(anchor)>31.:
			g.draw_line(anchor,box.get_center(),g.INK,2.)
			g.draw_circle(anchor,3.,ink)
		g.draw_rect(box.grow(1),g.GOLD if selected==id else g.INK)
		g.draw_rect(box,g.BASE)
		var o:=box.position
		if tiny:
			g.draw_line(o+Vector2(3,2),o+Vector2(3,12),g.TEXT,1.)
			g.draw_colored_polygon(PackedVector2Array([o+Vector2(4,2),o+Vector2(15,5),o+Vector2(4,9)]),ink)
			continue
		g.draw_rect(Rect2(o+Vector2(5,4),Vector2(2,12)),g.TEXT)
		g.draw_colored_polygon(PackedVector2Array([o+Vector2(7,4),o+Vector2(17,4),o+Vector2(14,8),o+Vector2(17,11),o+Vector2(7,11)]),ink)
		g._text(o+Vector2(21,13),label,ink.lightened(.17),10)
		if not far: g._text(o+Vector2(6,27),row.state,g.TEXT,10)
		if row.dir.length_squared()>.00001 and row.role!="guard":
			var d:Vector2=(g.camera.unproject_position(row.at+row.dir)-g.camera.unproject_position(row.at)).normalized()
			var end:=o+Vector2(w-9,9)+d*5
			g.draw_line(end-d*10,end,g.GOLD,1.5)
			for side in [-1,1]: g.draw_line(end,end-d*4+d.orthogonal()*side*3,g.GOLD,1.5)
	_inspect(g)
