extends Control

const Eco=preload("res://simulation/ecosystem.gd")
const Walkers=preload("res://simulation/walkers.gd")
const Forest=preload("res://render/forest.gd")
const Valley=preload("res://render/valley.gd")
const Bridge=preload("res://render/bridge.gd")
const Camp=preload("res://render/camp.gd")
const Town=preload("res://simulation/settlement.gd")
var camp:Camp
var town:Town
const Network=Walkers.Routes
const LIMIT_NOTICE:="Límite de %d humanos por reino"%Network.HUMAN_LIMIT
const RoutePanel=preload("res://render/route_panel.gd")
var route_panel:=RoutePanel.new()
var tags:=preload("res://render/town_tags.gd").new()
var routes_open:=false
var port_open:=false
var harbor:=preload("res://render/harbor_panel.gd").new()
var realms_open:=false
var strategy_panel:=preload("res://render/strategy_panel.gd").new()
var realm_panel:=preload("res://render/realm_panel.gd").new()
var camp_open:=false
var family_open:=false
var trades_open:=false
var page:=0
var hut_id:=-1
var field_id:=-1
var plots:Dictionary[int,Rect2]={}
var buildings:Dictionary[int,Rect2]={}
var residents:Dictionary[int,Rect2]={}
var relatives:Dictionary[int,Rect2]={}
const NONE:=Vector2i(999,999)
const GOLD:=Color("ffda83")
const LEAF:=Color("bde286")
const TEXT:=Color("fff3d2")
const DIM:=Color("b1c7b9")
const INK:=Color("182524")
const BASE:=Color("182a2af5")
const LINE:=Color("536957")
var sim:Walkers
var eco:Eco
var camera:Camera3D
var forest:Forest
var terrain:Valley
var opened:=false
var planting:=false
var fire_tool:=0
const Nature=preload("res://simulation/nature.gd")
var notice:=Rect2()
var creature:=-1
var placed:=0
var cancel_placement:=Rect2()
var selected:Eco.Plant
var stone:=NONE
var preview:=NONE
var pointer:=Vector2.INF
var followed:=-1
var speed:=1
var show_land:=false
var show_boundaries:=false
var show_names:=true
var message:=""
var timeout:=0.
var fraction:=0.
var actions:Dictionary[int,Rect2]={}
var panels:Array[Rect2]=[]
var font:=ThemeDB.fallback_font

func bind(model:Walkers,cam:Camera3D,woods:Forest,ground:Valley,village:Camp):
	tags.tier=-1
	shelter_town=null
	family_town=null
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sim=model
	strategy_panel=preload("res://render/strategy_panel.gd").new()
	show_land=false
	show_boundaries=false
	show_names=true
	camp=village
	town=sim.town
	routes_open=false
	trades_open=false
	page=0
	family_open=false
	camp_open=town!=null and not town.living.is_empty() and not opened
	residents.clear()
	relatives.clear()
	eco=model.eco
	camera=cam
	forest=woods
	terrain=ground
	clear()
	timeout=0.
	actions.clear()
	plots.clear()
	buildings.clear()
	panels.clear()

func select_town(number:int):
	if town==sim.routes.towns[number]: return
	clear()
	town=sim.routes.towns[number]
	page=0
	residents.clear()
	relatives.clear()
	plots.clear()
	buildings.clear()

# Clear only the lost settlement's selections. The player may still be
# using a brush, following an animal or placing a new population.
func release_village() -> bool:
	var close:=camp_open or routes_open or realms_open or port_open
	if close:
		camp_open=false
		_close_village_panels()
		residents.clear()
		relatives.clear()
		plots.clear()
		buildings.clear()
	hut_id=-1
	field_id=-1
	page=0
	for other in sim.routes.towns:
		if not other.living.is_empty():
			town=other
			break
	return close

func clear():
	strategy_panel.tab=""
	strategy_panel.cancel_choice()
	creature=-1
	_close_village_panels()
	selected=null
	stone=NONE
	hut_id=-1
	field_id=-1
	followed=-1
	planting=false
	fire_tool=0

func _close_village_panels():
	port_open=false
	harbor.tracking=false
	realms_open=false
	realm_panel.offset=0
	realm_panel.relations_page=0
	realm_panel.military=false
	realm_panel.roster=false
	realm_panel.squad=0
	realm_panel.technology=false
	realm_panel.culture=false
	realm_panel.districts=false
	realm_panel.territorial=false
	realm_panel.population=false
	realm_panel.house_page=0
	realm_panel.last_contact=Vector2i(-1,-1)
	realm_panel.parcel=NONE
	realm_panel.forts=false
	realm_panel.gate_index=-1
	realm_panel.road_index=-1
	realm_panel.milling=false
	realm_panel.workshop_index=-1
	realm_panel.well_index=-1
	realm_panel.tower_index=-1
	routes_open=false

func power_for(code:int) -> int:
	return Nature.KEYS.find(code)

func set_speed(rate:int):
	speed=clampi(rate,1,5)
	notify("Velocidad   ×%d"%speed)

# Intersect the raised, sloped planks before the terrain below them. A
# diagonal span is drawn on softened corners but damage belongs to a cell.
func _deck_target(screen:Vector2,ground:Vector3,douse:bool) -> Vector3:
	var origin:=camera.project_ray_origin(screen)
	var ray:=camera.project_ray_normal(screen)
	var depth:=INF if ground==Vector3.INF else (ground-origin).dot(ray)+.05
	var target:=Vector3.INF
	for t in sim.routes.towns:
		var bridge:=t.crossing
		if not bridge.exists() or t.damage.leveled(Town.Damage.BRIDGE) or (bridge.seaway and bridge.seaway.broken): continue
		var b:=Bridge.surface_point(t,0)
		for i in bridge.length():
			var a:=b
			b=Bridge.surface_point(t,i+1)
			var left:=bridge.solid(i) or (douse and bridge.gaps.has(i))
			var right:=bridge.solid(i+1) or (douse and bridge.gaps.has(i+1))
			if not left and not right: continue
			var edge:=b-a
			var across:=edge.cross(Vector3.UP).normalized()
			var hit=Plane(a,b,a+across).intersects_ray(origin,ray)
			if hit==null: continue
			var offset:Vector3=hit-a
			var along:=offset.dot(edge)/edge.length_squared()
			if absf(offset.dot(across))>1.08: continue
			# Cover the small notch between adjacent planks at a bend.
			if along<0. and offset.length_squared()>.14: continue
			if along>1. and (offset-edge).length_squared()>.14: continue
			# Only the broken tips remain near a gap or a construction front.
			if (not left and along<.88) or (not right and along>.12): continue
			var distance:float=(hit-origin).dot(ray)
			if distance>=depth: continue
			depth=distance
			target=bridge.deck_point(t,i if along<.5 else i+1)
	return target

func fire_at(screen:Vector2):
	var point:=ground_point(screen)
	var deck:=Vector3.INF
	if fire_tool in [Nature.LIGHTNING,Nature.IGNITE,Nature.DOUSE]:
		deck=_deck_target(screen,point,fire_tool==Nature.DOUSE)
		if deck!=Vector3.INF: point=deck
	if point==Vector3.INF: return
	var at:=Vector2i(roundi(point.x),roundi(point.z))
	if fire_tool>=sim.powers.VOID:
		sim.powers.cast(sim,fire_tool,at)
		return
	if fire_tool==Nature.LIGHTNING:
		Nature.cast(sim,point,true)
		if deck!=Vector3.INF: notify("Rayo · puente en llamas" if sim.weather.lit else "Rayo · impacto en el puente")
		else: notify("Rayo · "+("Incendio" if sim.weather.lit else "Impacto"))
		return
	if deck!=Vector3.INF:
		if fire_tool==Nature.DOUSE: _douse(at,true)
		elif Nature.cast(sim,deck,false): notify("Incendio en el puente")
		else: notify("No se pudo incendiar el puente")
		return
	var px:=size.y/camera.size
	var dist:=INF
	var aim:=at
	# A click can hit the crown of a tall tree several cells above its trunk.
	for z in range(at.y-8,at.y+9):
		for x in range(at.x-8,at.x+9):
			var c:=Vector2i(x,z)
			if not eco.trees.has(c) or (fire_tool==Nature.DOUSE and not sim.wild.fires.has(c)): continue
			var tree:=eco.trees[c]
			var bottom:=camera.unproject_position(tree.point)
			var top:=camera.unproject_position(tree.point+Vector3.UP*tree.height())
			var d:=Geometry2D.get_closest_point_to_segment(screen,bottom,top).distance_to(screen)
			if d<dist and d<maxf(5.,px*.72):
				aim=c
				dist=d
	if fire_tool==Nature.DOUSE: _douse(aim,false)
	elif Nature.cast(sim,_cell_point(aim),false): notify("Incendio iniciado")
	else: notify("El fuego se apaga en el agua")

func _douse(aim:Vector2i,bridge:bool):
	var count:=sim.wild.douse(aim)
	for local in sim.routes.towns: count+=sim.wild.Brigade.cool(local,aim,5)
	notify(("Puente · " if bridge else "")+"Focos apagados · %d"%count)

func notify(text:String):
	message=text
	timeout=2.35

func _input(event:InputEvent):
	if event is InputEventMouse: pointer=event.position

func update_view(dt:float,follow:int,f:float):
	fraction=f
	if follow>=sim.animals.size(): select_town(town.people[follow-sim.animals.size()].village)
	followed=follow
	if selected and not selected.alive:
		selected=null
		notify("El árbol ya no está disponible")
	if stone!=NONE and not eco.stones.has(stone):
		stone=NONE
		notify("La roca ya fue extraída")
	if planting or creature>=0 or fire_tool:
		var mouse:=get_local_mouse_position() if pointer==Vector2.INF else pointer
		preview=NONE if get_parent().toolbar.covers(mouse) else ground_cell(mouse)
	if timeout>0.: timeout-=dt
	queue_redraw()

func ground_cell(screen:Vector2) -> Vector2i:
	var point:=ground_point(screen)
	return NONE if point==Vector3.INF else Vector2i(roundi(point.x),roundi(point.z))

func ground_point(screen:Vector2) -> Vector3:
	var origin:=camera.project_ray_origin(screen)
	var ray:=camera.project_ray_normal(screen)
	var length:=(32.-origin.y)/ray.y
	while length<camera.far:
		var p:=origin+ray*length
		if p.y< -16.: break
		if absf(p.x)<=sim.map.extent and absf(p.z)<=sim.map.extent and p.y<=sim.map.height(p.x,p.z):
			for j in 5:
				var step:=.4/pow(2.,j+1)
				length+=step if p.y>sim.map.height(p.x,p.z) else -step
				p=origin+ray*length
			var cell:=Vector2i(roundi(p.x),roundi(p.z))
			return p if sim.nav.area.has_point(cell) else Vector3.INF
		length+=.4
	return Vector3.INF

func _cell_point(c:Vector2i) -> Vector3:
	return Vector3(c.x,sim.map.height(c.x,c.y),c.y)

func plant_at(c:Vector2i):
	if not sim.nav.area.has_point(c):
		notify("Fuera de la zona de siembra")
		return
	if eco.seeds<1:
		notify("Recoge manzanas para obtener semillas")
		planting=false
		return
	var sprout:=eco.sow(c)
	if not sprout:
		notify("Busca tierra húmeda, libre y con poca pendiente")
		return
	clear()
	selected=sprout
	notify("Manzano sembrado")

func action(code:int):
	if code in [KEY_L,KEY_O,KEY_F2,KEY_F4,KEY_P]:
		strategy_panel.tab=""
		routes_open=false
		port_open=false
		harbor.tracking=false
		realms_open=false
	match code:
		KEY_J,KEY_U: get_parent().command(code)
		KEY_V: get_parent().show_routes()
		KEY_L,KEY_O:
			if sim.map.version==1:
				notify("Estas opciones requieren un valle nuevo con F9")
			elif town and not town.living.is_empty():
				family_open=code==KEY_L and not (family_open and camp_open)
				trades_open=code==KEY_O and not (trades_open and camp_open)
				camp_open=true
				opened=false
				planting=false
				if _founder(): page=town.living.find(town.people[followed-sim.animals.size()])/6
		KEY_PAGEUP,KEY_PAGEDOWN:
			if camp_open and town:
				page=posmod(page+(1 if code==KEY_PAGEDOWN else -1),_pages())
		KEY_F4:
			if town and not town.living.is_empty():
				camp_open=not camp_open
				opened=false
				planting=false
		KEY_F2:
			camp_open=false
			opened=not opened
			if not opened: planting=false
		KEY_P:
			if planting:
				planting=false
			else:
				clear()
				opened=true
				camp_open=false
				planting=true
		KEY_G:
			set_speed(speed%5+1)
		KEY_F:
			if not selected: return
			var fruit:=eco.harvest(selected)
			if fruit>0:
				var extra:="    +%d semillas"%fruit if selected.kind==2 else ""
				notify("+%d fruta%s"%[fruit,extra])
			else:
				notify("Sin fruta libre para recoger")
		KEY_X:
			if selected:
				var n:=eco.fell(selected)
				if n>0:
					get_parent().soundscape.manual(selected.cell,true)
					notify("+%d madera"%n)
					selected=null
				else: notify("Deja crecer el árbol antes de talarlo")
			elif stone!=NONE:
				var n:=eco.mine(stone)
				if n>0:
					get_parent().soundscape.manual(stone,false)
					notify("+%d piedra"%n)
				stone=NONE

# Returns a follow index, -1 for a terrain selection, or -2 for a HUD click.
func pick_human(screen:Vector2) -> int:
	if not town or planting or port_open or realms_open or routes_open or strategy_panel.choosing: return -1
	for rect in panels:
		if rect.has_point(screen): return -1
	var px:=size.y/camera.size
	var radius:=Vector2(maxf(4.,px*.42),maxf(5.,px*.77))
	var best:=1.
	var who:=-1
	for local in sim.routes.towns:
		for p in local.living:
			if p.sheltered: continue
			var pos:Vector3
			if camp.crowd.centers.has(p.id): pos=camp.crowd.center(p)
			elif camp.battle.formation.positions.has(p.id):
				pos=camp.battle.formation.positions[p.id]+Vector3.UP*Camp.height_of(p)*.52
			elif camp.figures.has(p.id) and camp.figures[p.id].visible:
				pos=camp.figures[p.id].position+Vector3.UP*camp.figures[p.id].scale.y*.52
			else: pos=p.current+Vector3.UP*Camp.height_of(p)*.52
			var dist:=((camera.unproject_position(pos)-screen)/radius).length_squared()
			if dist<best:
				best=dist
				who=p.id
	if who<0: return -1
	clear()
	select_town(town.people[who].village)
	return sim.animals.size()+who

func click(screen:Vector2,check_people:=true) -> int:
	for code in actions:
		if actions[code].has_point(screen):
			action(code)
			return -1 if code==KEY_P else -2
	for id in relatives:
		if relatives[id].has_point(screen) and town.people[id].alive:
			clear()
			select_town(town.people[id].village)
			page=town.living.find(town.people[id])/6
			return sim.animals.size()+id
	for id in residents:
		if residents[id].has_point(screen) and town.people[id].alive:
			clear()
			return sim.animals.size()+id
	if check_people:
		var human:=pick_human(screen)
		if human>=0: return human
	for i in plots:
		if plots[i].has_point(screen):
			clear()
			field_id=i
			return -1
	for i in buildings:
		if buildings[i].has_point(screen):
			clear()
			hut_id=i
			return -1
	for rect in panels:
		if rect.has_point(screen): return -2
	if planting:
		plant_at(ground_cell(screen))
		return -1
	clear()
	var px:=size.y/camera.size
	var best:=clampf(px*.5,5.,18.)
	var id:=-1
	if town:
		for local in sim.routes.towns:
			if local.settled() and local.living.is_empty(): continue
			for i in local.works.gates.size():
				if local.damage.leveled(Town.Damage.GATE,i): continue
				var base:=local.point(local.works.gates[i].cell)
				var top:=camera.unproject_position(base+Vector3.UP*3.1)
				if Geometry2D.get_closest_point_to_segment(screen,camera.unproject_position(base),top).distance_to(screen)<px*1.84:
					select_town(local.number)
					get_parent().open_forts(i)
					return -2
			for i in local.mill.sites.size():
				if local.damage.leveled(Town.Damage.MILL,i): continue
				var base:=local.mill.base(local,i)
				var height:float=[5.2,2.7,3.1,3.3,4.9][i] if i<local.mill.completed else 1.4
				var top:=camera.unproject_position(base+Vector3.UP*height)
				if Geometry2D.get_closest_point_to_segment(screen,camera.unproject_position(base),top).distance_to(screen)<px*1.2:
					select_town(local.number)
					get_parent().open_mills(i)
					return -2
			for i in local.huts.size():
				if local.damage.leveled(Town.Damage.HOUSE,i): continue
				var h:=local.huts[i]
				var top:=h.base+Vector3.UP*(.16+h.progress()*1.18)
				var distance:=camera.unproject_position(top).distance_to(screen)
				if distance<px*((1. if h.kind==0 else 1.5)+.36*h.progress()):
					select_town(local.number)
					hut_id=i
					return -1
			if not local.fields.is_empty():
				var cell:=ground_cell(screen)
				for i in local.fields.size():
					if local.damage.leveled(Town.Damage.CROP,i): continue
					if Rect2i(local.fields[i].origin,Town.Plan.SIZES[Town.Plan.FIELD]).has_point(cell):
						select_town(local.number)
						field_id=i
						return -1
	if camp.far: return -1
	for i in sim.positions.size():
		if sim.animals[i].action==Walkers.ABSENT: continue
		var pos:=sim.interpolated(i,fraction)+Vector3.UP*.4
		var d:=camera.unproject_position(pos).distance_to(screen)
		if d<best:
			best=d
			id=i
	if id>=0: return id
	var nearest:=INF
	var up:=Vector3.UP.lerp(camera.basis.y,.63).normalized()
	var scale_y:=up.dot(camera.basis.y)*px
	for c in eco.trees:
		var t:=eco.trees[c]
		var base:=camera.unproject_position(t.point)
		var h:=t.height()
		var width:=h*px*.77
		var uv:=Vector2((screen.x-base.x)/width+.5,1.+(screen.y-base.y)/(h*scale_y))
		if uv.x<0. or uv.y<0. or uv.x>=1. or uv.y>=1.: continue
		if forest.hidden and h>2. and absf(base.x/size.x-.5)<.115 and base.y>size.y*.5 and base.y<size.y*.825: continue
		var mask:=forest.masks[t.art if t.stage>0 else 14]
		if mask.get_pixel(int(uv.x*mask.get_width()),int(uv.y*mask.get_height())).a<.5: continue
		var depth:=(camera.position-t.point).dot(camera.basis.z)
		if depth<nearest:
			nearest=depth
			selected=t
	if not selected:
		for c in eco.stones:
			var p:=camera.unproject_position(_cell_point(c)+Vector3.UP*eco.stones[c]*.31)
			var d:=p.distance_to(screen)
			if d<maxf(5.,px*eco.stones[c]) and d<nearest:
				stone=c
				nearest=d
	return -1

func _text(pos:Vector2,s:String,color:=TEXT,points:=12):
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

func _panel(rect:Rect2):
	panels.append(rect)
	draw_rect(rect.grow(2.),Color("111b1d"))
	draw_rect(rect,LINE)
	draw_rect(rect.grow(-1.),BASE)
	draw_rect(Rect2(rect.position,Vector2(32,2)),GOLD)

func _button(box:Rect2,label:String,key:int,enabled:=true):
	var hover:=box.has_point(get_local_mouse_position())
	var bg:=Color("415d46") if enabled else Color("263632")
	if enabled:
		actions[key]=box
		if hover: bg=Color("577c4d")
	draw_rect(box,bg)
	draw_rect(box,Color("789164") if enabled else LINE,false)
	_text(box.position+Vector2(7,15),label,TEXT if enabled else Color("87978a"),11)

func _bar(p:Vector2,w:int,value:float,col:Color):
	draw_rect(Rect2(p,Vector2(w,5)),Color("0c191c"))
	draw_rect(Rect2(p,Vector2(roundf(w*clampf(value,0.,1.)),5)),col)

func _marker(world:Vector3,color:Color):
	var p:=camera.unproject_position(world).round()
	for i in 5:
		draw_rect(Rect2(p+Vector2(i-5,i-10),Vector2(11-i*2,3)),INK)
	for i in 4:
		draw_rect(Rect2(p+Vector2(i-4,i-10),Vector2(9-i*2,2)),color)

func _founder() -> bool:
	return followed>=sim.animals.size()

func _draw_walk(p:Town.Person):
	var pos:=camp.battle.point(camp,p.id)
	var start:=camera.unproject_position(pos)
	for j in range(p.waypoint,p.path.size()):
		var end:=camera.unproject_position(town.point(Vector2i(p.path[j])))
		draw_dashed_line(start,end,INK,3.,5.)
		draw_dashed_line(start,end,GOLD,1.,5.)
		start=end
	if p.sheltered:
		var slot:=p.service.refuge
		var home:=town.huts[p.hut] if slot.x<0 else sim.routes.towns[slot.x].huts[slot.y]
		_marker(home.base+Vector3.UP*2.88,LEAF)
	else:
		_marker(pos+Vector3.UP*2.22,LEAF)

func _pages() -> int:
	return maxi(1,ceili(town.living.size()/6.))

func _draw_group():
	var o:=Vector2(size.x-201,12)
	var expanded:=not town.fields.is_empty()
	var compact:=town.fields.size()>3 or town.huts.size()>5
	var height:=244+town.fields.size()*20+maxi(0,town.huts.size()-2)*18 if expanded else 240
	if compact: height=370
	if family_open or trades_open: height=377
	_panel(Rect2(o,Vector2(189,height+26)))
	var living:int=sim.routes.census(town.number).own if town.number<sim.routes.realms.seats.size() else town.living.size()
	var title:String="Oficios" if trades_open else "Familias" if family_open else (Network.Realms.place_name(town.number) if sim.map.version>1 else "Campamento")
	_text(o+Vector2(10,21),title,TEXT,14)
	_text(o+Vector2(138,20),"×%d  F4"%speed,GOLD,11)
	var food:="%d hab.    ·    %d de fruta"%[living,town.pantry]
	if expanded: food="%d hab.  ·  %d fruta  ·  %d grano"%[living,town.pantry,town.grain]
	if trades_open: food="%d habitantes   ·   %d clases"%[living,town.trades.lessons]
	if family_open: food="Año %d   ·   %d hab.   ·   %d plazas"%[1+town.family.clock/Town.Family.YEAR,living,town.family.beds(town)]
	_text(o+Vector2(10,39),food,LEAF,11)
	page=clampi(page,0,_pages()-1)
	for j in mini(6,town.living.size()-page*6):
		var p:=town.living[page*6+j]
		var at:=o+Vector2(7,46+19*j)
		var box:=Rect2(at,Vector2(175,19))
		residents[p.id]=box
		if followed==sim.animals.size()+p.id or box.has_point(get_local_mouse_position()):
			draw_rect(box,Color("425c48"))
		_text(at+Vector2(3,14),str(j+1),DIM,10)
		draw_texture_rect_region(camp.art.portrait(p),Rect2(at+Vector2(14,1),Vector2(18,18)),Rect2(6,0,18,18))
		_text(at+Vector2(36,14),p.first_name,TEXT,11)
		var label:=p.activity()
		if p.task==Town.EAT and p.reserved==2: label="Come pan"
		if p.task==Town.DRINK and p.walking() and p.objective==town.site.water and town.inland(): label="Va al manantial"
		if p.task==Town.MEET and p.objective!=town.site.store and p.objective!=town.site.water:
			label="Va al patio" if p.walking() else "En el patio"
			if p.id in sim.routes.campaign.defenders and town.works.alarm>=0: label="Va al portón" if p.walking() else "En guardia"
		if p.task==Town.ENGINEER: label="Va a la obra" if p.walking() else ("Pavimentando" if town.works.job==town.works.ROAD else "Fortificando")
		if p.task==Town.DRINK and p.walking() and p.objective!=town.site.water: label="Va al pozo"
		if p.task==Town.TRAIN: label="Entrenamiento"
		if p.task==Town.CRAFT and town.tech.order>=0: label="Fabrica "+town.tech.ITEMS[town.tech.order].to_lower()
		if p.cargo!=Town.EMPTY and p.task<Town.MIGRATE: label="%d de %s"%[p.load_count,Town.GOODS[p.cargo]]
		if p.service.alert: label=p.activity()
		if family_open:
			var role:=Town.Family.stage(p.age)
			if p.due>0: role="Espera bebé"
			elif p.partner>=0: role="Con "+town.people[p.partner].first_name
			label="%d a.   %s"%[p.age,role]
		if trades_open:
			label=Town.Trades.title(p)
			if p.peer>=0: label=p.activity()
			elif p.service.unit: label+="  %d"%p.service.xp
			elif p.trade>=0: label+="  "+str(p.skill[p.trade])
		var accent:=p.due>0 or (p.cargo!=Town.EMPTY and not family_open)
		if trades_open: accent=p.peer>=0 or (p.trade>=0 and p.skill[p.trade]>=Town.Trades.MASTER)
		_text(at+Vector2(77,14),label,GOLD if accent else DIM,10)
	draw_line(o+Vector2(10,165),o+Vector2(179,165),LINE)
	if sim.map.version>1:
		_button(Rect2(o+Vector2(7,171),Vector2(73,21)),"L  Aldea" if family_open else "L  Familias",KEY_L)
		_button(Rect2(o+Vector2(84,171),Vector2(65,21)),"O  Aldea" if trades_open else "O  Oficios",KEY_O)
		_button(Rect2(o+Vector2(151,171),Vector2(16,21)),"‹",KEY_PAGEUP,_pages()>1)
		_button(Rect2(o+Vector2(168,171),Vector2(16,21)),"›",KEY_PAGEDOWN,_pages()>1)
		if _pages()>1: _text(o+Vector2(108,20),"%d/%d"%[page+1,_pages()],DIM,10)
	else: _text(o+Vector2(10,187),"Valle clásico",DIM,11)
	o.y+=26
	if trades_open:
		_draw_trades(o)
		return
	if family_open:
		_draw_family(o)
		return
	if expanded:
		_draw_production(o,compact)
		return
	for i in town.huts.size():
		var h:=town.huts[i]
		var at:=o+Vector2(10,181+31*i)
		buildings[i]=Rect2(at-Vector2(0,13),Vector2(168,29))
		_text(at,"Refugio %d"%(i+1),TEXT,11)
		_text(at+Vector2(74,0),Town.STAGES[h.stage],LEAF,11)
		_bar(at+Vector2(0,6),168,h.progress(),GOLD if h.stage<4 else LEAF)

func _relative(id:int) -> String:
	var p:=town.people[id]
	return p.first_name+("" if p.alive else " †")

func _relatives(at:Vector2,label:String,ids:Array,shade:Color):
	_text(at,label,DIM,10)
	at.x+=40
	for id in ids:
		var name:=_relative(id)
		var width:=font.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		var rect:=Rect2(at-Vector2(2,12),Vector2(width+4,15))
		if town.people[id].alive:
			relatives[id]=rect
			if rect.has_point(get_local_mouse_position()): draw_rect(rect,LINE)
			draw_line(at+Vector2(0,2),at+Vector2(width,2),LINE)
		_text(at,name,shade,10)
		at.x+=width+8

func _draw_trades(o:Vector2):
	var book:=town.trades
	if not _founder():
		_text(o+Vector2(10,186),"Oficios en la aldea",GOLD,12)
		for i in Town.Trades.NAMES.size():
			var active:=0
			for member in town.living:
				if not member.service.unit and member.age>=18 and member.trade==i: active+=1
			var y:=205+16*i
			_text(o+Vector2(10,y),Town.Trades.NAMES[i],TEXT,11)
			_text(o+Vector2(98,y),str(active),LEAF,11)
			_text(o+Vector2(117,y),Town.Trades.TOOLS[i],DIM,10)
		draw_line(o+Vector2(10,294),o+Vector2(179,294),LINE)
		_text(o+Vector2(10,310),"%d clases   ·   %d herramientas"%[book.lessons,book.tools.size()],GOLD,10)
		_text(o+Vector2(10,327),"%d sucesiones en la aldea"%book.successions,TEXT,11)
		_text(o+Vector2(10,343),"Heredados   %d útiles · %d casas"%[book.inherited_tools,book.inherited_homes],DIM,10)
		_text(o+Vector2(10,363),"Elige a alguien para ver su oficio",LEAF,10)
		return
	var p:=town.people[followed-sim.animals.size()]
	_text(o+Vector2(10,185),p.first_name+"   ·   "+Town.Trades.rank_name(p),GOLD,12)
	var intro:="Aprende al trabajar" if p.age>=18 else "Aprenderá a partir de los 8 años"
	if p.age>=8 and p.age<18: intro="Aprende de su familia"
	if p.trade>=0: intro=Town.Trades.title(p)+"   ·   +%d %%"%book.bonus(p,p.trade) if p.age>=18 else "Aprendiz de "+Town.Trades.title(p).to_lower()
	if p.peer>=0:
		intro=("Enseña a " if p.task==Town.TEACH else "Aprende de ")+town.people[p.peer].first_name
	elif p.teacher>=0 and p.age<18: intro="%d clases   ·   Última con %s"%[p.lessons,town.people[p.teacher].first_name]
	if p.service.unit: intro=Town.Trades.title(p)+" · %d exp."%p.service.xp
	_text(o+Vector2(10,202),intro,LEAF,11)
	for i in Town.Trades.NAMES.size():
		var y:=219+14*i
		var quantity:=book.tools.count(Vector2i(i,p.id))
		if quantity>0: _text(o+Vector2(77,y),str(quantity),GOLD,9)
		var shade:=GOLD if i==p.trade else LEAF
		_text(o+Vector2(10,y),Town.Trades.NAMES[i],shade if i==p.trade else TEXT,10)
		_bar(o+Vector2(88,y-7),63,p.skill[i]/100.,shade)
		_text(o+Vector2(157,y),str(p.skill[i]),DIM,10)
	draw_line(o+Vector2(10,298),o+Vector2(179,298),LINE)
	var gear:=book.possessions(p)
	var items:="Sin herramientas" if gear.is_empty() else ", ".join(gear)
	if gear.size()==1 and town.tech.era()>=2: items+=(" · Reforzada" if town.tech.era()==2 else " · Forjada")
	if gear.size()>2: items="%d útiles   ·   Cantidad en dorado"%gear.size()
	if p.service.unit: items=p.service.pieces(p.gear).replace("coraza y casco","coraza/casco")
	_text(o+Vector2(10,314),items,TEXT,10)
	var titles:=book.titles(town,p.id)
	if titles.is_empty(): _text(o+Vector2(10,330),"Sin casas en propiedad",DIM,10)
	else:
		_text(o+Vector2(10,331),"Propiedad",DIM,10)
		for j in titles.size():
			var id:=titles[j]
			var label:="R"+str(id+1) if id<2 else "V"+str(id-4)
			var box:=Rect2(o+Vector2(64+j*24,319),Vector2(22,15))
			buildings[id]=box
			draw_rect(box,LINE if box.has_point(get_local_mouse_position()) else Color("344f43"))
			_text(box.position+Vector2(4,11),label,LEAF,10)
	if p.received>0:
		_text(o+Vector2(10,348),"Última herencia   ·   %d en total"%p.received,GOLD,10)
		_text(o+Vector2(10,364),p.bequest,TEXT,11)
	elif p.peer>=0:
		var tutor:=town.people[p.peer] if p.task==Town.STUDY else p
		_text(o+Vector2(10,350),"Clase de "+Town.Trades.title(tutor).to_lower(),GOLD,11)
		_bar(o+Vector2(10,358),167,1.-float(p.remaining)/Town.Trades.LESSON,LEAF)
	elif p.teacher>=0:
		_text(o+Vector2(10,351),"Clases en familia   ·   %d"%p.lessons,DIM,10)
		_relatives(o+Vector2(10,366),"Guía",[p.teacher],LEAF)
	else:
		_text(o+Vector2(10,352),"Especialista a los 12 puntos",DIM,10)
		_text(o+Vector2(10,366),"Maestría a los 70 puntos",DIM,10)

var family_tick:=-1
var family_counts:=Vector4i.ZERO
var family_town:Town
var family_size:=-1

func _count_families():
	if family_town==town and family_tick==town.tick and family_size==town.living.size(): return
	family_town=town
	family_tick=town.tick
	family_size=town.living.size()
	family_counts=Vector4i.ZERO
	for person in town.living:
		if person.partner>=0 and person.female: family_counts.x+=1
		if person.age<18: family_counts.y+=1
		if person.age>=60: family_counts.z+=1
		if person.due>0: family_counts.w+=1

func _draw_family(o:Vector2):
	_count_families()
	var family:=town.family
	_text(o+Vector2(10,187),"Parejas %d  ·  Menores %d  ·  60+ %d"%[family_counts.x,family_counts.y,family_counts.z],GOLD,10)
	_text(o+Vector2(10,204),"Nacimientos %d   ·   Muertes %d"%[family.births,family.deaths],DIM,10)
	draw_line(o+Vector2(10,213),o+Vector2(179,213),LINE)
	if _founder():
		var p:=town.people[followed-sim.animals.size()]
		_text(o+Vector2(10,232),"%s   ·   Generación %d"%[p.first_name,p.generation],TEXT,12)
		var parents:="Fundador" if p.id<6 else "De otro valle"
		if p.id<6 and p.female: parents="Fundadora"
		if p.mother>=0: _relatives(o+Vector2(10,249),"Padres",[p.mother,p.father],TEXT)
		else: _text(o+Vector2(10,249),parents,DIM,11)
		if p.partner>=0:
			_relatives(o+Vector2(10,266),"Pareja",[p.partner],GOLD)
			if p.due>0: _text(o+Vector2(103,266),"Bebé en %d s"%ceili((p.due-family.clock)*.1),GOLD,10)
		elif p.age>=18: _text(o+Vector2(10,266),"Sin pareja",DIM,11)
		else:
			_text(o+Vector2(10,266),Town.Family.stage(p.age),GOLD,11)
		if p.age>=18:
			if p.children.is_empty(): _text(o+Vector2(10,283),"Sin hijos",DIM,10)
			else: _relatives(o+Vector2(10,283),"Hijos",p.children,LEAF)
		else:
			_text(o+Vector2(10,283),"Mayoría de edad a los 18 años",DIM,10)
		if p.home<0:
			_text(o+Vector2(10,300),"En espera de vivienda",GOLD,11)
		else:
			var home:=town.huts[p.home]
			buildings[p.home]=Rect2(o+Vector2(8,287),Vector2(171,17))
			if buildings[p.home].has_point(get_local_mouse_position()): draw_rect(buildings[p.home],LINE)
			_text(o+Vector2(10,300),"Hogar   "+(home.title(p.home) if home.stage==4 else "En obras"),DIM,11)
	else:
		_text(o+Vector2(10,233),"Vida en la aldea",TEXT,13)
		_text(o+Vector2(10,252),"Bebés en camino   %d"%family_counts.w,LEAF,11)
		_text(o+Vector2(10,269),"Inmigrantes %d · Salidas %d"%[town.immigrants,town.emigrants] if town.immigrants+town.emigrants>0 else "Llegadas de otros valles   %d"%family.arrivals,DIM,11)
		var expected:=family_size+family_counts.w+town.arrivals_due
		var places:=family.beds(town,false)
		var limit:=family.growth_limit(town,expected,places)
		if town.completed>=2 and expected>places: limit="Faltan %d plazas permanentes"%(expected-places)
		_text(o+Vector2(10,289),"Recursos y vivienda disponibles" if limit.is_empty() else limit,LEAF if limit.is_empty() else GOLD,10)
		_text(o+Vector2(10,302),"Elige un nombre para ver su familia.",TEXT,10)
	draw_line(o+Vector2(10,310),o+Vector2(179,310),LINE)
	_text(o+Vector2(10,327),"Último suceso",GOLD,11)
	var news:="El grupo busca refugio" if family.recent.is_empty() else family.recent[-1]
	draw_multiline_string(font,o+Vector2(10,345),news,HORIZONTAL_ALIGNMENT_LEFT,169,10,2,DIM)

func _draw_production(o:Vector2,compact:bool):
	var y:=182
	var total:=town.family.beds(town)
	_count_families()
	var need:=family_size+family_counts.w+town.arrivals_due
	if need>total:
		_text(o+Vector2(10,y),"Sin cama  %d"%(need-total),GOLD,11)
	else:
		_text(o+Vector2(10,y),"Camas  %d/%d"%[need,total],LEAF,11)
	_text(o+Vector2(105,y),"Semillas  %d"%town.seeds,GOLD,10)
	for i in range(2,mini(5,town.huts.size())):
		var h:=town.huts[i]
		y+=18
		var rect:=Rect2(o+Vector2(7,y-13),Vector2(175,17))
		buildings[i]=rect
		if i==hut_id or rect.has_point(get_local_mouse_position()): draw_rect(rect,Color("37534a"))
		_text(o+Vector2(10,y),h.title(i),TEXT,11)
		if not town.damage.available(Town.Damage.HOUSE,i): _text(o+Vector2(116,y),"Dañado",GOLD,11)
		elif h.stage==4: _text(o+Vector2(116,y),"En uso",LEAF,11)
		else: _bar(o+Vector2(105,y-7),71,h.progress(),GOLD)
	if compact:
		y+=18
		var houses:=maxi(0,town.huts.size()-5)
		_text(o+Vector2(10,y),"Viviendas %d ›"%houses,GOLD,10)
		if houses>0: actions[KEY_U]=Rect2(o+Vector2(7,y-13),Vector2(88,17))
		var start:=maxi(5,town.huts.size()-3)
		if hut_id>=5: start=5+(hut_id-5)/3*3
		for i in range(start,mini(start+3,town.huts.size())):
			var r:=Rect2(o+Vector2(98+(i-start)*28,y-12),Vector2(24,16))
			buildings[i]=r
			draw_rect(r,Color("425c48") if i==hut_id or r.has_point(get_local_mouse_position()) else LINE)
			_text(r.position+Vector2(8,12),str(i-4),TEXT,10)
			if town.huts[i].stage<4: _bar(r.position+Vector2(0,14),24,town.huts[i].progress(),GOLD)
	y+=19
	_text(o+Vector2(10,y),"Madera  %d     Piedra  %d"%[town.stock.x,town.stock.y],DIM,11)
	y+=10
	draw_line(o+Vector2(10,y),o+Vector2(179,y),LINE)
	_text(o+Vector2(10,y+16),"Cultivos  %d"%town.fields.size(),GOLD,12)
	_text(o+Vector2(118,y+16),"Visitar  ›",DIM,10)
	actions[KEY_J]=Rect2(o+Vector2(7,y+2),Vector2(172,18))
	y+=21
	var first:=maxi(0,field_id)/9*9
	for i in range(first,mini(first+9,town.fields.size())):
		var f:=town.fields[i]
		if compact:
			var tile:=Rect2(o+Vector2(9+(i%3)*57,y+((i-first)/3)*22),Vector2(54,20))
			plots[i]=tile
			var fill:Color=[Color("65513c"),Color("745134"),Color("36545d"),Color("41643c"),Color("88642b"),Color("483c37")][f.stage]
			draw_rect(tile,fill)
			if i==field_id or tile.has_point(get_local_mouse_position()): draw_rect(tile,GOLD,false)
			_text(tile.position+Vector2(4,13),f.title()+" "+str(i+1),TEXT,9 if i>=9 else 10)
			if f.stage==Town.Field.GROWING: _bar(tile.position+Vector2(1,15),52,f.progress(),LEAF)
			continue
		var rect:=Rect2(o+Vector2(7,y+i*20),Vector2(175,19))
		plots[i]=rect
		if i==field_id or rect.has_point(get_local_mouse_position()): draw_rect(rect,Color("37534a"))
		_text(rect.position+Vector2(3,14),f.title()+" "+str(i+1),TEXT,10)
		var status:String=Town.Field.STAGES[f.stage]
		if f.stage==Town.Field.GROWING: status="Brote   %d %%"%floori(f.progress()*100.)
		if f.worker>=0: status=town.people[f.worker].activity()
		_text(rect.position+Vector2(78,14),status,GOLD if f.stage==Town.Field.RIPE else LEAF,10)

func _draw_details(o:Vector2):
	if field_id>=0:
		var f:=town.fields[field_id]
		_text(o+Vector2(12,19),"%s %d   ·   %s"%[f.title(),field_id+1,Town.Field.STAGES[f.stage]],LEAF,13)
		_text(o+Vector2(12,38),"Fertilidad %d %%   ·   Humedad %d %%   ·   %d cosechas"%[roundi(f.fertility*100.),roundi(f.moisture*100.),f.harvests],TEXT,11)
		var info:="Rendimiento  %d de grano"%f.output
		if f.worker>=0:
			var person:=town.people[f.worker]
			info=person.first_name+" · "+person.activity()
		elif f.stage==Town.Field.GROWING: info="Madurará en %d s"%ceili((f.duration-f.elapsed)*.1)
		elif f.stage==Town.Field.RIPE and town.granary<0: info="Falta el granero"
		elif f.stage==Town.Field.RIPE and town.grain+f.output-1>town.grain_capacity(): info="Granero lleno"
		_text(o+Vector2(12,59),info,GOLD,11)
		_bar(o+Vector2(195,53),121,f.progress(),LEAF)
		return
	if hut_id>=0:
		var h:=town.huts[hut_id]
		_text(o+Vector2(12,19),h.title(hut_id)+"   ·   "+Town.STAGES[h.stage],LEAF,13)
		_text(o+Vector2(12,38),"Recibido   %d madera   ·   %d piedra   ·   %d viajes"%[h.delivered.x,h.delivered.y,h.deliveries],TEXT,11)
		var status:="Capacidad de tres personas"
		if h.kind==Town.GRANARY: status="%d/%d grano  ·  %d semillas"%[town.grain,town.grain_capacity(),town.seeds]
		if h.kind==Town.DEPOT: status="%d/32 madera  ·  %d/18 piedra"%[town.stock.x,town.stock.y]
		if h.beds()>0:
			var occupied:=0
			for member in town.living:
				if member.home==hut_id: occupied+=1
			status="%d de %d plazas ocupadas"%[occupied,h.beds()]
		if h.stage<4:
			var need:Vector2i=h.bill()+h.used-h.delivered
			status="Faltan %d madera y %d piedra"%[maxi(0,need.x),maxi(0,need.y)]
			if h.ready(): status="Listo para construir" if h.builder<0 else "Trabaja "+town.people[h.builder].first_name
		_text(o+Vector2(12,59),status,GOLD,11)
		if h.owner>=0:
			_relatives(o+Vector2(194,59),"Titular",[h.owner],LEAF)
		else: _bar(o+Vector2(194,53),122,h.progress(),LEAF)
		return
	var p:=town.people[followed-sim.animals.size()]
	var armed:=p.service.unit!=0 or p.task in [Town.MARCH,Town.WITHDRAW,Town.TRAIN] or p.id in sim.routes.campaign.defenders
	_icon(camp.art.sprite(p,town.tick,true) if armed else camp.art.portrait(p),o)
	var age:="%d años"%p.age if p.age!=1 else "1 año"
	if p.age<1: age="Menos de 1 año"
	var activity:=p.activity()
	if p.task==Town.EAT and p.reserved==2: activity="Come pan"
	if p.task==Town.DRINK and p.walking() and p.objective!=town.site.water: activity="Va al pozo"
	if p.task==Town.DRINK and p.walking() and p.objective==town.site.water and town.inland(): activity="Va al manantial"
	if p.service.alert==0 and p.task==Town.MEET and p.objective!=town.site.store and p.objective!=town.site.water: activity="Va al patio" if p.walking() else "En el patio"
	if p.task==Town.CRAFT and town.tech.order>=0: activity="Fabrica "+town.tech.ITEMS[town.tech.order].to_lower()
	_text(o+Vector2(66,19),"%s  ·  %s  ·  %s"%[p.first_name,age,activity],LEAF,12)
	var info:=Town.Family.stage(p.age)+"   ·   Generación "+str(p.generation) if sim.map.version>1 else "Viajes completados  %d"%p.trips
	if p.trade>=0 and p.age>=18: info=Town.Trades.title(p)+"   ·   "+Town.Trades.rank_name(p)
	if p.peer>=0: info=("Enseña a " if p.task==Town.TEACH else "Aprende de ")+town.people[p.peer].first_name
	if p.age<1: info="Bebé   ·   %d meses"%Town.Family.months(p,town.family.clock)
	if p.cargo!=Town.EMPTY:
		var destination:="Despensa" if p.hut<0 else town.huts[p.hut].title(p.hut)
		if p.plot>=0: destination="Campo "+str(p.plot+1)
		if p.task>=Town.MIGRATE: destination=Network.Realms.place_name(sim.routes.origin if p.task==Town.RETURNING or (p.task==Town.SAIL and sim.routes.leg==Network.BACK) else sim.routes.dest)
		info="%d de %s  →  "%[p.load_count,Town.GOODS[p.cargo]]+destination
	elif p.task==Town.BUILD: info=town.huts[p.hut].title(p.hut)+" · "+Town.STAGES[town.huts[p.hut].stage+1]
	var kind:=town.trades.specialty(town,p.task)
	if p.cargo==Town.EMPTY and kind>=0 and town.trades.knows(p,kind) and p.task!=Town.BUILD:
		var tool:String=Town.Trades.TOOLS[kind]
		var quality:=["básica","con filo de sílex","reforzada","de precisión"] if kind in [Town.Trades.FARM,Town.Trades.WOOD] else ["básico","de sílex","reforzado","de precisión"]
		if kind==Town.Trades.HAUL: quality=["básica","con cinchas","reforzada","ligera"]
		elif kind==Town.Trades.FRUIT: quality=["básico","con cinchas","reforzado","ligero"]
		info=tool+" "+quality[town.tech.era()]+"   ·   "+Town.Trades.rank_name(p)
	if armed:
		info=Town.Trades.title(p)+" · "+Town.Trades.rank_name(p)+" · %d exp. · %d moral"%[p.service.xp,p.service.morale]
	elif p.age>=18:
		var nature:String=Town.Evac.NATURE[Town.Evac.temper(town,p)]
		if p.service.alert:
			var role:String=Town.Army.TOOLS[p.service.tool] if p.service.alert==Town.Army.RESIST else Town.Trades.title(p)
			info="%s · %s · Salud %d %%"%[nature,role,p.service.health]
		else:
			var summary:=nature+" · "+info
			if font.get_string_size(summary,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>255.:
				summary=nature+" · "+Town.Trades.title(p)+" · "+Town.Trades.rank_name(p) if p.cargo==Town.EMPTY else info
			info=summary
	_text(o+Vector2(66,35),info,GOLD,11)
	for i in 3:
		var at:=o+Vector2(66+85*i,52)
		_text(at,["Hambre","Sed","Energía"][i],TEXT,10)
		_bar(at+Vector2(0,6),76,[p.appetite,p.thirst,p.energy][i],[Color("f4a367"),Color("7bc8eb"),LEAF][i])

func _draw_route():
	var a:=sim.animals[followed]
	var p:=sim.interpolated(followed,fraction)
	var last:=camera.unproject_position(p)
	for i in range(a.waypoint,a.path.size()):
		var target:=camera.unproject_position(_cell_point(Vector2i(a.path[i])))
		draw_dashed_line(last,target,Color("15221dba"),4.,5.)
		draw_dashed_line(last,target,Color("ffe49ae6"),2.,5.)
		last=target
	if a.target and a.target.alive:
		_marker(a.target.point+Vector3.UP*a.target.height(),GOLD)
	if a.action==Walkers.HUNT and a.prey>=0 and sim.animals[a.prey].action!=Walkers.ABSENT:
		_marker(sim.interpolated(a.prey,fraction)+Vector3.UP,Color("ff955e"))
	_marker(p+Vector3.UP*1.4,LEAF)

func _draw_summary():
	var o:=Vector2(size.x-207,12)
	_panel(Rect2(o,Vector2(195,284)))
	_text(o+Vector2(12,22),"Ecosistema",TEXT,15)
	_text(o+Vector2(137,21),"×%d   F2"%speed,GOLD,11)
	var counts:=eco.stages
	_text(o+Vector2(12,42),"%d árboles   ·   %d adultos"%[eco.trees.size(),counts[3]],LEAF)
	_text(o+Vector2(12,59),"%d semillas   ·   %d brotes"%[counts[0],counts[1]],DIM,11)
	_text(o+Vector2(12,75),"%d jóvenes   ·   %d nuevos"%[counts[2],eco.born],DIM,11)
	draw_line(o+Vector2(12,84),o+Vector2(183,84),LINE)
	_text(o+Vector2(12,100),"Recurso",GOLD,11)
	_text(o+Vector2(78,100),"Valle",GOLD,11)
	_text(o+Vector2(129,100),"Bolsa",GOLD,11)
	var rows:=[["Fruta",eco.food,eco.picked],["Madera",eco.available_wood,eco.wood],["Piedra",eco.available_stone,eco.stone]]
	for i in 3:
		var y:=116+i*15
		_text(o+Vector2(12,y),rows[i][0],TEXT,11)
		_text(o+Vector2(78,y),str(rows[i][1]),DIM,11)
		_text(o+Vector2(129,y),str(rows[i][2]),LEAF,11)
	_text(o+Vector2(12,166),"%d animales   ·   %d capturas"%[sim.living(),sim.kills-sim.wild.risk.animals_lost],LEAF,11)
	_text(o+Vector2(12,184),"Caza %d   ·   Ataques %d"%[sim.wild.hunted,sim.wild.attacks],TEXT,11)
	var crew:=0
	var fires:=sim.wild.fires.size()
	for village in sim.routes.towns:
		crew+=village.buckets.size()
		for d in village.damage.sites.values(): fires+=int(d.fire>0)
	_text(o+Vector2(12,201),"Focos %d   ·   Árboles perdidos %d"%[fires,sim.wild.burned],GOLD,11)
	_text(o+Vector2(12,218),"Cubetas %d   ·   Apagados %d"%[crew,sim.wild.extinguished],LEAF,11)
	var risk:=sim.wild.risk
	_text(o+Vector2(12,235),"Bajas · %d pers. · %d animales"%[risk.people_lost,risk.animals_lost],GOLD,11)
	_button(Rect2(o+Vector2(10,250),Vector2(175,22)),"P   Cancelar siembra" if planting else "P   Sembrar manzano  ·  %d"%eco.seeds,KEY_P)

func _icon(texture:Texture2D,o:Vector2):
	var ratio:=texture.get_size().aspect()
	var extent:=Vector2(ratio,1.)*(52./maxf(ratio,1.))
	draw_texture_rect(texture,Rect2((o+Vector2(34,37)-extent*.5).round(),extent.round()),false)

func _draw_selection():
	var o:=Vector2(roundf(size.x*.5)-165,size.y-87)
	_panel(Rect2(o,Vector2(330,75)))
	if _founder() or hut_id>=0 or field_id>=0:
		_draw_details(o)
		return
	if selected:
		var t:=selected
		_icon(forest.species[23 if t.stage==0 else t.art].material.get_shader_parameter("atlas"),o)
		_text(o+Vector2(67,20),Eco.NAMES[t.kind]+"  ·  "+Eco.STAGES[t.stage],LEAF,13)
		if t.stage==3:
			var extra:="    Fruta  %d/%d"%[t.fruit,Eco.CAPACITY] if not Eco.FRUIT[t.kind].is_empty() else ""
			_text(o+Vector2(67,39),"Madera  %d"%t.timber()+extra,TEXT,11)
			if t.reserved>0: _text(o+Vector2(214,39),"Reservados  %d"%t.reserved,DIM,11)
		else:
			_bar(o+Vector2(67,31),123,float(t.age)/t.maturity,LEAF)
			_text(o+Vector2(199,38),"Madurez en %d s"%(t.maturity-t.age),TEXT,11)
		_button(Rect2(o+Vector2(67,46),Vector2(123,21)),"F   Recoger fruta",KEY_F,t.fruit>t.reserved)
		_button(Rect2(o+Vector2(198,46),Vector2(121,21)),"X   Talar",KEY_X,t.timber()>0)
	elif stone!=NONE:
		_text(o+Vector2(14,24),"Roca  ·  %d de piedra"%eco.stone_yield(stone),GOLD,14)
		_button(Rect2(o+Vector2(14,39),Vector2(150,23)),"X   Extraer piedra",KEY_X)
	elif followed>=0:
		var a:=sim.animals[followed]
		var name_tag:String=Walkers.SPECIES[a.kind]
		_icon(forest.fauna[a.kind].mesh.material.get_shader_parameter("atlas"),o)
		_text(o+Vector2(67,21),"%s %d   ·   %s"%[name_tag,followed+1,Walkers.ACTIONS[a.action]],GOLD,13)
		_text(o+Vector2(67,41),"Hambre",TEXT,11)
		_text(o+Vector2(198,41),"Energía",TEXT,11)
		_bar(o+Vector2(67,51),115,a.appetite,Color("f7ad69"))
		_bar(o+Vector2(198,51),115,a.energy,LEAF)

func placement_box() -> Rect2:
	return Rect2(Vector2(roundf(size.x*.5)-211,size.y-42),Vector2(422,30))

func _draw_placement():
	var name_tag:String="Humano" if creature==Walkers.HUMAN else Walkers.SPECIES[creature]
	if preview!=NONE:
		var at:=camera.unproject_position(_cell_point(preview))
		var shade:=LEAF if sim.can_place(creature,preview) else Color("ff805f")
		draw_arc(at,9.,0.,TAU,16,INK,4.)
		draw_arc(at,9.,0.,TAU,16,shade,2.)
		draw_line(at-Vector2(4,0),at+Vector2(4,0),shade,2.)
		draw_line(at-Vector2(0,4),at+Vector2(0,4),shade,2.)
	var pt:=placement_box().position
	_panel(placement_box())
	_text(pt+Vector2(10,20),name_tag+"  ·  "+str(placed),GOLD,11)
	var hint:="Un clic por criatura"
	if timeout>0.: hint=message
	elif creature==Walkers.HUMAN:
		if preview!=NONE and sim.nav.walkable(preview) and sim.human_limit_reached(preview): hint=LIMIT_NOTICE
		elif preview==NONE or not sim.can_place(creature,preview): hint="Busca terreno libre"
		else:
			var host:=sim.host(preview)
			hint="Se unirá a "+Network.Realms.place_name(host.number) if host and not host.living.is_empty() else ("Repoblará el asentamiento" if host else "Fundará una aldea independiente")
	_text(pt+Vector2(118,20),hint,TEXT,10)
	cancel_placement=Rect2(pt+Vector2(337,4),Vector2(80,22))
	draw_rect(cancel_placement,Color("466450"))
	_text(cancel_placement.position+Vector2(9,15),"Terminar",TEXT,11)

var refuge_tally:={}
var sleepers:={}
var shelter_tick:=-1
var shelter_town:Town

func _count_shelter():
	if shelter_town==town and shelter_tick==town.tick: return
	shelter_town=town
	shelter_tick=town.tick
	refuge_tally.clear()
	sleepers.clear()
	for local in sim.routes.towns:
		for person in local.living:
			if not person.sheltered: continue
			var slot:=person.service.refuge
			if slot.x==town.number: refuge_tally[slot.y]=refuge_tally.get(slot.y,0)+1
			if town==local and person.task==Town.REST: sleepers[person.hut]=sleepers.get(person.hut,0)+1

func _draw():
	get_parent().finish_world_step()
	notice=Rect2()
	actions.clear()
	panels.clear()
	plots.clear()
	buildings.clear()
	residents.clear()
	relatives.clear()
	camp.battle.draw(self)
	preload("res://render/bucket_arc.gd").draw(self)
	strategy_panel.map(self)
	if creature>=0:
		tags.draw(self)
		strategy_panel.war_paths(self)
		_draw_placement()
		return
	if camp.far: pass
	elif _founder(): _draw_walk(town.people[followed-sim.animals.size()])
	elif followed>=0: _draw_route()
	if realms_open: realm_panel.map(self)
	elif routes_open and not port_open: route_panel.map(self)
	if town and camp_open and not routes_open and not camp.far:
		_count_shelter()
		var protected:=refuge_tally
		for i in town.huts.size():
			if protected.has(i):
				var refuge:=camera.unproject_position(town.huts[i].base+Vector3.UP*3.05).round()
				draw_rect(Rect2(refuge-Vector2(32,13),Vector2(65,17)),BASE)
				_text(refuge-Vector2(27,1),"A salvo  %d"%protected[i],GOLD,11)
				continue
			var asleep:int=sleepers.get(i,0)
			if asleep>0:
				var sleep_at:=camera.unproject_position(town.huts[i].base+Vector3.UP*3.05).round()
				draw_rect(Rect2(sleep_at-Vector2(18,13),Vector2(36,17)),BASE)
				_text(sleep_at-Vector2(14,1),"Zz  %d"%asleep,LEAF,11)
	if field_id>=0 and not town.damage.leveled(Town.Damage.CROP,field_id): _marker(town.fields[field_id].base+Vector3.UP*1.35,GOLD)
	if hut_id>=0 and not town.damage.leveled(Town.Damage.HOUSE,hut_id):
		var hut:=town.huts[hut_id]
		_marker(hut.base+Vector3.UP*(.5+hut.progress()*2.4),GOLD)
	if selected:
		var up:=Vector3.UP.lerp(camera.basis.y,.63).normalized()
		_marker(selected.point+up*selected.height(),GOLD)
	if stone!=NONE: _marker(_cell_point(stone)+Vector3.UP*eco.stones[stone],GOLD)
	if fire_tool and preview!=NONE:
		var tint:Color=[INK,Color("ff973e"),Color("7fe2ff"),GOLD,Color("ae90ff"),Color("ff715b"),GOLD,Color("65f8f8")][fire_tool]
		if fire_tool>=sim.powers.VOID and fire_tool!=sim.powers.ECLIPSE:
			var center:=_cell_point(preview)
			var radii:=[sim.powers.RADIUS[fire_tool]]
			if fire_tool==sim.powers.TSAR: radii.append(sim.map.craters.RADIUS)
			for i in radii.size():
				var ring:=PackedVector2Array()
				for k in 81:
					var offset:=Vector2.from_angle(TAU*k/80.)*float(radii[i])
					var edge:=preview+Vector2i(offset.round())
					var h:=sim.map.height(edge.x,edge.y) if sim.nav.area.has_point(edge) else center.y
					ring.append(camera.unproject_position(Vector3(center.x+offset.x,h+.1,center.z+offset.y)))
				draw_polyline(ring,INK,3.)
				draw_polyline(ring,tint if i==0 else GOLD,1.6,true)
		var aim:=camera.unproject_position(_cell_point(preview)) if fire_tool>=sim.powers.VOID else get_local_mouse_position()
		draw_arc(aim,8.,0.,TAU,24,INK,4.)
		draw_arc(aim,8.,0.,TAU,24,tint,2.)
	if planting and preview!=NONE:
		var p:=camera.unproject_position(_cell_point(preview))
		var shade:=LEAF if eco.suitable(preview) else Color("ff805f")
		draw_arc(p,10.,0.,TAU,16,INK,4.)
		draw_arc(p,10.,0.,TAU,16,shade,2.)
	tags.draw(self)
	strategy_panel.war_paths(self)
	strategy_panel.overlay(self)
	if strategy_panel.choosing: return
	if strategy_panel.tab!="":
		strategy_panel.draw(self)
		return
	if realms_open: realm_panel.draw(self)
	elif port_open: harbor.draw(self)
	elif routes_open: route_panel.draw(self)
	elif opened: _draw_summary()
	elif camp_open:
		_draw_group()

	var active:=selected!=null or stone!=NONE or followed>=0 or hut_id>=0 or field_id>=0
	if active: _draw_selection()
	var info:=message if timeout>0. else ("Elige tierra libre   ·   Esc para cancelar" if planting else "")
	if fire_tool and timeout<=0.:
		if fire_tool>=sim.powers.VOID:
			info="%s · radio de %d casillas   ·   Esc"%[sim.powers.TITLES[fire_tool],sim.powers.RADIUS[fire_tool]]
			if fire_tool==sim.powers.TSAR: info="Zar · onda %d · cráter %d casillas   ·   Esc"%[sim.powers.RADIUS[fire_tool],sim.map.craters.RADIUS]
			if fire_tool==sim.powers.ECLIPSE: info="Eclipse mundial · desaparece el 50 % de los habitantes   ·   Esc"
		else: info=["","Incendiar · elige el punto de inicio","Apagar · radio de 5 casillas","Rayo · elige el punto de impacto"][fire_tool]+"   ·   Esc"
	if routes_open and timeout<=0.: return
	if town and not routes_open and info.is_empty() and town.tick-sim.routes.news_at<50 and not sim.routes.notices.is_empty() and sim.routes.total()>0:
		info=sim.routes.notices[-1]
	if camp_open and trades_open and info.is_empty() and town.tick-town.trades.last_tick<26:
		info=town.trades.last_event
	if camp_open and info.is_empty() and town.tick-town.event_tick<22: info=town.last_event
	if not info.is_empty():
		var width:=font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		var p:=Vector2(roundf((size.x-width)*.5),size.y-(110 if active else 24))
		notice=Rect2(p-Vector2(10,16),Vector2(width+20,23))
		draw_rect(notice,BASE)
		_text(p,info,GOLD)
