extends RefCounted

# Schema 1. Only values cross the save boundary. The positions of entries in
# each fixed row are part of the format. Never persist Object IDs or Resources.
const WorldCamera=preload("res://render/world_camera.gd")
const Sim=preload("res://simulation/walkers.gd")
const Basin=preload("res://world/basin.gd")
const Eco=preload("res://simulation/ecosystem.gd")
const Town=preload("res://simulation/settlement.gd")
const Trails=preload("res://world/trails.gd")
const GENERATOR:=Basin.VERSION
const PLANT:=[&"cell",&"point",&"kind",&"art",&"full_height",&"tint",&"age",&"maturity",&"lifespan",&"fruit",&"produced",&"reserved",&"next_fruit",&"next_seed",&"stage",&"alive"]
const ANIMAL:=[&"cell",&"path",&"waypoint",&"travel",&"appetite",&"energy",&"action",&"until",&"hunger_rate",&"pace",&"target_expires"]
const PERSON:=[&"id",&"first_name",&"age",&"cell",&"current",&"previous",&"direction",&"path",&"waypoint",&"travel",&"pace",&"appetite",&"thirst",&"energy",&"rate",&"task",&"remaining",&"objective",&"reserved",&"hut",&"cargo",&"load_count",&"meals",&"drinks",&"rests",&"trips",&"work",&"sheltered"]
const TRAINING:=[&"skill",&"trade",&"teacher",&"peer",&"lessons",&"next_lesson",&"received",&"bequest"]
const TRADE_LEDGER:=[&"crafter",&"lessons",&"successions",&"inherited_tools",&"inherited_homes",&"returned",&"last_event",&"last_tick"]
const MEMBER:=[&"alive",&"female",&"generation",&"born",&"lifespan",&"partner",&"mother",&"father",&"children",&"home",&"due",&"ready_at",&"style",&"died"]
const FAMILY:=[&"clock",&"births",&"deaths",&"arrivals",&"unions",&"next_event",&"recent"]
const AGRICULTURE:=[&"seeds",&"grain",&"held_grain",&"grain_meals",&"harvested",&"sown",&"watered",&"stock",&"withdrawn",&"granary",&"depot",&"lodge",&"revision"]
const SURVEY:=[&"project",&"cursor",&"best",&"score",&"radius",&"retry",&"reviewed"]
const CROP:=[&"origin",&"gate",&"base",&"crop",&"fertility",&"moisture",&"stage",&"elapsed",&"duration",&"output",&"worker",&"harvests"]
const HUT:=[&"origin",&"door",&"base",&"delivered",&"used",&"stage",&"labor",&"builder",&"finished_at",&"deliveries"]
const SETTLEMENT:=[&"tick",&"pantry",&"held_meals",&"meals",&"delivered_food",&"claims",&"steps",&"last_event",&"event_tick",&"cancellations",&"completed"]
const SITE:=[&"plots",&"water",&"store",&"starts"]
const ECOSYSTEM:=[&"stages",&"food",&"available_wood",&"available_stone",&"wood",&"picked",&"stone",&"seeds",&"eaten",&"foraged",&"logged",&"quarried",&"born",&"deaths",&"produced",&"lost",&"cut",&"planted",&"stones"]
const NAV:=[&"occupied",&"regions",&"sizes",&"unused",&"clearings",&"obstacles",&"routes",&"failures"]
const SIMULATION:=[&"tick",&"phase",&"cursor",&"positions",&"previous",&"headings",&"speeds",&"replans",&"rests"]
const CAMPAIGN:=[&"autonomy",&"truce",&"defenders",&"battle_at",&"wars",&"conquests",&"revolts",&"last_result"]
const REGION:=[&"links",&"roads",&"uses",&"party",&"mode",&"leg",&"origin",&"dest",&"started",&"next_decision",&"next_move",&"next_found",&"give",&"take",&"swaps",&"migrants",&"settlers",&"exchanged",&"notices",&"news_at"]
const CHARTER:=[&"source",&"cursor",&"shortlist",&"scores",&"water",&"attempt"]
const LOCAL_STATE:=[&"tick",&"pantry",&"held_meals",&"meals",&"delivered_food",&"last_event",&"event_tick",&"cancellations",&"completed"]
const LOCAL:=[&"founded",&"immigrants",&"emigrants",&"arrivals_due",&"imports",&"specialty"]
const RESIDENCE:=[&"village",&"moved_at"]
const VIEW:=[&"yaw",&"zoom",&"target_zoom",&"focus",&"camp_view",&"follow",&"hour",&"cycling",&"paused",&"accumulator",&"visual_time",&"help",&"stats"]
const UI:=[&"speed",&"opened",&"camp_open",&"hut_id",&"stone",&"planting"]

static func _row(obj:Object,fields:Array) -> Array:
	var result:=[]
	for key in fields:
		var v=obj.get(key)
		if v is Dictionary or v is Array: v=v.duplicate(true)
		# Packed arrays also alias live data, including the position and occupancy buffers.
		elif typeof(v)>=TYPE_PACKED_BYTE_ARRAY: v=v.duplicate()
		result.append(v)
	return result

static func _assign(obj:Object,fields:Array,row:Array) -> bool:
	if row.size()<fields.size(): return false
	for i in fields.size():
		var old=obj.get(fields[i])
		if typeof(old)!=typeof(row[i]): return false
		if old is Array or old is Dictionary: old.assign(row[i])
		else: obj.set(fields[i],row[i])
	return true

# Allocate an ID per plant, not per cell. A just-felled plant and a new seed
# can share a cell while a claim still points to the old plant.
static func _id(t:Eco.Plant,ids:Dictionary,plants:Array) -> int:
	if not t: return -1
	if not ids.has(t):
		ids[t]=plants.size()
		plants.append(t.record())
	return ids[t]

# These high-volume rows follow PERSON, MEMBER, TRAINING and Army.RECORD.
# Direct typed reads avoid tens of thousands of reflective lookups per save.
static func _person(p:Town.Person) -> Array:
	return [p.id,p.first_name,p.age,p.cell,p.current,p.previous,p.direction,p.path.duplicate(),
		p.waypoint,p.travel,p.pace,p.appetite,p.thirst,p.energy,p.rate,p.task,p.remaining,p.objective,
		p.reserved,p.hut,p.cargo,p.load_count,p.meals,p.drinks,p.rests,p.trips,p.work,p.sheltered]

static func _member(p:Town.Person) -> Array:
	return [p.alive,p.female,p.generation,p.born,p.lifespan,p.partner,p.mother,p.father,
		p.children.duplicate(),p.home,p.due,p.ready_at,p.style,p.died]

static func _training(p:Town.Person) -> Array:
	return [p.skill.duplicate(),p.trade,p.teacher,p.peer,p.lessons,p.next_lesson,p.received,p.bequest]

static func _service_row(s:Town.Army.Service) -> Array:
	return [s.unit,s.army,s.rank,s.xp,s.morale,s.health,s.condition,s.post,s.rounds,s.alert,s.until,
		s.refuge,s.tool,s.target,s.strike,s.style,s.reaction,s.hit,s.position,s.previous,s.face,s.joined,s.sector]

static func _capture_town(s:Town,people:Array,main:bool) -> Dictionary:
	var huts:=[]
	for h in s.huts:
		var row:=_row(h,HUT)
		if h.shared_beds: row.append(h.shared_beds)
		huts.append(row)
	var village={"town":_row(s,SETTLEMENT if main else LOCAL_STATE),"site":_row(s.site,SITE),"people":people,"huts":huts,"rng":s.rng.state}
	if s.eco.map.version>1:
		var records:=[]
		if main:
			for p in s.people:
				var entry:=_member(p)
				if p.birthday>=0: entry.append(p.birthday)
				records.append(entry)
		village.family={"version":1,"members":records,"history":_row(s.family,FAMILY),"rng":s.family.rng.state,"extra_seed":s.extra_seed}
		if not s.family.widows.is_empty(): village.family.widows=s.family.widows.duplicate()
		var training:=[]
		if main:
			for p in s.people: training.append(_training(p))
		var owners:=PackedInt32Array()
		for h in s.huts: owners.append(h.owner)
		village.trades={"version":1,"training":training,"owners":owners,
			"ledger":_row(s.trades,TRADE_LEDGER),"tools":s.trades.tools.duplicate()}
		var crops:=[]
		var jobs:=[]
		var types:=[]
		for f in s.fields: crops.append(_row(f,CROP))
		if main:
			for p in s.people: jobs.append([p.plot,p.source])
		for h in s.huts: types.append(h.kind)
		village.farming={"version":1,"ledger":_row(s,AGRICULTURE),"survey":_row(s.plan,SURVEY),
			"fields":crops,"workers":jobs,"buildings":types}
	return village

# Keep identity and iteration order identical to a synchronous capture, even
# when a tree dies and its cell is reused while the checkpoint is in flight.
class ForestCapture:
	var eco:Eco
	var groups:Array=[]
	var group:=0
	var index:=0
	var refs:=[]
	var ids:={}
	var rows:=[]
	var buckets:=[]
	var order:=PackedInt32Array()

	func start(source:Eco,plants:Array,schedule:Array):
		assert(not source.freezing)
		eco=source
		rows=plants
		buckets=schedule
		groups.append(eco.trees.values())
		for bucket in eco.schedule: groups.append(bucket.duplicate())
		eco.freezing=true

	func link(row:Array,t:Eco.Plant):
		if t: refs.append([row,row.size(),t])
		row.append(-1)

	func identify(t:Eco.Plant) -> int:
		if not ids.has(t):
			ids[t]=rows.size()
			rows.append(eco.frozen[t] if eco.frozen.has(t) else t.record())
		return ids[t]

	func step(deadline:int) -> bool:
		while group<groups.size():
			var trees:Array=groups[group]
			while index<trees.size():
				var id:=identify(trees[index])
				if group>0: order.append(id)
				index+=1
				if index%64==0 and Time.get_ticks_usec()>=deadline: return false
			if group>0:
				buckets.append(order)
				order=PackedInt32Array()
			index=0
			group+=1
		for ref in refs: ref[0][ref[1]]=identify(ref[2])
		eco.freezing=false
		eco.frozen.clear()
		return true

static func capture(sim:Sim,batch:ForestCapture=null) -> Dictionary:
	var e:=sim.eco
	var plants:=[]
	var ids:={}
	var buckets:=[]
	var animals:=[]
	if batch:
		batch.start(e,plants,buckets)
	else:
		for t:Eco.Plant in e.trees.values(): _id(t,ids,plants)
		for bucket in e.schedule:
			var order:=PackedInt32Array()
			for t:Eco.Plant in bucket: order.append(_id(t,ids,plants))
			buckets.append(order)
	for a in sim.animals:
		var animal:=[a.cell,a.path.duplicate(),a.waypoint,a.travel,a.appetite,a.energy,a.action,a.until,a.hunger_rate,a.pace,a.target_expires]
		for t:Eco.Plant in [a.target,a.avoid]:
			if batch: batch.link(animal,t)
			else: animal.append(_id(t,ids,plants))
		animals.append(animal)
	var village:={}
	if sim.town:
		var s:=sim.town
		var people:=[]
		for p in s.people:
			var row:=_person(p)
			if batch: batch.link(row,p.plant)
			else: row.append(_id(p.plant,ids,plants))
			people.append(row)
		village=_capture_town(s,people,true)
	var data:={"generator":sim.map.version,"seed":sim.map.world_seed,"model":_row(sim,SIMULATION),
		"eco":_row(e,ECOSYSTEM),"nav":_row(sim.nav,NAV),"plants":plants,"buckets":buckets,
		"animals":animals,"village":village,"fauna_rng":sim.rng.state,"forest_rng":e.rng.state}
	if sim.map.version>1:
		if sim.town and not sim.town.people.is_empty():
			var r:=sim.routes
			var area:={"version":1,"state":_row(r,REGION),"charter":_row(r.charter,CHARTER),"villages":[],"local":[],"residents":[]}
			if not r.detours.is_empty(): area.detours=r.detours.duplicate()
			if r.scouting: area.scout=r.surveyed
			for t in r.towns:
				var local:=_row(t,LOCAL)
				if t.pioneer: local.append(true)
				area.local.append(local)
				if t!=sim.town: area.villages.append(_capture_town(t,[],false))
			for p in sim.town.people: area.residents.append([p.village,p.moved_at])
			area.realms=r.realms.capture()
			area.heraldry=r.heraldry.capture(r)
			area.campaign={"version":1,"state":_row(r.campaign,CAMPAIGN)}
			area.technology={"version":1,"villages":[]}
			for t in r.towns: area.technology.villages.append(_row(t.tech,t.tech.FIELDS))
			area.culture={"version":1,"villages":[]}
			for t in r.towns:
				area.culture.villages.append([_row(t.culture,t.culture.FIELDS),_row(t.crossing,t.crossing.FIELDS)])
			if r.towns.any(func(v): return v.crossing.seaway!=null):
				area.seaways=[]
				for t in r.towns: area.seaways.append(t.crossing.capture_seaway())
			for t in r.towns:
				if t.crossing.gaps.is_empty(): continue
				if not area.has("deck_gaps"): area.deck_gaps={}
				area.deck_gaps[t.number]=t.crossing.gaps.duplicate()
			area.river={"version":1,"ports":[],"fishery":_row(r.fishery,r.fishery.FIELDS)}
			for t in r.towns: area.river.ports.append(_row(t.port,t.port.FIELDS))
			area.districts={"version":1,"villages":[]}
			for t in r.towns: area.districts.villages.append([_row(t.wards,t.wards.FIELDS),_row(t.tech,t.tech.EXTRA)])
			area.milling={"version":1,"villages":[]}
			for t in r.towns: area.milling.villages.append([_row(t.mill,t.mill.FIELDS),_row(t.mill.survey,SURVEY)])
			for t in r.towns:
				if t.works.started():
					area.walls={"version":1,"villages":[]}
					for local in r.towns: area.walls.villages.append(_row(local.works,local.works.FIELDS))
					break
			if r.strategy.serial>0: area.strategy=r.strategy.capture(r)
			elif r.towns.any(func(t): return not t.damage.sites.is_empty() or t.damage.repaired>0 or t.damage.spent!=Vector2i.ZERO):
				# Fire can damage homes before the first war or during a legacy campaign.
				area.incidents=[]
				for t in r.towns: area.incidents.append([t.damage.sites.duplicate(true),t.damage.spent,t.damage.repaired])
			# Founding a village while paused can start a border conflict
			# before the first regional tick activates the military ledger.
			if r.campaign.active or r.strategy.serial>0:
				area.army={"version":1,"people":[],"towns":[],"shots":r.campaign.shots.duplicate(true)}
				for p in sim.town.people: area.army.people.append(_service_row(p.service))
				area.army.captains=PackedInt32Array()
				for t in r.towns:
					area.army.towns.append(_row(t.guard,Town.Army.LEDGER))
					area.army.captains.append(t.guard.captain)
			if not r.strategy.pending_annexations.is_empty(): area.blockades=r.strategy.pending_annexations.duplicate()
			if r.territory.active or not r.territory.sources.is_empty(): area.territory=r.territory.capture(r)
			data.region=area
		data.settings=sim.map.settings.duplicate()
		var wildlife:=[]
		for a in sim.animals: wildlife.append([a.kind,a.home,a.prey,a.danger])
		data.wildlife=wildlife
		if sim.weather.until or sim.weather.mode!=sim.weather.AUTO: data.weather=sim.weather.capture()
		if not sim.eco.ash.is_empty() or not sim.powers.events.is_empty():
			data.powers={"ash":sim.eco.ash.duplicate(),"events":sim.powers.events.duplicate(true)}
		if sim.map.edits.ocean or not sim.map.edits.cells.is_empty():
			data.terraform=sim.map.edits.capture(sim.map)
		var cuts=sim.map.craters
		if not cuts.centers.is_empty():
			data.craters={"centers":cuts.centers.duplicate(),"clock":cuts.clock}
		if sim.wild.risk.active() or sim.wild.burned or sim.wild.attacks or sim.wild.hunted or sim.wild.extinguished or not sim.wild.fires.is_empty() or not sim.wild.wet.is_empty() or sim.routes.towns.any(func(v): return not v.buckets.is_empty()):
			data.wilderness=sim.wild.capture(sim)
		data.kills=sim.kills
		data.arrivals=sim.arrivals
	else:
		var kinds:=PackedByteArray()
		var custom:=false
		for i in sim.animals.size():
			kinds.append(sim.animals[i].kind)
			if sim.animals[i].kind!=i%2: custom=true
		if custom: data.classic_kinds=kinds
	return data

static func capture_view(game:Node) -> Dictionary:
	var tree:Eco.Plant=game.guide.selected
	var result:={"camera":_row(game,VIEW),"ui":_row(game.guide,UI),"cover":game.forest.hidden,
		"wheel":game.zoom_cursor if game.zoom_point else null,
		"selection":tree.cell if tree and tree.alive else null,"field":game.guide.field_id,
		"settlement":game.guide.town.number if game.guide.town else 0,"routes":game.guide.routes_open,
		"port":game.guide.port_open,"tracking":game.guide.port_open and game.guide.harbor.tracking,
		"land":game.guide.show_land,"lines":game.guide.show_boundaries,"names":game.guide.show_names,
		"parcel":game.guide.realm_panel.parcel if game.guide.realm_panel.territorial else null,
		"forts":game.guide.realms_open and game.guide.realm_panel.forts,
		"gate":game.guide.realm_panel.gate_index if game.guide.realm_panel.forts else -1,
		"road":game.guide.realm_panel.road_index if game.guide.realm_panel.forts else -1,
		"workshop":game.guide.realm_panel.workshop_index if game.guide.realm_panel.milling else -1,
		"milling":game.guide.realms_open and game.guide.realm_panel.milling,
		"districts":game.guide.realms_open and game.guide.realm_panel.districts,
		"well_index":game.guide.realm_panel.well_index if game.guide.realm_panel.districts else -1,
		"tower_index":game.guide.realm_panel.tower_index if game.guide.realm_panel.districts else -1,
		"culture":game.guide.realms_open and game.guide.realm_panel.culture,
		"technology":game.guide.realms_open and game.guide.realm_panel.technology,
		"roster":game.guide.realms_open and game.guide.realm_panel.military and game.guide.realm_panel.roster,
		"squad":game.guide.realm_panel.squad,
		"military":game.guide.realms_open and game.guide.realm_panel.military,"realms":game.guide.realms_open,"chronicle":game.guide.realm_panel.offset if game.guide.realms_open else 0,
		"families":game.guide.family_open,"trades":game.guide.trades_open,"page":game.guide.page}
	var panel=game.guide.strategy_panel
	if panel.tab!="" or true in panel.layers.values():
		result.strategy_ui=[panel.tab,panel.cursor,panel.page,panel.history,panel.layers.duplicate()]
		if panel.selected>=0: result.diplomatic_selection=panel.selected
	if game.pending_time>0.: result.pending_time=game.pending_time
	if game.navigation.margin: result.camera_margin=WorldCamera.MARGINS[game.navigation.margin]
	if game.framing_world: result.overview=true
	if game.guide.realm_panel.population and game.guide.realm_panel.territorial: result.census=true
	return result

static func apply_view(game:Node,data:Dictionary):
	_assign(game,VIEW,data.camera)
	game.pending_time=data.get("pending_time",0.)
	game.zoom_point=data.get("wheel")!=null
	game.navigation.margin=WorldCamera.MARGINS.find(data.get("camera_margin",WorldCamera.MARGINS[0]))
	game.framing_world=data.get("overview",false)
	if game.zoom_point:
		game.zoom_cursor=data.wheel
		game._prepare_camera()
		game.navigation.anchor(game.focus,game.zoom_cursor,game.zoom)
	if game.sim.town: game.guide.select_town(data.get("settlement",0))
	_assign(game.guide,UI,data.ui)
	game.guide.routes_open=data.get("routes",false)
	game.guide.port_open=data.get("port",false)
	game.guide.harbor.tracking=data.get("tracking",false)
	game.guide.realms_open=data.get("realms",false)
	game.guide.show_land=data.get("land",false)
	game.guide.show_boundaries=data.get("lines",false)
	game.guide.show_names=data.get("names",true)
	if data.has("strategy_ui"):
		var policy:Array=data.strategy_ui
		var panel=game.guide.strategy_panel
		panel.tab=policy[0]
		panel.cursor=policy[1]
		panel.page=policy[2]
		panel.history=policy[3]
		panel.layers.merge(policy[4],true)
		panel.selected=data.get("diplomatic_selection",-1)
	game.guide.realm_panel.territorial=data.get("parcel")!=null
	game.guide.realm_panel.population=data.get("census",false)
	if game.guide.realm_panel.territorial: game.guide.realm_panel.parcel=data.parcel
	game.guide.realm_panel.forts=data.get("forts",false)
	game.guide.realm_panel.gate_index=data.get("gate",-1)
	game.guide.realm_panel.road_index=data.get("road",-1)
	game.guide.realm_panel.workshop_index=data.get("workshop",-1)
	game.guide.realm_panel.milling=data.get("milling",false)
	game.guide.realm_panel.districts=data.get("districts",false)
	game.guide.realm_panel.well_index=data.get("well_index",-1)
	game.guide.realm_panel.tower_index=data.get("tower_index",-1)
	game.guide.realm_panel.culture=data.get("culture",false)
	game.guide.realm_panel.technology=data.get("technology",false)
	game.guide.realm_panel.roster=data.get("roster",false)
	game.guide.realm_panel.squad=data.get("squad",0)
	game.guide.realm_panel.military=data.get("military",false)
	game.guide.realm_panel.offset=data.get("chronicle",0)
	game.guide.field_id=data.get("field",-1)
	game.guide.family_open=data.get("families",false)
	game.guide.trades_open=data.get("trades",false)
	game.guide.page=data.get("page",0)
	if data.selection!=null: game.guide.selected=game.sim.eco.trees.get(data.selection)
	if game.forest.hidden!=data.cover: game.forest.toggle_cover()

static func valid_view(data:Dictionary,sim:Sim) -> bool:
	if not data.has_all(["camera","ui","cover","selection"]): return false
	var margin=data.get("camera_margin",WorldCamera.MARGINS[0])
	if not margin is int or margin not in WorldCamera.MARGINS or not data.get("overview",false) is bool: return false
	var pending=data.get("pending_time",0.)
	if not pending is float or not is_finite(pending) or pending<0. or pending>.20: return false
	var c=data.camera
	var g=data.ui
	if not c is Array or c.size()!=VIEW.size() or not g is Array or g.size()!=UI.size(): return false
	if not data.cover is bool: return false
	if data.get("wheel")!=null and (not data.wheel is Vector2 or not data.wheel.is_finite()): return false
	if data.selection!=null and (not data.selection is Vector2i or not sim.eco.trees.has(data.selection)): return false
	for i in [0,1,2,6,9,10]:
		if not c[i] is float or not is_finite(c[i]): return false
	for i in [4,7,8,11,12]:
		if not c[i] is bool: return false
	for i in [1,2,5]:
		if not g[i] is bool: return false
	var people:=sim.town.people.size() if sim.town else 0
	var id=data.get("settlement",0)
	if not id is int or id<0 or id>=maxi(1,sim.routes.towns.size()): return false
	if not data.get("routes",false) is bool: return false
	if data.get("routes",false) and (sim.map.version==1 or not g[2] or g[1] or c[5]!=-1): return false
	if not data.get("realms",false) is bool or (data.get("realms",false) and not data.get("routes",false)): return false
	if not data.get("roster",false) is bool or (data.get("roster",false) and not data.get("military",false)): return false
	if not data.get("squad",0) is int or data.get("squad",0)<0: return false
	if not data.get("military",false) is bool or (data.get("military",false) and not data.get("realms",false)): return false
	if not data.get("technology",false) is bool: return false
	if data.get("technology",false) and (not data.get("realms",false) or data.get("military",false)): return false
	if not data.get("port",false) is bool or not data.get("tracking",false) is bool: return false
	if data.get("port",false) and (not data.get("routes",false) or data.get("realms",false)): return false
	if data.get("tracking",false) and (not data.get("port",false) or sim.routes.towns[id].port.built==0): return false
	if not data.get("milling",false) is bool or (data.get("milling",false) and not data.get("districts",false)): return false
	if not data.get("districts",false) is bool: return false
	if data.has("strategy_ui"):
		var policy=data.strategy_ui
		if not data.get("diplomatic_selection",-1) is int or data.get("diplomatic_selection",-1)< -1 or data.get("diplomatic_selection",-1)>=sim.routes.realms.seats.size(): return false
		if not policy is Array or policy.size()!=5 or policy[0] not in ["","wars","relations","journal","debug"]: return false
		if not policy[1] is int or not policy[2] is int or not policy[3] is bool or not policy[4] is Dictionary: return false
		for layer in policy[4]:
			if layer not in ["allies","enemies","disputed","columns","wars_map"] or not policy[4][layer] is bool: return false
	for flag in ["land","lines","names"]:
		if not data.get(flag,false) is bool: return false
	if not data.get("census",false) is bool or (data.get("census",false) and data.get("parcel")==null): return false
	if data.get("parcel")!=null:
		if not data.parcel is Vector2i or not sim.nav.area.has_point(data.parcel): return false
		if id>=sim.routes.realms.seats.size() or not data.get("realms",false): return false
		for panel in ["military","technology","districts","culture","port"]:
			if data.get(panel,false): return false
	if not data.get("forts",false) is bool: return false
	if data.get("forts",false):
		if not data.get("districts",false) or data.get("milling",false) or sim.routes.towns.is_empty(): return false
		var gate=data.get("gate",-1)
		var road=data.get("road",-1)
		if not gate is int or gate< -1 or gate>=sim.routes.towns[id].works.gates.size(): return false
		if not road is int or road< -1 or road>=sim.routes.links.size(): return false
		if road>=0 and id not in [sim.routes.links[road].x,sim.routes.links[road].y]: return false
	if data.get("districts",false):
		if not data.get("realms",false) or data.get("military",false) or data.get("technology",false) or data.get("culture",false) or sim.routes.towns.is_empty(): return false
		if data.get("milling",false):
			var index=data.get("workshop",-1)
			if not index is int or index< -1 or index>=sim.routes.towns[id].mill.sites.size(): return false
		var wards=sim.routes.towns[id].wards
		for key in ["well_index","tower_index"]:
			var idx=data.get(key,-1)
			var count:int=wards.wells.size() if key=="well_index" else wards.towers.size()
			if not idx is int or idx< -1 or idx>=count: return false
	if not data.get("culture",false) is bool: return false
	if data.get("culture",false) and (not data.get("realms",false) or data.get("military",false) or data.get("technology",false)): return false
	var offset=data.get("chronicle",0)
	if not offset is int or offset<0 or offset>maxi(0,sim.routes.realms.history.size()-1): return false
	var huts:=sim.routes.towns[id].huts.size() if sim.town else 0
	var fields:=sim.routes.towns[id].fields.size() if sim.town else 0
	var plot=data.get("field",-1)
	if not plot is int or plot< -1 or plot>=fields: return false
	if not c[3] is Vector3 or not c[3].is_finite() or not c[5] is int: return false
	if c[5]<-1 or c[5]>=sim.animals.size()+people: return false
	if not g[0] is int or g[0] not in [1,2,3,4,5] or not g[3] is int or g[3]<-1 or g[3]>=huts: return false
	if g[2] and people==0: return false
	if c[5]>=sim.animals.size() and not sim.town.people[c[5]-sim.animals.size()].alive: return false
	if not data.get("families",false) is bool or not data.get("page",0) is int: return false
	if data.get("page",0)<0 or data.get("page",0)>people/6: return false
	if not data.get("trades",false) is bool: return false
	if data.get("trades",false) and data.get("families",false): return false
	if (data.get("families",false) or data.get("trades",false)) and (people==0 or sim.map.version==1): return false
	if not g[4] is Vector2i or c[1]<=0. or c[2]<=0. or c[9]<0. or c[9]>=Sim.SLICE: return false
	return true

static func _valid_id(value,plants:Array) -> bool:
	return value is int and value>=-1 and value<plants.size()

static func _moving_ok(a,area:Rect2i) -> bool:
	if not area.has_point(a.cell) or a.travel<0. or a.travel>=1.: return false
	if a.waypoint<1 or a.waypoint>maxi(1,a.path.size()): return false
	if a.travel>0. and a.waypoint>=a.path.size(): return false
	for pos in a.path:
		if not area.has_point(Vector2i(pos)): return false
	return true

static func restore(data:Dictionary,terrain:Basin=null) -> Sim:
	if not data.has_all(["generator","seed","model","eco","nav","plants","buckets","animals","village","fauna_rng","forest_rng"]): return null
	if data.generator not in [1,GENERATOR] or not data.seed is int or not data.village is Dictionary: return null
	if not data.fauna_rng is int or not data.forest_rng is int: return null
	if not data.model is Array or not data.eco is Array or not data.nav is Array: return null
	if not data.animals is Array or not data.plants is Array or not data.buckets is Array: return null
	var count:int=data.animals.size()
	var edited:=data.has("terraform")
	if edited and (data.generator<2 or not data.terraform is Dictionary or not data.terraform.get("ocean") is bool): return null
	var ocean:bool=edited and data.terraform.ocean
	if (count<2 and not ocean) or data.buckets.size()!=10: return null
	# Build a separate candidate. The current game is untouched until validation passes.
	var settings:Dictionary={}
	if data.generator>1:
		if not data.has("settings") or not data.settings is Dictionary: return null
		settings=data.settings
		if settings!=Basin.Options.normalize(settings): return null
	# Never share a modified basin with another save, even on the same seed.
	if not terrain or edited or terrain.edits.ocean or not terrain.edits.cells.is_empty() or data.has("craters") or not terrain.craters.centers.is_empty() or terrain.version!=data.generator or terrain.world_seed!=data.seed or terrain.settings!=settings:
		terrain=Basin.new(data.seed,settings,data.generator)
	if ocean: terrain.make_ocean()
	# A player-founded first town has no preset settlers, lots or seed bags.
	# Reuse the pioneer flag already stored for subsequent villages.
	var region=data.get("region",{})
	var locals=region.get("local",[]) if region is Dictionary else []
	var manual:bool=locals is Array and not locals.is_empty() and locals[0] is Array and locals[0].size()>LOCAL.size()
	if manual and (data.village.is_empty() or data.generator<2 or not data.village.has("family")): return null
	if ocean and not manual and not data.village.is_empty(): return null
	var sim:=Sim.new(terrain,count,not manual and not data.village.is_empty())
	if ocean:
		for i in count: sim.animals.append(Sim.Animal.new())
	if manual:
		sim.town=Town.new(sim.eco,Town.Site.new(sim.eco,true))
		sim.routes.register(sim.town)
	var e:=sim.eco
	var n:=sim.nav
	var old_blocks:=n.obstacles.duplicate()
	if not _assign(sim,SIMULATION,data.model) or not _assign(e,ECOSYSTEM,data.eco) or not _assign(n,NAV,data.nav): return null
	if sim.phase<0 or sim.phase>=Sim.GROUPS or sim.cursor.size()!=Sim.GROUPS or e.stages.size()!=4: return null
	if n.occupied.size()!=n.area.get_area() or n.regions.size()!=n.occupied.size(): return null
	n.invalidate_routes() # Obstacles were restored in bulk, bypassing block().
	if sim.positions.size()!=count or sim.previous.size()!=count or sim.headings.size()!=count or sim.speeds.size()!=count: return null
	for c in n.obstacles:
		if not n.area.has_point(c): return null
		if not old_blocks.has(c): _solid(n,c,true)
	for c in old_blocks:
		if not n.obstacles.has(c): _solid(n,c,n.costs[n.index(c)]<=0.)
	e.trees.clear()
	e.tiles.clear()
	e.changes.clear()
	var plants:Array[Eco.Plant]=[]
	for record in data.plants:
		var t:=Eco.Plant.new()
		if not record is Array or record.size()!=PLANT.size() or not _assign(t,PLANT,record): return null
		if not n.area.has_point(t.cell) or t.art<0 or t.art>=14 or t.kind!=t.art/2 or t.stage<0 or t.stage>3 or t.maturity<1: return null
		plants.append(t)
		if not t.alive: continue
		if e.trees.has(t.cell) or not n.obstacles.has(t.cell): return null
		e.trees[t.cell]=t
		e.changes[t.cell]=true
		var tile:=e.tile(t.cell)
		if not e.tiles.has(tile): e.tiles[tile]=[]
		e.tiles[tile].append(t)
	var scheduled:={}
	for i in 10:
		if not data.buckets[i] is PackedInt32Array: return null
		var bucket:=e.schedule[i]
		bucket.clear()
		for id in data.buckets[i]:
			if not _valid_id(id,plants) or id<0 or scheduled.has(id): return null
			scheduled[id]=true
			bucket.append(plants[id])
	for i in plants.size():
		if plants[i].alive and not scheduled.has(i): return null
	for i in count:
		var a:=sim.animals[i]
		if not data.animals[i] is Array: return null
		var row:Array=data.animals[i]
		if row.size()!=ANIMAL.size()+2 or not _assign(a,ANIMAL,row) or not _moving_ok(a,n.area): return null
		if not _valid_id(row[-2],plants) or not _valid_id(row[-1],plants) or a.action<0 or a.action>=Sim.ACTIONS.size(): return null
		a.target=plants[row[-2]] if row[-2]>=0 else null
		a.avoid=plants[row[-1]] if row[-1]>=0 else null
	if data.generator>1:
		if not data.has_all(["wildlife","kills","arrivals"]) or not data.wildlife is Array or data.wildlife.size()!=count: return null
		var absent:=0
		for i in count:
			var a:=sim.animals[i]
			var record=data.wildlife[i]
			if not record is Array or record.size()!=4 or not _assign(a,[&"kind",&"home",&"prey",&"danger"],record): return null
			if a.kind<0 or a.kind>=Sim.SPECIES.size() or not n.area.has_point(a.home): return null
			if a.prey< -1 or a.danger< -1 or a.prey>=count or a.danger>=count or (a.action==Sim.HUNT and a.prey<0): return null
			if a.action==Sim.ABSENT: absent+=1
		if not data.kills is int or not data.arrivals is int or data.kills-data.arrivals!=absent: return null
		sim.kills=data.kills
		sim.arrivals=data.arrivals
	elif data.has("classic_kinds"):
		if not data.classic_kinds is PackedByteArray or data.classic_kinds.size()!=count: return null
		for i in count:
			if data.classic_kinds[i]>=Sim.SPECIES.size(): return null
			sim.animals[i].kind=data.classic_kinds[i]
	if data.has("region") and (not sim.town or sim.map.version==1 or not data.region is Dictionary): return null
	if edited:
		# A harbour or an entire town can now sit on land which did not
		# exist in the seed. Validate it against the final shorelines.
		if data.has("craters") and not sim.map.craters.restore(sim,data.craters): return null
		if not sim.map.edits.restore(sim,data.terraform): return null
	if sim.town and not _restore_towns(sim,data.village,plants,data.get("region",{})): return null
	if sim.map.version>1 and sim.town:
		var net:=sim.routes
		net.territory=Sim.Routes.Territory.new()
		if data.get("region",{}).has("territory"):
			if not net.territory.restore(net,data.region.territory): return null
		else: net.territory.start(net)
		if not net.strategy.restore_districts(net): return null
		if not net.heraldry.restore(net,data.get("region",{}).get("heraldry")): return null
		# Building surveys run before the first regional tick.
		net.protect_roads()
	if data.has("weather") and (sim.map.version<2 or not sim.weather.restore(sim,data.weather)): return null
	if data.has("powers") and not sim.powers.restore(sim,data.powers): return null
	if data.has("wilderness"):
		if sim.map.version<2 or not sim.wild.restore(sim,data.wilderness): return null
	elif sim.town and not sim.wild.Brigade.restore(sim,{}): return null
	# Restore former roads, plots and bridge anchors against the original
	# map before applying the new shorelines and underwater path exclusions.
	if not edited and data.has("craters") and (sim.map.version<2 or not sim.map.craters.restore(sim,data.craters)): return null
	if sim.town and sim.map.version>1 and data.get("region",{}).has("army"):
		var net:=sim.routes
		var saved=data.region.army.get("captains")
		# A single old expedition may reserve more fighters than the new
		# population allows. Convert it before demobilizing the excess so
		# travel, shots, cargo and the remaining campaign stay consistent.
		if net.mode==net.WAR and net.leg!=net.BACK:
			var a:=net.towns[net.origin]
			var b:=net.towns[net.dest]
			if net.party.size()>a.guard.limit(a,net) or net.campaign.defenders.size()>b.guard.limit(b,net):
				var x:=net.realms.crown_of(a.number)
				var y:=net.realms.crown_of(b.number)
				if x!=y: net.strategy._adopt_campaign(net,x,y)
		if saved!=null and (not saved is PackedInt32Array or saved.size()!=net.towns.size()): return null
		for t in net.towns:
			if saved!=null:
				var id:int=saved[t.number]
				if id< -1 or id>=t.people.size(): return null
				if id>=0 and t.people[id].village!=t.number: return null
				t.guard.captain=id
			t.guard.enforce(t,net,true)
		if saved==null: net.strategy.normalize_orders(net)
	sim.rng.state=data.fauna_rng
	e.rng.state=data.forest_rng
	return sim

static func _solid(n:Trails,c:Vector2i,value:bool):
	if n.whole: n.whole.set_point_solid(c,value)
	for grid:AStarGrid2D in n.windows.values():
		if grid.region.has_point(c): grid.set_point_solid(c,value)

static func _restore_towns(sim:Sim,d:Dictionary,plants:Array,area:Dictionary) -> bool:
	var first:=sim.town
	var r:=sim.routes
	if not d.get("people") is Array: return false
	var count:int=d.people.size()
	if count<first.people.size(): return false
	if not area.is_empty():
		if area.get("version")!=1: return false
		for key in ["state","charter","local","villages","residents"]:
			if not area.get(key) is Array: return false
		if area.villages.size()>count or area.local.size()!=area.villages.size()+1 or area.residents.size()!=count: return false
		if not _assign(r,REGION,area.state) or not _assign(r.charter,CHARTER,area.charter): return false
		if not area.get("detours",{}) is Dictionary: return false
		for k in area.get("detours",{}):
			if not k is int or k<0 or k>=r.roads.size() or not area.detours[k] is PackedVector2Array: return false
			r.detours[k]=area.detours[k]
		if area.has("scout"):
			if not area.scout is Vector2i or r.mode!=r.FOUND or r.leg!=r.GATHER or r.party.size()!=1: return false
			if area.scout!=Town.Site.NONE and not first.nav.area.has_point(area.scout): return false
			r.scouting=true
			r.surveyed=area.scout
		if area.has("campaign"):
			var war=area.campaign
			if not war is Dictionary or war.get("version")!=1 or not war.get("state") is Array: return false
			if not _assign(r.campaign,CAMPAIGN,war.state): return false
		elif r.mode==r.WAR: return false
		for record in area.villages:
			if not record is Dictionary or not record.has_all(["family","trades","farming"]): return false
			r.register(Town.new(sim.eco,Town.Site.new(sim.eco,true)))
		for t in r.towns:
			var local=area.local[t.number]
			if not local is Array or not _assign(t,LOCAL,local) or t.imports.size()!=5: return false
			if local.size()>LOCAL.size():
				if local.size()!=LOCAL.size()+1 or not local[-1] is bool or not local[-1]: return false
				t.pioneer=true
		if r.automatic_count()>Sim.Routes.LIMIT: return false
	if d.has("family"):
		if not d.family is Dictionary or not d.family.get("members") is Array or d.family.members.size()!=count: return false
		first.living.clear()
		for i in count:
			if i>=first.people.size(): first.people.append(Town.Person.new())
			var p:=first.people[i]
			var member=d.family.members[i]
			if not member is Array or not _assign(p,MEMBER,member): return false
			p.birthday=-1
			if member.size()>MEMBER.size():
				if member.size()!=MEMBER.size()+1 or not member[-1] is int or member[-1]<0: return false
				p.birthday=member[-1]
			if not area.is_empty():
				if not area.residents[i] is Array or not _assign(p,RESIDENCE,area.residents[i]): return false
				if p.village<0 or p.village>=r.towns.size(): return false
				p.booked=i in r.party or i in r.campaign.defenders
			if p.alive: r.towns[p.village].living.append(p)
	elif count!=first.people.size() or r.towns.size()!=1: return false
	if d.has("trades") and (not d.trades is Dictionary or not d.trades.get("training") is Array or d.trades.training.size()!=count): return false
	var received:=0
	var taught:=0
	for t in r.towns:
		if not _restore_local(t,d if t==first else area.villages[t.number-1]): return false
		if t.tick!=first.tick or t.family.clock!=first.family.clock: return false
		received-=t.trades.inherited_tools+t.trades.inherited_homes
		taught-=t.trades.lessons
	for c in first.steps:
		if not first.nav.area.has_point(c): return false
		first.dirty_steps[c]=true
	for i in first.people.size():
		var p:=first.people[i]
		var s:=r.towns[p.village]
		if not d.people[i] is Array: return false
		var row:Array=d.people[i]
		if row.size()!=PERSON.size()+1 or not _assign(p,PERSON,row) or not _moving_ok(p,s.nav.area): return false
		if not _valid_id(row[-1],plants) or p.id!=i or p.hut< -1 or p.hut>=s.huts.size(): return false
		if p.task in [Town.FETCH,Town.DOUSE] and not area.has("milling"): return false
		if p.task<0 or p.task>=Town.ACTIONS.size() or p.cargo<0 or p.cargo>=Town.GOODS.size(): return false
		if d.has("farming"):
			if not d.farming.workers[i] is Array or not _assign(p,[&"plot",&"source"],d.farming.workers[i]): return false
			if p.plot< -1 or p.plot>=s.fields.size() or p.source< -1 or p.source>=s.huts.size(): return false
		if d.has("trades"):
			var course=d.trades.training[p.id]
			if not course is Array or not _assign(p,TRAINING,course) or p.skill.size()!=Town.Trades.NAMES.size(): return false
			for score in p.skill:
				if score<0 or score>100: return false
			if p.trade< -1 or p.trade>=p.skill.size() or (p.trade>=0 and p.skill[p.trade]<Town.Trades.START): return false
			if p.teacher!=-1 and p.teacher not in [p.mother,p.father]: return false
			if p.lessons<0 or p.received<0 or (p.lessons>0)!=(p.teacher>=0): return false
			if p.task==Town.CRAFT and (s.trades.crafter!=p.id or p.trade<0 or s.depot<0): return false
			if p.peer< -1 or not _owner_ok(s,p.peer) or (p.peer>=0)!=(p.task in [Town.TEACH,Town.STUDY]): return false
			taught+=p.lessons
			received+=p.received
		if p.task in [Town.PLOW,Town.GET_SEED,Town.SOW,Town.FILL,Town.WATER,Town.REAP] or p.cargo in [Town.SEED,Town.PAIL]:
			if p.plot<0 or s.fields[p.plot].worker!=p.id: return false
		if p.task in [Town.TAKE_WOOD,Town.TAKE_STONE] and p.source<0: return false
		if p.hut<0 and (p.task==Town.BUILD or (p.task<Town.MEET and p.cargo in [Town.WOOD,Town.STONE,Town.GRAIN])): return false
		p.plant=plants[row[-1]] if row[-1]>=0 else null
	if received!=0 or taught!=0: return false
	for t in r.towns:
		if d.has("family"):
			if not _valid_family(t): return false
		elif sim.map.version>1:
			t.family.start(t)
			if t.completed>=2: t.family.house(t)
		if not d.has("trades") and sim.map.version>1:
			for i in t.huts.size(): t.trades.grant(t,i)
		if t.trades.crafter>=0:
			var crafter:=t.people[t.trades.crafter]
			if crafter.task!=Town.CRAFT or crafter.village!=t.number: return false
		for p in t.living:
			if not d.has("trades") and p.task>=Town.TEACH: return false
			if p.peer<0: continue
			var other:=t.people[p.peer]
			if other.village!=p.village or other.peer!=p.id or p.remaining!=other.remaining or p.remaining<=0: return false
			if p.task==Town.TEACH and (p.trade<0 or other.task!=Town.STUDY or other.id not in p.children): return false
			if p.task==Town.STUDY and (other.task!=Town.TEACH or p.peer not in [p.mother,p.father]): return false
	if first.eco.map.version>1 and not first.people.is_empty():
		r.realms=Sim.Routes.Realms.new()
		if area.has("realms") and d.has("family"):
			if not r.realms.restore(area.realms,r): return false
		else: r.realms.sync(r.towns)
		if not area.has("campaign") or not d.has("family"): r.campaign.sync(r.realms)
	if area.has("strategy") and (not area.has("army") or not r.strategy.restore(r,area.strategy)): return false
	if not r.strategy.restore_occupations(r,area.get("blockades",{})): return false
	if area.has("incidents"):
		if area.has("strategy") or not area.incidents is Array or area.incidents.size()!=r.towns.size(): return false
		for t in r.towns:
			if not t.damage.restore(area.incidents[t.number]): return false
	if area.has("army"):
		if not _service(area.army,r): return false
	elif area.has("campaign"):
		# Legacy saves used a temporary draft. Preserve its actual members.
		for p in first.people:
			if p.alive and (p.task==Town.TRAIN or (r.mode==r.WAR and (p.id in r.party or p.id in r.campaign.defenders))):
				if p.village>=r.realms.seats.size(): return false
				r.towns[p.village].guard.enlist(p,r.realms.seats[p.village].capital)
	if area.has("districts"):
		var works=area.districts
		if not area.has("river") or not works is Dictionary or works.get("version")!=1: return false
		if not works.get("villages") is Array or works.villages.size()!=r.towns.size(): return false
		for t in r.towns:
			var entry=works.villages[t.number]
			if not entry is Array or entry.size()!=2 or not entry[0] is Array or not entry[1] is Array: return false
			if entry[0].size()!=t.wards.FIELDS.size() or entry[1].size()!=t.tech.EXTRA.size(): return false
			for i in [0,2]:
				if not entry[0][i] is Array: return false
				for cell in entry[0][i]:
					if not cell is Vector2i: return false
			if not _assign(t.wards,t.wards.FIELDS,entry[0]) or not _assign(t.tech,t.tech.EXTRA,entry[1]): return false
			for p in t.living:
				if p.task==Town.TRAIN: p.booked=true
	if area.has("technology"):
		var tech=area.technology
		if not d.has("family") or not tech is Dictionary or tech.get("version")!=1: return false
		if not tech.get("villages") is Array or tech.villages.size()!=r.towns.size(): return false
		for t in r.towns:
			var row=tech.villages[t.number]
			if not row is Array or not _assign(t.tech,t.tech.FIELDS,row) or not t.tech.valid(t,r): return false
			for p in t.living:
				p.gear=t.tech.kit(p.id)
				if p.service.unit and not r.campaign.active: t.guard.specialize(p)
	if area.has("culture"):
		var customs=area.culture
		if not d.has("family") or not customs is Dictionary or customs.get("version")!=1: return false
		if not customs.get("villages") is Array or customs.villages.size()!=r.towns.size(): return false
		if not area.get("deck_gaps",{}) is Dictionary: return false
		for id in area.get("deck_gaps",{}):
			if not id is int or id<0 or id>=r.towns.size() or not area.deck_gaps[id] is Dictionary: return false
			var deck:=r.towns[id].crossing
			for i in area.deck_gaps[id]:
				var fire=area.deck_gaps[id][i]
				if not i is int or i<1 or i>=deck.Seaway.MAX_STEPS: return false
				if not fire is int or fire<0 or fire>deck.BURN_TICKS: return false
				deck.gaps[i]=fire
		for t in r.towns:
			var pair=customs.villages[t.number]
			if not pair is Array or pair.size()!=2 or not pair[0] is Array or not pair[1] is Array: return false
			if not _assign(t.culture,t.culture.FIELDS,pair[0]) or not _assign(t.crossing,t.crossing.FIELDS,pair[1]): return false
			if not t.crossing.restore(t): return false
		if area.has("seaways"):
			if not area.seaways is Array or area.seaways.size()!=r.towns.size(): return false
			for t in r.towns:
				if not t.crossing.restore_seaway(t,r,area.seaways[t.number]): return false
		for t in r.towns:
			var deck:=t.crossing
			for i in deck.gaps:
				if i>=deck.length() or (deck.seaway and (deck.seaway.broken or not deck.seaway._open(i))): return false
				var c:=deck.cell(i)
				if t.nav.walkable(c) or t.nav.regions[t.nav.index(c)]!=0: return false
				t.nav.deck_gaps[c]=true
			if not t.culture.valid(t,r): return false
	if area.has("river"):
		var river=area.river
		if not area.has("culture") or not river is Dictionary or river.get("version")!=1: return false
		if not river.get("ports") is Array or river.ports.size()!=r.towns.size(): return false
		if not river.get("fishery") is Array or river.fishery.size()!=2 or not river.fishery[0] is Dictionary: return false
		for key in river.fishery[0]:
			if not key is Vector2i or not river.fishery[0][key] is int: return false
		if not _assign(r.fishery,r.fishery.FIELDS,river.fishery): return false
		for t in r.towns:
			var row=river.ports[t.number]
			if not row is Array or row.size()!=t.port.FIELDS.size() or not _assign(t.port,t.port.FIELDS,row): return false
		if not r.fishery.valid(r): return false
		for t in r.towns:
			for id in t.port.crew: t.people[id].booked=true
	elif r.towns.size()>3: return false
	if area.has("milling"):
		var mills=area.milling
		if not area.has("districts") or not mills is Dictionary or mills.get("version")!=1: return false
		if not mills.get("villages") is Array or mills.villages.size()!=r.towns.size(): return false
		for t in r.towns:
			var entry=mills.villages[t.number]
			if not entry is Array or entry.size()!=2 or not entry[0] is Array or not entry[1] is Array: return false
			if entry[0].size()!=t.mill.FIELDS.size() or entry[1].size()!=SURVEY.size() or not entry[0][0] is Array: return false
			for pos in entry[0][0]:
				if not pos is Vector2i: return false
			if not _assign(t.mill,t.mill.FIELDS,entry[0]) or not _assign(t.mill.survey,SURVEY,entry[1]): return false
			for p in t.living:
				if p.task>=Town.RAISE:
					if p.booked: return false
					p.booked=true
	if area.has("walls"):
		var works=area.walls
		if not area.has("milling") or not works is Dictionary or works.get("version")!=1: return false
		if not works.get("villages") is Array or works.villages.size()!=r.towns.size(): return false
		for t in r.towns:
			var row=works.villages[t.number]
			if not row is Array or row.size()!=t.works.FIELDS.size() or not row[0] is Array or not row[1] is Array: return false
			for key in row[0]:
				if not key is Vector2i: return false
			for gate in row[1]:
				if not gate is Dictionary: return false
			if not _assign(t.works,t.works.FIELDS,row): return false
	if area.has("districts"):
		var used:={}
		for t in r.towns:
			used[t.culture.fire]=true
			used[t.culture.statue]=true
			for h in t.huts:
				for y in Town.Plan.SIZES[h.kind].y:
					for x in Town.Plan.SIZES[h.kind].x: used[h.origin+Vector2i(x,y)]=true
			for f in t.fields:
				for y in Town.Plan.SIZES[Town.Plan.FIELD].y:
					for x in Town.Plan.SIZES[Town.Plan.FIELD].x: used[f.origin+Vector2i(x,y)]=true
		for t in r.towns:
			if not t.wards.valid(t,r,used) or not t.mill.valid(t,used): return false
		for t in r.towns:
			if not t.damage.valid(t) or not t.works.valid(t,r,used): return false
	if area.has("army"):
		var occupancy:={}
		for p in first.people:
			var slot:=p.service.refuge
			if slot==Vector2i(-1,-1): continue
			var host:=r.towns[slot.x]
			occupancy[slot]=occupancy.get(slot,0)+1
			if occupancy[slot]>Town.Evac.capacity(host,host.huts[slot.y]): return false
	if not d.has("family"): return true
	var births:=0
	var arrivals:=0
	for p in first.people:
		if p.mother>=0: births+=1
		elif first.pioneer or p.id>=6: arrivals+=1
	for t in r.towns:
		births-=t.family.births
		arrivals-=t.family.arrivals
	if births!=0 or arrivals!=0 or not _valid_routes(r) or not r.campaign.valid(r): return false
	for t in r.towns:
		if not t.works.restore_roads(t,r): return false
	return r.balanced()

static func _service(data,r) -> bool:
	if not data is Dictionary or data.get("version")!=1: return false
	var people=r.towns[0].people
	if not data.get("people") is Array or data.people.size()!=people.size(): return false
	if not data.get("towns") is Array or data.towns.size()!=r.towns.size(): return false
	if not data.get("shots") is Array or data.shots.size()>64: return false
	for t in r.towns:
		var row=data.towns[t.number]
		if not row is Array or not _assign(t.guard,Town.Army.LEDGER,row): return false
		for v in row:
			if not v is int or v<0: return false
	for p in people:
		var row=data.people[p.id]
		var s=p.service
		if not row is Array or not _assign(s,Town.Army.RECORD,row): return false
		if s.unit<0 or s.unit>=Town.Army.UNITS.size() or s.rank<0 or s.rank>4 or s.xp<0: return false
		if s.alert<0 or s.alert>=Town.Army.ALERT.size() or s.tool<0 or s.tool>=Town.Army.TOOLS.size(): return false
		if s.post<0 or s.post>=Town.Army.DUTIES.size() or s.rounds<0 or s.target< -1 or s.target>=people.size(): return false
		if not s.position.is_finite() or not s.previous.is_finite() or not s.face.is_finite(): return false
		for value in [s.health,s.condition,s.morale]:
			if value<0 or value>100: return false
		if s.style<0 or s.style>=r.campaign.Combat.CONTACT.size() or s.reaction<0 or s.reaction>4: return false
		if s.alert==Town.Army.DOWN and s.health!=0: return false
		if p.alive and s.health==0 and s.alert!=Town.Army.DOWN: return false
		if p.id in r.strategy.deployed and not s.unit: return false
		if s.joined>=0 and ((r.campaign.battle_at<0 and not r.strategy.engaged(p)) or s.joined>r.towns[0].tick): return false
		if s.alert in [Town.Army.ENGAGE,Town.Army.DOWN,Town.Army.RALLY,Town.Army.RESIST] and (r.mode!=r.WAR or r.leg!=r.OUT) and not r.strategy.engaged(p): return false
		if s.refuge!=Vector2i(-1,-1):
			var slot:Vector2i=s.refuge
			if s.unit or slot.x<0 or slot.x>=r.towns.size(): return false
			var host=r.towns[slot.x]
			if slot.y<0 or slot.y>=host.huts.size() or host.huts[slot.y].door!=p.objective: return false
		if s.unit:
			if p.age<18 or p.village>=r.realms.seats.size(): return false
			if p.alive and s.army!=r.realms.seats[p.village].capital: return false
			if p.alive and p.task not in [Town.IDLE,Town.ROAM,Town.MEET,Town.TRAIN,Town.MARCH,Town.WITHDRAW,Town.EAT,Town.EAT_GRAIN,Town.DRINK,Town.REST]:
				if not p.booked or (r.mode!=r.WAR and not (p.task==Town.SAIL and r.strategy.deployed.get(p.id,{}).has("sea"))): return false
		elif p.task in [Town.MARCH,Town.WITHDRAW,Town.TRAIN] or (r.mode==r.WAR and p.booked): return false
	for shot in data.shots:
		if r.campaign.battle_at<0 or not shot is Array or shot.size()!=8: return false
		for k in [0,1,4,5,7]:
			if not shot[k] is int: return false
		if not shot[6] is float or not is_finite(shot[6]) or shot[6]<=0. or shot[6]>1.: return false
		for k in [0,1]:
			if shot[k]<0 or shot[k]>=people.size() or not people[shot[k]].alive: return false
			if not shot[2+k] is Vector3 or not shot[2+k].is_finite(): return false
		if people[shot[0]].village==people[shot[1]].village: return false
		if people[shot[0]].village not in [r.origin,r.dest] or people[shot[1]].village not in [r.origin,r.dest]: return false
		if shot[4]<r.campaign.battle_at or shot[4]>r.towns[0].tick or shot[5]<3 or shot[5]>6: return false
		if shot[7] not in [r.campaign.Combat.BOW,r.campaign.Combat.STONE]: return false
	r.campaign.shots=data.shots.duplicate(true)
	r.campaign.active=true
	return true

static func _restore_local(s:Town,d:Dictionary) -> bool:
	if not d.has_all(["town","site","huts","rng"]): return false
	if not d.town is Array or not d.site is Array or not d.huts is Array or not d.rng is int: return false
	if not _assign(s,SETTLEMENT if s.number==0 else LOCAL_STATE,d.town) or not _assign(s.site,SITE,d.site): return false
	if d.has("family"):
		if s.eco.map.version==1 or not d.has("farming") or not d.family is Dictionary: return false
		var book:Dictionary=d.family
		if not book.has_all(["history","rng","version"]) or book.version!=1 or not book.history is Array or not book.rng is int: return false
		if not _assign(s.family,FAMILY,book.history): return false
		if not book.get("widows",{}) is Dictionary: return false
		s.family.widows=book.get("widows",{}).duplicate()
		if not book.get("extra_seed") is int or book.extra_seed<0: return false
		s.extra_seed=book.extra_seed
		s.family.rng.state=book.rng
	if d.has("farming"):
		if not d.farming is Dictionary or not _restore_farms(s,d.farming,d.huts.size()): return false
	if d.huts.size()!=s.huts.size(): return false
	if not s.people.is_empty() and (not s.nav.historic(s.site.store) or not s.nav.historic(s.site.water) or s.huts.size()<2): return false
	for i in s.huts.size():
		var h:=s.huts[i]
		if not d.huts[i] is Array or not _assign(h,HUT,d.huts[i]) or h.stage<0 or h.stage>4 or h.builder>=s.people.size(): return false
		if d.huts[i].size()>HUT.size():
			var extra=d.huts[i][HUT.size()]
			if not extra is int or extra<0 or extra>s.people.size()*2 or h.beds()==0: return false
			h.shared_beds=extra
		if not _valid_footprint(s,h.origin,h.kind,h.door): return false
		if h.kind in [Town.GRANARY,Town.DEPOT,Town.LODGE]:
			var complete:int=[-1,s.granary,s.depot,s.lodge][h.kind]
			if (complete==i)!=(h.stage==4): return false
	s.rng.state=d.rng
	if d.has("trades"):
		return d.has("family") and d.trades is Dictionary and _restore_trades(s,d.trades)
	return true

static func _owner_ok(s:Town,id:int) -> bool:
	return id==-1 or (id>=0 and id<s.people.size() and s.people[id].alive)

static func _restore_trades(s:Town,d:Dictionary) -> bool:
	if not d.has_all(["version","training","owners","ledger","tools"]) or d.version!=1: return false
	if not d.owners is PackedInt32Array or d.owners.size()!=s.huts.size(): return false
	if not d.tools is Array or d.tools.size()>Town.Trades.MAX_TOOLS: return false
	var book:=s.trades
	if not d.ledger is Array or not _assign(book,TRADE_LEDGER,d.ledger): return false
	if not _owner_ok(s,book.crafter) or book.successions<0 or book.successions>s.family.deaths: return false
	for i in s.huts.size():
		var h:=s.huts[i]
		h.owner=d.owners[i]
		if not _owner_ok(s,h.owner): return false
		if h.owner>=0 and (s.people[h.owner].village!=s.number or h.stage<4 or h.kind not in [Town.SHELTER,Town.HOUSE]): return false
	for item in d.tools:
		if not item is Vector2i or item.x<0 or item.x>=Town.Trades.NAMES.size() or not _owner_ok(s,item.y): return false
		book.tools.append(item)
	return true

static func _valid_family(s:Town) -> bool:
	var book:=s.family
	var living:=s.living.size()
	var beds:={}
	var deaths:=0
	var waiting:=0
	if book.clock<0 or book.clock>s.tick: return false
	for mother in book.widows:
		var father=book.widows[mother]
		if not mother is int or not father is int or mini(mother,father)<0 or maxi(mother,father)>=s.people.size(): return false
		var mom:=s.people[mother]
		if not mom.alive or mom.village!=s.number or mom.partner!=-1 or not mom.due or s.people[father].alive or s.people[father].female: return false
	for p in s.people:
		if p.village!=s.number: continue
		if not p.alive: deaths+=1
		if p.style<0 or p.style>=6 or p.born>book.clock or p.age<0: return false
		if p.birthday<0:
			if p.lifespan<70 or p.lifespan>84: return false
			if p.alive and p.age!=(book.clock-p.born)/Town.Family.YEAR: return false
		else:
			if p.lifespan<Town.Family.MIN_LIFE or p.lifespan>Town.Family.MAX_LIFE or p.age>p.lifespan: return false
			var reference:=book.clock if p.alive else p.died
			if p.birthday<=reference or p.birthday>reference+Town.Family.interval(p.age): return false
		if p.alive:
			if p.died!=-1: return false
			if p.home< -1 or p.home>=s.huts.size(): return false
			if p.home==-1:
				if p.age<Town.Family.ADULT or p.due>0: return false
				waiting+=1
			else:
				beds[p.home]=beds.get(p.home,0)+1
				if s.completed>=2 and beds[p.home]>s.huts[p.home].beds(): return false
		elif p.died<0 or p.died>book.clock or p.partner>=0 or p.task!=Town.IDLE or p.cargo!=Town.EMPTY: return false
		if p.partner< -1 or p.partner>=s.people.size(): return false
		if p.partner>=0:
			var mate:=s.people[p.partner]
			if mate.village!=s.number or not mate.alive or mate.partner!=p.id or p.age<18 or mate.female==p.female: return false
		if p.due!=0 and ((p.partner<0 and not book.widows.has(p.id)) or not p.female or p.due<=book.clock or p.due>book.clock+Town.Family.TERM): return false
		if p.mother>=0:
			if p.mother>=p.id or p.father<0 or p.father>=p.id: return false
			var mom:=s.people[p.mother]
			var dad:=s.people[p.father]
			if not mom.female or dad.female or p.id not in mom.children or p.id not in dad.children: return false
			if p.generation!=1+maxi(mom.generation,dad.generation): return false
		elif p.father!=-1 or p.mother!=-1 or p.generation!=1: return false
		for id in p.children:
			if id<=p.id or id>=s.people.size() or p.id not in [s.people[id].mother,s.people[id].father]: return false
	if s.completed>=2 and waiting!=maxi(0,book.expected(s)-book.beds(s)): return false
	var founders:=6 if s.number==0 and not s.pioneer and not s.people.is_empty() else 0
	return deaths==book.deaths and living==founders+book.births+book.arrivals+s.immigrants-s.emigrants-deaths

static func _valid_footprint(s:Town,anchor:Vector2i,kind:int,gate:Vector2i) -> bool:
	if Town.Plan.door(anchor,kind)!=gate or not s.nav.historic(gate): return false
	var size:Vector2i=Town.Plan.SIZES[kind]
	for y in size.y:
		for x in size.x:
			if not s.nav.obstacles.has(anchor+Vector2i(x,y)): return false
	return true

static func _restore_farms(s:Town,d:Dictionary,count:int) -> bool:
	if not d.has_all(["version","ledger","survey","fields","workers","buildings"]) or d.version!=1: return false
	for k in ["ledger","survey","fields","workers","buildings"]:
		if not d[k] is Array: return false
	if count<s.huts.size() or d.buildings.size()!=count or d.workers.size()!=(s.people.size() if s.number==0 else 0): return false
	if count+d.fields.size()>s.nav.area.get_area() or s.extra_seed>maxi(0,d.fields.size()-(1 if s.pioneer else Town.SEED_BAGS)): return false
	if not _assign(s,AGRICULTURE,d.ledger) or not _assign(s.plan,SURVEY,d.survey): return false
	if s.grain<s.held_grain or s.held_grain<0 or s.grain>s.grain_capacity() or s.seeds<0: return false
	if s.stock.x<0 or s.stock.y<0 or s.stock.x>Town.DEPOT_LIMIT.x or s.stock.y>Town.DEPOT_LIMIT.y: return false
	if s.plan.project< -1 or s.plan.project>Town.HOUSE or s.plan.radius<1 or s.plan.radius>s.nav.area.size.x: return false
	for i in count:
		if d.buildings[i]!=(Town.HOUSE if i>=5 else maxi(0,i-1)): return false
		if i>=s.huts.size(): s.huts.append(Town.Hut.new())
		s.huts[i].kind=d.buildings[i]
	for i in d.fields.size():
		var f:=Town.Field.new()
		if not d.fields[i] is Array or not _assign(f,CROP,d.fields[i]): return false
		if f.worker< -1 or f.worker>=s.people.size() or f.crop!=i or f.duration<1 or f.output<2: return false
		if f.stage<0 or f.stage>Town.Field.FALLOW or not _valid_footprint(s,f.origin,Town.Plan.FIELD,f.gate): return false
		s.fields.append(f)
	for i in 3:
		var id:int=[s.granary,s.depot,s.lodge][i]
		if id!=-1 and (id!=i+2 or id>=count): return false
	return true

static func _valid_routes(r:Sim.Routes) -> bool:
	var n:=r.towns.size()
	var first:=r.towns[0]
	if r.links.size()>n*(n-1)/2 or r.uses.size()!=r.links.size() or r.roads.size()!=r.links.size(): return false
	if r.exchanged.size()!=5 or r.swaps<0 or r.migrants<0 or r.settlers<0: return false
	for i in r.links.size():
		var link:=r.links[i]
		if link.x<0 or link.y>=n or link.x>=link.y or r.links.find(link)!=i or r.uses[i]<0: return false
		var path:=r.roads[i]
		if path.size()<2 or Vector2i(path[0])!=r.towns[link.x].site.store or Vector2i(path[-1])!=r.towns[link.y].site.store: return false
		for j in range(1,path.size()):
			var c:=Vector2i(path[j])
			if not first.nav.clearings.has(c) or path[j].distance_squared_to(path[j-1])>2.01: return false
			if not first.nav.edge_clear(Vector2i(path[j-1]),c) and not r.detours.has(i): return false
		if r.detours.has(i):
			var alternate:=r.detours[i]
			if first.nav.altered.is_empty() and first.nav.deck_gaps.is_empty(): return false
			if alternate.is_empty(): continue
			if alternate[0]!=path[0] or alternate[-1]!=path[-1] or not r._clear(alternate): return false
			for j in range(1,alternate.size()):
				if alternate[j].distance_squared_to(alternate[j-1])>2.01: return false
	# A remote settlement can send its own overland colonists. Those colonies
	# need a road to an earlier town on their bank, not necessarily to Ámbar.
	var roots:=PackedInt32Array()
	for i in n:
		var t:=r.towns[i]
		var pending:=r.mode==r.FOUND and r.leg==r.OUT and i==r.dest
		if t.settled()==pending: return false
		var root:=i
		if i>0 and not t.pioneer and t.port.parent<0 and not (pending and r.by_river()):
			for j in i:
				if r.link_index(j,i)>=0:
					root=roots[j]
					break
			if root==i: return false
			for j in i:
				if roots[j]==root and r.link_index(j,i)<0 and first.nav.altered.is_empty(): return false
		roots.append(root)
	if r.mode<0 or r.mode>r.WAR or r.leg<0 or r.leg>r.BACK: return false
	var survey:=r.charter
	if survey.attempt<0 or survey.attempt>survey.shortlist.size() or survey.shortlist.size()!=survey.scores.size(): return false
	if survey.cursor<0 or survey.cursor>survey.SIDE*survey.SIDE: return false
	for c in survey.water:
		if not first.nav.area.has_point(c): return false
	var scanning:=r.mode==r.FOUND and r.leg==r.GATHER
	if survey.source!=(r.origin if scanning else -1): return false
	if r.mode==r.IDLE:
		if r.origin!=-1 or r.dest!=-1 or r.leg!=r.GATHER or not r.party.is_empty(): return false
	else:
		if r.origin<0 or r.origin>=n or r.party.is_empty() or r.party.size()>(first.people.size() if r.mode==r.MOVE else 6): return false
		if scanning:
			if r.dest!=-1 or r.automatic_count()>=r.LIMIT: return false
			if first.eco.map.channels.is_empty() and r.by_river():
				if survey.water.size()!=survey.shortlist.size() or survey.water.size()>160: return false
				for plot in survey.shortlist:
					if not first.nav.area.grow(-2).has_point(plot): return false
		elif r.dest<0 or r.dest>=n or r.origin==r.dest: return false
		if r.mode==r.FOUND and not r.scouting and (r.party.size()<4 or (not scanning and r.towns[r.dest].settled())): return false
		if r.mode==r.TRADE and r.party.size()!=1: return false
		if r.leg==r.BACK and r.mode not in [r.TRADE,r.WAR]: return false
	var trading:=r.mode==r.TRADE and r.leg!=r.GATHER
	if trading:
		if r.give.x==r.take.x: return false
		for stack in [r.give,r.take]:
			if stack.x<1 or stack.x>4 or stack.y<2 or stack.y>4: return false
	elif r.give!=Vector2i.ZERO or r.take!=Vector2i.ZERO: return false
	var arrivals:=0
	for t in r.towns:
		if t.immigrants<0 or t.emigrants<0 or t.founded<0 or t.founded>t.tick or t.specialty<0 or t.specialty>4: return false
		arrivals+=t.immigrants
		if t.arrivals_due!=(r.party.size() if r.mode==r.MOVE and t.number==r.dest else 0): return false
		var reserved:=PackedInt32Array([0,0,0,0,0])
		if trading:
			if t.number==r.origin: reserved[r.take.x]=r.take.y
			if t.number==r.dest and r.leg==r.OUT: reserved[r.give.x]=r.give.y
		if t.imports!=reserved or t.grain+reserved[Town.GRAIN]>t.grain_capacity(): return false
		if t.stock.x+reserved[Town.WOOD]>32 or t.stock.y+reserved[Town.STONE]>18: return false
		for p in t.living:
			if p.task>=Town.MEET and not p.booked: return false
	if arrivals!=r.migrants+r.settlers: return false
	for i in r.party.size():
		var id:=r.party[i]
		if id<0 or not _owner_ok(first,id) or r.party.find(id)!=i: return false
		var p:=first.people[id]
		if p.village!=r.origin: return false
		if r.leg==r.GATHER:
			if p.task>Town.MEET: return false
			continue
		var goal:=r.dest if r.leg==r.OUT else r.origin
		var start:=r.origin if r.leg==r.OUT else r.dest
		if r.by_river():
			if p.task!=Town.SAIL: return false
		else:
			var edge:=r.road(start,goal)
			if edge<0: return false
			var expected:=r.war_path() if r.mode==r.WAR else r.route_path(edge).duplicate()
			if (r.leg==r.BACK if r.mode==r.WAR else start>goal): expected.reverse()
			if p.path!=expected:
				if r.mode!=r.WAR or r.leg!=r.OUT or p.path.size()<=expected.size(): return false
				var offset:=p.path.size()-expected.size()
				if p.path.slice(offset)!=expected: return false
				var yard:=r.towns[start].wards.yard
				if yard==Town.Site.NONE or Vector2i(p.path[0]).distance_squared_to(yard)>5: return false
				for j in offset:
					if not first.nav.edge_clear(Vector2i(p.path[j]),Vector2i(p.path[j+1])): return false
			if p.cell!=Vector2i(p.path[p.waypoint-1]): return false
		var load:=Vector2i.ZERO
		if trading:
			if not r.by_river() and p.task!=(Town.EXPORT if r.leg==r.OUT else Town.RETURNING): return false
			load=r.give if r.leg==r.OUT else r.take
		elif r.mode==r.WAR:
			if p.task!=(Town.MARCH if r.leg==r.OUT else Town.WITHDRAW): return false
			if r.leg==r.OUT: load=Vector2i(Town.GRAIN,1)
		elif not r.by_river() and p.task!=Town.MIGRATE: return false
		elif r.mode==r.FOUND and i<r.KIT.size(): load=r.KIT[i]
		if p.cargo!=load.x or p.load_count!=load.y: return false
	return true
