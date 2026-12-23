extends Node3D

const Session=preload("res://persistence/session.gd")
const States=preload("res://persistence/world_state.gd")
var saves:=Session.new()
var save_folder:=""
var visual_time:=0.
const Atlas=preload("res://render/atlas.gd")
var atlas:=Atlas.new()
const Guide=preload("res://render/field_guide.gd")
var guide:=Guide.new()
var political_view:=preload("res://render/territorial_view.gd").new()
var toolbar:=preload("res://render/top_menu.gd").new()
var editor:=preload("res://render/terrain_editor.gd").new()
var weather_view:=preload("res://render/precipitation.gd").new()
var soundscape:=preload("res://render/soundscape.gd").new()
var benchmark_realms:=false
var benchmark_war:=false
var benchmark_tech:=false
var benchmark_culture:=false
var benchmark_army:=0
const Legion=preload("res://simulation/legion_benchmark.gd")
var legion:Legion
const ScaleRun=preload("res://simulation/scale_benchmark.gd")
var scale_run:ScaleRun
var legion_size:=0
var strategic_sample:=false
var effects_peak:=0
var arrow_peak:=0
var animation_us:=0
var models_us:=0
var battle_frames:=PackedFloat32Array()
var formation_peak:=0
var missile_frames:=0
var benchmark_siege:=false
var benchmark_land:=0
var benchmark_mills:=false
var benchmark_districts:=false
var benchmark_river:=false
const Basin=preload("res://world/basin.gd")
const Camp=preload("res://render/camp.gd")
var camp:Camp
var camps:Array[Camp]=[]
var founders:=false
var camp_view:=false
const Valley=preload("res://render/valley.gd")
const Forest=preload("res://render/forest.gd")
const Walkers=preload("res://simulation/walkers.gd")
var map:Basin
var forest:Forest
var sim:Walkers
var terrain:Valley
const WorldCamera=preload("res://render/world_camera.gd")
var navigation:=WorldCamera.new()
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var hud:=Label.new()
var loading:=preload("res://render/loading.gd").new()
var focus:=Vector3.ZERO
var yaw:=.37
var zoom:=23.0
var left_down:=false
var dragging:=false
var left_start:=Vector2.ZERO
var zoom_point:=false
var framing_world:=false
var zoom_cursor:=Vector2.ZERO
var target_zoom:=23.0
var hour:=0.0
var cycling:=false
var paused:=false
var help:=false
var stats:=false
var shadows_enabled:=true
var occlusion_enabled:=true
const GRAPHICS:="user://graficos.cfg"
var follow:=-1
var accumulator:=0.0
var pending_time:=0.
var last_rate:=-1

# Fixed slices are shared by the worker and the single-threaded path.
# Only an unfinished fraction belongs to the next playback rate.
func _clock(delta:float) -> float:
	var rate:=0 if paused else clampi(guide.speed,1,5)
	if rate!=last_rate:
		pending_time=0.
		queued=0.
		accumulator=fmod(accumulator,Walkers.SLICE)
		last_rate=rate
	if not rate: return 0.
	var due:=minf(pending_time,MAX_CARRY)+minf(delta,.25)*rate
	pending_time=0.
	return due

func _elapsed_world(seconds:float):
	visual_time+=seconds
	if cycling:
		hour+=seconds*.07854
		_light()

const SIM_BUDGET_US:=8500
const MAX_CARRY:=.20
var population:=60
var options:=Basin.Options.normalize({})
var world_seed:=31415
var benchmark:=0.0
var benchmark_village:=false
var village_speed:=4
var benchmark_routes:=false
var benchmark_steps:=4900
var elapsed:=0.0
var timings:=PackedFloat64Array()
var last_usec:=0
const StartupTrace=preload("res://render/startup_trace.gd")
var startup_trace:StartupTrace
var warmup_draws:=0
var warmup_start:=0
var warmup_ms:=0.
var peak_from_play_ms:=0.
var capture:=""
var capture_frame:=0
var sim_us:=0
var build_ms:=0
var hint:=6.0
var tick_samples:=PackedFloat64Array()

# Only the RefCounted world is touched by the worker. CanvasItem draw lists
# have already been submitted at pre_draw. While the worker owns the world,
# camera-only frames use the last committed meshes and HUD. Never dereference
# live world objects in that path, including from draw or input callbacks.
class WarStep:
	var model:Walkers
	var budget:=0.
	var consumed:=0.
	var micros:=0
	var job:=-1
	var measured:=false
	var wave:=false
	var detached:=false
	var build_index:=false
	# The owner may request publication before a second catch-up step.
	var handoff:=Semaphore.new()
	var next_index:Array=[]
	const Space=preload("res://render/resident_sectors.gd")
	var samples:=PackedFloat64Array()
	func advance():
		var start_tick:=model.tick
		consumed=0.
		micros=0
		samples.clear()
		while budget>=Walkers.SLICE:
			# Give the next wave frame priority over another expensive
			# catch-up tick. Keep unfinished time in the normal queue.
			if model.phase==0 and model.tick>start_tick:
				if wave and micros>=SIM_BUDGET_US: break
				if detached and handoff.try_wait(): break
				# Once in debt, amortise the view and sector publication over
				# up to three complete steps. Never skip a phase or a decision.
				if model.tick-start_tick>=(3 if detached or budget>MAX_CARRY else 2): break
			var start:=Time.get_ticks_usec()
			model.advance_slice()
			var cost:=Time.get_ticks_usec()-start
			micros+=cost
			if measured: samples.append(cost*.001)
			budget-=Walkers.SLICE
			consumed+=Walkers.SLICE
		# Only the worker writes into this back buffer. No CanvasItem,
		# renderer references, or mutable resources are accessed here.
		if build_index and model.tick!=start_tick:
			# Active formations use the original spatial index. Large civilian
			# towns are already laid out for native projection from columns.
			var routes:=model.routes
			if not routes.strategy.deployed.is_empty() or routes.mode==routes.WAR or Space.needs_index(routes.towns):
				next_index=Space.capture(routes.towns)

var war_step:=WarStep.new()
var queued:=0.
var worker_us:=0
var wave_frames:=0
var presentation_frames:=0
var _pending_wall:=0.
var _last_blend:=0.
var _frame_span:=0.
var _last_commit:=0
var _committed_clock:=0.
var _scheduled_seconds:=0.
var _deferred_camera_time:=0.
var _frame_camera_only:=false

# Keep the blast and controls on the real-time clock. If an expensive tick
# already filled the normal catch-up queue, let the renderer submit a few
# frames before starting the next full town tick. Never advance partial AI.
func _wave_budget() -> bool:
	war_step.wave=false
	if not paused and camp.last_population.y>PowerView.Powers.TSAR_CROWD:
		for event in sim.powers.events:
			if event.kind==PowerView.Powers.TSAR and not event.has("done"):
				war_step.wave=true
				break
	if not war_step.wave or pending_time<Walkers.SLICE or guide.speed!=last_rate:
		wave_frames=0
		return false
	if worker_us>SIM_BUDGET_US*2:
		wave_frames=mini(5,worker_us/SIM_BUDGET_US-1)
	if wave_frames==0: return false
	wave_frames-=1
	return true

func _pre_draw():
	if startup_trace: startup_trace.pre_draw()
	if war_step.job>=0 or queued<=0.: return
	# Manual tests, offline captures and benchmark scripts may read the live
	# world between frames. Normal play uses an explicit handoff instead.
	war_step.detached=benchmark<=0. and not scale_run and capture.is_empty() and not war_step.wave and camp.crowd.enabled and not editor.busy() and not editor.drawing and sim.powers.events.is_empty()
	war_step.build_index=war_step.detached and not camp.far and camp.last_population.y>=WarStep.Space.MIN_RESIDENTS
	war_step.handoff.try_wait()
	war_step.next_index=[]
	war_step.model=sim
	war_step.budget=queued+accumulator
	_scheduled_seconds=war_step.budget
	war_step.measured=benchmark>0.
	queued=0.
	war_step.job=WorkerThreadPool.add_task(war_step.advance,true,"Campaña")

func _post_draw():
	if warmup_draws>0: warmup_draws-=1
	if startup_trace:
		startup_trace.post_draw()
		if startup_trace.frames.size()>=12:
			startup_trace.save()
			startup_trace=null
	if war_step.job<0: return
	if war_step.detached and not WorkerThreadPool.is_task_completed(war_step.job): return
	finish_world_step()

# A single join point for publication, input actions, pause, save and shutdown.
# A completed worker is also joined to reclaim the worker-pool task.
func finish_world_step():
	if war_step.job<0: return
	if war_step.detached and not WorkerThreadPool.is_task_completed(war_step.job):
		war_step.handoff.post()
	WorkerThreadPool.wait_for_task_completion(war_step.job)
	if not war_step.next_index.is_empty():
		for i in mini(camps.size(),war_step.next_index.size()):
			camps[i].sectors=war_step.next_index[i]
		war_step.next_index=[]
	if war_step.detached and war_step.consumed>0.:
		var now:=Time.get_ticks_usec()
		if _last_commit>0:
			_frame_span=clampf((now-_last_commit)*.000001,.016,.45)
		_last_commit=now
	war_step.job=-1
	war_step.model=null
	worker_us=war_step.micros
	_elapsed_world(war_step.consumed)
	if war_step.measured: tick_samples.append_array(war_step.samples)
	accumulator=war_step.budget
	if accumulator>=Walkers.SLICE:
		pending_time=minf(accumulator,MAX_CARRY)
		accumulator=0.

func toggle_graphics(option:String):
	if option=="shadows": shadows_enabled=not shadows_enabled
	elif option=="ssao": occlusion_enabled=not occlusion_enabled
	else: return
	var cfg:=ConfigFile.new()
	cfg.set_value("vista","sombras",shadows_enabled)
	cfg.set_value("vista","oclusion",occlusion_enabled)
	if cfg.save(GRAPHICS)!=OK: guide.notify("No se pudieron guardar los ajustes gráficos")

func _ready():
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_post_draw)
	# Player worlds use the same seed profile as the creation form.
	# Explicit benchmark scenarios and legacy fixtures have fixed inputs.
	var args:=OS.get_cmdline_user_args()
	if get_tree().current_scene==self and not Array(args).any(func(arg):return arg.begins_with("--benchmark")):
		world_seed=Basin.Options.fresh_seed(world_seed)
		for arg in args:
			if arg.begins_with("--seed="): world_seed=int(arg.get_slice("=",1))
		options=Basin.Options.landscape(world_seed)
	for option in OS.get_cmdline_user_args():
		var value:=option.get_slice("=",1)
		var field:=option.get_slice("=",0).trim_prefix("--")
		if field in Basin.Options.FIELDS and value.is_valid_int(): options[field]=int(value)
		match option.get_slice("=",0):
			"--trace-startup": startup_trace=StartupTrace.new()
			"--seed": world_seed=int(value)
			"--count","--fauna": population=maxi(int(value),2)
			"--benchmark": benchmark=float(value)
			"--benchmark-scale": scale_run=ScaleRun.new(maxi(1,int(value)))
			"--benchmark-village":
				benchmark_village=true
				if value.is_valid_int(): village_speed=clampi(int(value),1,5)
			"--benchmark-routes": benchmark_routes=true
			"--benchmark-culture": benchmark_culture=true
			"--benchmark-legion":
				legion_size=maxi(0,int(value))
				strategic_sample=true
				benchmark_routes=true
				benchmark_army=5
			"--benchmark-army","--benchmark-strategy":
				strategic_sample=field=="benchmark-strategy"
				benchmark_routes=true
				benchmark_army=clampi(int(value),1,5)
			"--benchmark-territory":
				benchmark_routes=true
				benchmark_land=clampi(int(value),1,5)
			"--benchmark-siege":
				benchmark_routes=true
				benchmark_siege=true
			"--benchmark-mills":
				benchmark_routes=true
				benchmark_mills=true
			"--benchmark-districts":
				benchmark_routes=true
				benchmark_districts=true
			"--benchmark-river":
				benchmark_routes=true
				benchmark_river=true
			"--benchmark-tech":
				benchmark_routes=true
				benchmark_tech=true
			"--benchmark-war":
				benchmark_routes=true
				benchmark_war=true
			"--benchmark-realms":
				benchmark_routes=true
				benchmark_realms=true
			"--benchmark-trades":
				benchmark_village=true
				benchmark_steps=17700
			"--benchmark-families":
				benchmark_village=true
				benchmark_steps=17400
			"--capture": capture=value
			"--eco": guide.opened=true
			"--wild": founders=false
			"--night": hour=PI
			"--yaw": yaw=float(value)
			"--zoom": zoom=float(value); target_zoom=zoom
	options=Basin.Options.normalize(options)
	if (benchmark_village or scale_run) and not "--wild" in OS.get_cmdline_user_args():
		founders=true
	if scale_run:
		save_folder="user://scale_lab"
		benchmark=0.
		capture=""
		options.size=192
	if benchmark>0.:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps=0
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.far=650.
	camera.near=.2
	add_child(camera)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("10243d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c8dcff")
	env.ambient_light_energy=.59
	if FileAccess.file_exists(GRAPHICS):
		var cfg:=ConfigFile.new()
		if cfg.load(GRAPHICS)==OK:
			shadows_enabled=cfg.get_value("vista","sombras",true)==true
			occlusion_enabled=cfg.get_value("vista","oclusion",true)==true
	env.ssao_enabled=occlusion_enabled
	env.ssao_radius=1.28
	env.ssao_intensity=1.5
	env.ssao_power=1.2
	env.ssao_light_affect=.22
	camera.environment=env
	sun.shadow_enabled=shadows_enabled
	sun.directional_shadow_max_distance=167.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_blur=1.62
	sun.shadow_opacity=.84
	sun.shadow_bias=.038
	sun.shadow_normal_bias=1.
	add_child(sun)
	_light()
	hud.position=Vector2(10,40)
	hud.add_theme_font_size_override("font_size",12)
	hud.add_theme_constant_override("outline_size",4)
	hud.add_theme_color_override("font_outline_color",Color("142130"))
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(weather_view)
	add_child(hud)
	add_child(guide)
	add_child(toolbar)
	toolbar.visible=capture.is_empty()
	add_child(atlas)
	add_child(loading)
	add_child(soundscape)
	soundscape.setup("--sin-audio" in OS.get_cmdline_user_args())
	var playable:=benchmark<=0. and capture.is_empty() and (get_tree().current_scene==self or save_folder!="")
	var resumed:=false
	if playable:
		get_tree().auto_accept_quit=false
		resumed=saves.start(self,save_folder,args.is_empty() or args==PackedStringArray(["--trace-startup"]))
	if benchmark>0. and benchmark_routes:
		var example:=Session.Store._read(Session.STRATEGY if strategic_sample else Session.BATTLE if benchmark_army else Session.TERRITORY if benchmark_land else Session.SIEGE if benchmark_siege else Session.MILLS if benchmark_mills else Session.DISTRICTS if benchmark_districts else Session.RIVER if benchmark_river else Session.TECH if benchmark_tech else Session.CAMPAIGN if benchmark_war else (Session.REALMS if benchmark_realms else Session.DEMO),true)
		if not example.has("snapshot"):
			push_error("Falta el ejemplo regional")
			get_tree().quit(1)
			return
		var model:=States.restore(example.snapshot.world)
		if legion_size:
			legion=Legion.new()
			legion.deploy(model.routes,legion_size)
		_generate(model,example.snapshot.view)
		paused=false
		guide.speed=benchmark_land if benchmark_land else 4
		if benchmark_army:
			guide.speed=benchmark_army
			guide.clear()
			guide.camp_open=false
			camp_view=legion!=null
			follow=-1
			focus=(sim.routes.campaign.Combat.arena(sim.routes.towns[sim.routes.strategy.fronts[0].dest]) if strategic_sample else _arena())+Vector3.UP
			sim.nav.profiling=true
			zoom=57. if legion else 11.
		resumed=true
	if not resumed:
		_generate()
		if scale_run and not scale_run.populate(self):
			get_tree().quit(1)
			return
		if benchmark>0. and benchmark_village and has_camp():
			for step in benchmark_steps: sim.advance()
			_camp_focus()
			guide.family_open=benchmark_steps==17400
			guide.trades_open=benchmark_steps==17700
			guide.speed=village_speed
		_view(0.)
	# Draw the real camera under the loading card. The second presentation
	# drains the initial render queue before input and simulation begin.
	if get_tree().current_scene==self and DisplayServer.get_name()!="headless" and not get_viewport().disable_3d:
		warmup_start=Time.get_ticks_usec()
		loading.prepare_view()
		warmup_draws=2
	print("GPU ",RenderingServer.get_video_adapter_name()," | ",get_viewport().size)

func _show_load_error():
	saves.open_menu()
	saves.menu.report("No se pudo reanudar la última partida. Elige otro guardado.")

func _notification(what:int):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and saves.enabled:
		finish_world_step()
		editor.flush(self)
		saves.close_request()

func _exit_tree():
	finish_world_step()
	if saves.enabled: saves.flush()

func loading_stage(label:String,progress:float):
	if saves.enabled and DisplayServer.get_name()!="headless": loading.stage(label,progress)

const Firelight=preload("res://render/firelight.gd")
const PowerView=preload("res://render/power_view.gd")
var power_view:PowerView
var firelight:Firelight

func new_ocean() -> bool:
	if not saves.enabled: return false
	editor.cancel(self)
	var setup:=Basin.Options.normalize({"layout":1,"size":map.extent*2,"rivers":0,"lakes":0,
		"mountains":0,"hills":0,"rolling":0,"plains":100})
	var seed_value:=Basin.Options.fresh_seed(world_seed)
	return saves.new_world("Océano %d"%seed_value,seed_value,setup,true)

func _generate(candidate:Walkers=null,saved_view:Dictionary={},ocean:=false):
	finish_world_step()
	_pending_wall=0.
	_last_commit=0
	_last_blend=0.
	_frame_span=0.
	_deferred_camera_time=0.
	editor.cancel(self)
	soundscape.reset()
	queued=0.
	worker_us=0
	wave_frames=0
	war_step.wave=false
	atlas.reset()
	left_down=false
	dragging=false
	zoom_point=false
	framing_world=false
	toolbar.close(true)
	var start:=Time.get_ticks_msec()
	if terrain:
		terrain.queue_free()
		forest.queue_free()
		for node in camps: node.queue_free()
		camps.clear()
	if candidate:
		sim=candidate
		map=sim.map
		options=map.settings.duplicate()
		world_seed=map.world_seed
		population=sim.animals.size()
	else:
		loading_stage("Generando el valle…",.1)
		map=Basin.new(world_seed,options)
		if ocean: map.make_ocean()
		loading_stage("Poblando el mundo…",.29)
		sim=Walkers.new(map,population,founders)
		population=sim.animals.size()
	weather_view.reset(sim.weather)
	soundscape.last_strike=sim.weather.strikes
	navigation.bind(map)
	loading_stage("Trazando ríos y relieve…",.48)
	terrain=Valley.new()
	add_child(terrain)
	terrain.build(map,sim.eco)
	power_view=PowerView.new()
	terrain.add_child(power_view)
	sim.eco.stone_changes.clear()
	loading_stage("Preparando el bosque…",.73)
	forest=Forest.new()
	add_child(forest)
	forest.populate(map,sim)
	terrain.sync_edits(forest)
	loading_stage("Levantando las aldeas…" if sim.town else "Preparando el paisaje…",.94)
	camp=Camp.new()
	add_child(camp)
	camps.append(camp)
	_uniform_revision=-1
	_liveries()
	camp.build(sim.town,terrain.turf,terrain.stream,sim.routes.towns)
	firelight=Firelight.new()
	camp.add_child(firelight)
	if soundscape.available: camp.battle.sound.connect_mix(soundscape.bus_names[4])
	elif "--sin-audio" in OS.get_cmdline_user_args(): camp.battle.sound.disabled=true
	_add_camps()
	forest.bind_occupancy(camp.path_tex)
	guide.bind(sim,camera,forest,terrain,camp)
	political_view.bind(self)
	camp_view=has_camp() and not guide.opened and benchmark==0.
	accumulator=0.
	pending_time=0.
	_light()
	terrain.turf.set_shader_parameter("trunks",forest.contact_tex)
	terrain.turf.set_shader_parameter("canopy",ImageTexture.create_from_image(forest.shade))
	focus=Vector3(map.center(0.),map.water(0.)+1.,0.)
	follow=-1
	if camp_view:
		focus=guide.town.center()
		if zoom==23.: zoom=13.; target_zoom=13.
		if yaw==.37: yaw=.83
	if candidate:
		States.apply_view(self,saved_view)
		_light()
	if ocean:
		_overview()
		zoom=target_zoom
	loading.finish()
	build_ms=Time.get_ticks_msec()-start
	print("Semilla ",world_seed," | árboles ",forest.tree_count," | fauna ",population," | generación ms ",build_ms)

func _add_camps():
	while camps.size()<sim.routes.towns.size():
		# A landing can still be cancelled by moving the shore. Wait for
		# the colonists before drawing plots, a spring or grass at the site.
		if sim.routes.by_river() and not sim.routes.towns[camps.size()].settled(): break
		var next:=Camp.new()
		add_child(next)
		next.build(sim.routes.towns[camps.size()],terrain.turf,terrain.stream,sim.routes.towns,camp)
		camps.append(next)

func has_camp() -> bool:
	return sim.routes.total()>0

func visit_town(id:int):
	if id<0 or id>=sim.routes.towns.size(): return
	if sim.routes.towns[id].settled() and sim.routes.towns[id].living.is_empty(): return
	guide.select_town(id)
	guide.page=0
	_camp_focus()

func follow_party():
	if sim.routes.party.is_empty():
		guide.notify("No hay viajeros en camino")
		return
	var id:=sim.routes.party[0]
	guide.clear()
	guide.select_town(sim.town.people[id].village)
	guide.page=guide.town.living.find(sim.town.people[id])/6
	follow=population+id
	camp_view=false
	target_zoom=9.

func show_routes(political:=false):
	if not has_camp() or map.version==1:
		guide.notify("Las rutas necesitan un valle regional habitado")
		return
	_camp_focus()
	guide.routes_open=true
	guide.realms_open=political
	guide.route_panel.page=guide.town.number/4
	_frame_routes()

func _frame_routes():
	if sim.routes.towns.size()<2: return
	# Fit the actual paths into the free area to the left of the ledger.
	var points:=PackedVector3Array()
	var middle:=sim.town.center()
	for t in sim.routes.towns: points.append(t.center()-middle)
	if sim.routes.by_river() and sim.routes.leg!=sim.routes.GATHER:
		var source:=sim.routes.towns[sim.routes.origin]
		for j in 41: points.append(source.port.sample(source,j/40.)-middle)
	for path in sim.routes.roads:
		for point in path: points.append(sim.town.point(Vector2i(point))-middle)
	var screen:=get_viewport().get_visible_rect().size
	var available:=(screen.x-242.)/screen.y
	var best:=INF
	for i in 72:
		var angle:=PI*(i-36)/72.
		var axes:=Basis.from_euler(Vector3(-.76,angle,0.))
		var area:=Rect2()
		for delta in points: area=area.expand(Vector2(axes.x.dot(delta),axes.y.dot(delta)))
		var span:=maxf(31.,maxf((area.size.x+15.)/available,area.size.y+17.))
		var pan:=area.get_center()
		var center:=middle+axes.x*(pan.x+span*121./screen.y)-Vector3(sin(angle),0,cos(angle))*(pan.y+1.)/sin(.76)
		if span>=best: continue
		best=span
		focus=center
		target_zoom=span
		yaw=angle

func _camp_focus():
	if not has_camp(): return
	zoom_point=false
	guide.clear()
	guide.trades_open=false
	guide.family_open=false
	guide.camp_open=true
	guide.opened=false
	follow=-1
	camp_view=true
	focus=guide.town.center()
	target_zoom=maxf(10.,guide.town.huts[0].base.distance_to(guide.town.huts[1].base)+4.)
	yaw=.83
	if not guide.town.fields.is_empty(): _frame_village()

func _frame_village():
	var basis_view:=Basis.from_euler(Vector3(-.76,yaw,0.))
	var center:=guide.town.center()
	var area:=Rect2(Vector2.ZERO,Vector2.ZERO)
	var places:Array[Vector3]=[]
	for h in guide.town.huts: places.append(h.base)
	for f in guide.town.fields: places.append(f.base)
	for i in guide.town.mill.sites.size():
		var at:=guide.town.mill.base(guide.town,i)
		places.append(at)
		places.append(at+Vector3.UP*(6.8 if i==0 else 3.4))
	for c in guide.town.wards.towers:
		var at:=guide.town.point(c)
		places.append(at)
		places.append(at+Vector3.UP*5.)
	if guide.town.wards.yard!=guide.town.Site.NONE: places.append(guide.town.point(guide.town.wards.yard))
	for p in places:
		var d:=p-center
		area=area.expand(Vector2(basis_view.x.dot(d),basis_view.y.dot(d)))
	var aspect:=get_viewport().get_visible_rect().size.aspect()
	target_zoom=maxf(14.,maxf((area.size.x+7.)/(aspect*.69),(area.size.y+7.)/.86))
	var middle:=area.get_center()
	var right:=basis_view.x
	var forward:=Vector3(sin(yaw),0.,cos(yaw))
	focus=center+right*(middle.x+target_zoom*aspect*.126)-forward*(middle.y+.35+target_zoom*.033)/sin(.76)

func _visit_plot():
	if map.version==1:
		guide.notify("Para cultivar, crea un valle nuevo con F9")
		return
	if not has_camp():
		guide.notify("Este valle no tiene habitantes")
		return
	if guide.town.fields.is_empty():
		guide.notify("Buscando una llanura fértil" if guide.town.completed==2 else "El primer cultivo se planifica después de los dos refugios")
		return
	var next:=(guide.field_id+1)%guide.town.fields.size()
	guide.clear()
	guide.trades_open=false
	guide.family_open=false
	guide.field_id=next
	guide.camp_open=true
	guide.opened=false
	_inspect_site(guide.town.fields[next].base)

func _visit_house():
	if not has_camp() or guide.town.huts.size()<=5:
		guide.notify("Las viviendas se amplían al crecer las familias")
		return
	var next:=guide.hut_id+1
	if next>=guide.town.huts.size() or next<5: next=5
	guide.clear()
	guide.hut_id=next
	guide.camp_open=true
	guide.trades_open=false
	guide.family_open=false
	guide.opened=false
	_inspect_site(guide.town.huts[next].base)

func open_port(id:int):
	if not has_camp() or map.version<2:
		guide.notify("La navegación necesita una aldea regional")
		return
	if id<0 or id>=sim.routes.towns.size(): return
	visit_town(id)
	guide.routes_open=true
	guide.port_open=true
	if guide.town.culture.dock!=guide.town.Site.NONE: view_landmark("dock")

func view_boat():
	if not guide.port_open or guide.town.port.built==0: return
	guide.harbor.tracking=true
	camp_view=true
	zoom_point=false
	yaw=.58
	target_zoom=8.4

func political_option(option:String) -> bool:
	if option=="civil_combat": return sim!=null and sim.routes.realms.civil_combat
	if option=="original_colors": return sim!=null and sim.routes.heraldry.show_original
	if option=="debug": return guide.strategy_panel.tab=="debug"
	if option in ["incite","peace"]: return guide.strategy_panel.choice==option
	if option in guide.strategy_panel.layers: return guide.strategy_panel.layers[option]
	match option:
		"land": return guide.show_land
		"lines": return guide.show_boundaries
		"names": return guide.show_names
		"info": return guide.realm_panel.territorial
	return false

func toggle_politics(option:String):
	if not has_camp() or map.version<2:
		guide.notify("Hace falta una aldea en un valle regional")
		return
	var panel:=guide.strategy_panel
	if option in panel.layers:
		panel.layers[option]=not panel.layers[option]
		panel.last_key.x=-1
	match option:
		"original_colors":
			var flags:=sim.routes.heraldry
			flags.show_original=not flags.show_original
			flags.sync(sim.routes)
			panel.layers.allies=false
			panel.layers.enemies=false
			panel.selected=-1
			panel.focus_revision+=1
			guide.show_land=true
			guide.notify("Colores originales de los reinos" if flags.show_original else "Colores de las alianzas")
		"civil_combat":
			var r:=sim.routes.realms
			r.civil_combat=not r.civil_combat
			guide.notify("Civiles combaten · "+("Contra todos los invasores" if r.civil_combat else "Solo contra otras especies"))
		"incite","peace":
			if panel.choice==option:
				panel.cancel_choice()
			else:
				var crowns:=0
				for i in sim.routes.realms.seats.size():
					if sim.routes.realms.seats[i].capital==i and sim.routes.inhabited(i,true): crowns+=1
				if crowns<2:
					guide.notify("Hacen falta dos reinos independientes")
					return
				guide.clear()
				guide.camp_open=false
				guide.opened=false
				guide.timeout=0.
				_free_camera()
				panel.choice=option
		"houses":
			inspect_house(guide.town.number)
		"wars","relations","journal","debug":
			guide.clear()
			guide.camp_open=false
			guide.opened=false
			panel.tab=option
			panel.cursor=0
			panel.history=false
			panel.page=0
		"allies","enemies":
			panel.focus_revision+=1
			if panel.layers[option]:
				panel.layers["enemies" if option=="allies" else "allies"]=false
				guide.clear()
				guide.camp_open=false
				guide.opened=false
				guide.show_land=true
				panel.pulse_time=0.
				if panel.selected<0: guide.notify("Elige un reino por su nombre o territorio")
			else: panel.selected=-1
		"columns":
			panel.troops.reset()
			if panel.layers.columns:
				guide.clear()
				guide.camp_open=false
				guide.opened=false
		"names": guide.show_names=not guide.show_names
		"land":
			guide.show_land=not guide.show_land
			guide.show_boundaries=guide.show_land
			if not guide.show_land:
				panel.layers.allies=false
				panel.layers.enemies=false
				panel.selected=-1
				panel.focus_revision+=1
			if not guide.show_land and guide.realm_panel.territorial: close_territory()
		"lines": guide.show_boundaries=not guide.show_boundaries
		"info":
			if guide.realm_panel.territorial: close_territory()
			else: inspect_territory(guide.town.number,guide.town.site.store)
	guide.queue_redraw()

func close_territory():
	guide.clear()
	guide.camp_open=false
	guide.queue_redraw()

func inspect_territory(i:int,c:Vector2i):
	if i<0 or i>=sim.routes.realms.seats.size() or not sim.routes.inhabited(i): return
	guide.clear()
	guide.select_town(i)
	guide.trades_open=false
	guide.family_open=false
	guide.camp_open=true
	guide.opened=false
	guide.routes_open=true
	guide.realms_open=true
	guide.realm_panel.territorial=true
	guide.realm_panel.parcel=c
	guide.realm_panel.link_page=0
	follow=-1
	camp_view=false
	guide.queue_redraw()

func inspect_house(id:int):
	if id<0 or id>=sim.routes.realms.seats.size() or not sim.routes.inhabited(id): return
	inspect_territory(id,sim.routes.towns[id].site.store)
	guide.realm_panel.court_open=false
	guide.realm_panel.population=true

func _select_territory(pos:Vector2) -> bool:
	if guide.planting or guide.port_open or not has_camp(): return false
	for rect in guide.panels:
		if rect.has_point(pos): return guide.strategy_panel.choosing
	if guide.tags.dense and guide.tags.hovered>=0 and guide.tags.anchors[guide.tags.hovered].distance_to(pos)<11.:
		var pin:=guide.tags.hovered
		if not guide.strategy_panel.select(self,pin): inspect_house(pin)
		return true
	for id in guide.tags.labels:
		if guide.tags.labels[id].has_point(pos):
			if not guide.strategy_panel.select(self,id): inspect_house(id)
			return true
	if not (guide.show_land or guide.show_boundaries or guide.strategy_panel.choosing): return false
	var c:=guide.ground_cell(pos)
	var id:=sim.routes.territory.at(c)
	# A newly painted island can still be waiting for its first border survey.
	if id<0 and guide.strategy_panel.choosing:
		var host:=sim.host(c)
		if host and host.site.store.distance_squared_to(c)<=9: id=host.number
	if sim.routes.inhabited(id):
		if not guide.strategy_panel.select(self,id): inspect_territory(id,c)
	else:
		if guide.realm_panel.territorial: close_territory()
		guide.notify("Sin dominio territorial")
	return true

func open_forts(index:=-1):
	show_routes(true)
	if not guide.realms_open: return
	var panel:=guide.realm_panel
	panel.districts=true
	panel.forts=true
	panel.gate_index=index
	panel.visit_fort(guide)
	guide.queue_redraw()

func open_mills(index:=0):
	show_routes(true)
	if not guide.realms_open: return
	guide.realm_panel.districts=true
	guide.realm_panel.milling=true
	view_landmark(guide.town.mill.LANDMARKS[index] if index<guide.town.mill.sites.size() else "village")
	guide.queue_redraw()

func view_landmark(kind:String):
	var t:=guide.town
	var c:=t.culture
	follow=-1
	camp_view=true
	zoom_point=false
	yaw=.58
	target_zoom=18.
	var at:=t.center()+Vector3.UP
	match kind:
		"gate":
			var gate:=t.works.gates[guide.realm_panel.gate_index]
			var normal:=Vector3(gate.face.x,0,gate.face.y)
			var axis:=Vector3(gate.face.y,0,-gate.face.x)
			yaw=atan2(normal.x,normal.z)+.48
			at=t.point(gate.cell)+Vector3.UP*1.26+axis*float(gate.right-gate.left)*.38
			target_zoom=clampf(7.6+(gate.left+gate.right)*.54,13.,19.)
			if t.works.alarm==guide.realm_panel.gate_index:
				yaw=atan2(normal.x,normal.z)+.86
				at=t.point(gate.cell)+Vector3.UP*1.52+normal*1.66
				target_zoom=15.
		"road":
			var path:=sim.routes.roads[guide.realm_panel.road_index]
			at=t.point(Vector2i(path[path.size()/2]))
			target_zoom=clampf(path.size()*.55,19.,56.)
		"work":
			if t.works.job==t.works.IDLE: return
			at=t.point(t.works.site)+Vector3.UP*.65
			target_zoom=10.
		"mill","oven","silo","stable","manor":
			var i:=t.mill.LANDMARKS.find(kind)
			if i>=t.mill.sites.size(): return
			guide.realm_panel.workshop_index=i
			yaw=.42 if i==0 else -.38
			at=t.mill.base(t,i)+Vector3.UP*float([2.65,1.22,1.52,1.42,2.1][i])
			target_zoom=11. if i in [0,4] else 7.6
		"yard":
			if t.wards.yard==t.Site.NONE: return
			at=t.point(t.wards.yard)+Vector3.UP*.94
			yaw=-.29
			target_zoom=8.8
		"well","tower":
			var list:=t.wards.wells if kind=="well" else t.wards.towers
			if list.is_empty(): return
			var index:=guide.realm_panel.well_index if kind=="well" else guide.realm_panel.tower_index
			at=t.point(list[index])+Vector3.UP*(1. if kind=="well" else 2.3)
			yaw=.43
			target_zoom=7.5 if kind=="well" else 11.5
		"neighborhood":
			at=t.huts.back().base+Vector3.UP
			target_zoom=23.
		"bridge":
			t=t.crossing.landmark(t,sim.routes)
			if not t.crossing.exists(): return
			at=t.crossing.center(t)
			target_zoom=maxf(12.,float(t.crossing.length())*1.22)
			yaw=.42
		"dock":
			yaw=.83
			if c.dock==t.Site.NONE: return
			at=t.point(c.dock)
			at.x=map.shoreline(at.x,at.z,1.)
			at.y=map.water_at(at.x,at.z)+.45
			target_zoom=10.
		"fire","statue":
			yaw=-.78
			var cell:Vector2i=c.get(kind)
			if cell==t.Site.NONE: return
			at=t.point(cell)+Vector3.UP*.94
			target_zoom=8.5 if kind=="fire" else 9.5
	focus=at+Vector3(cos(yaw),0.,-sin(yaw))*target_zoom*.295

func _inspect_site(point:Vector3):
	zoom_point=false
	follow=-1
	camp_view=true
	focus=point+Vector3.UP*.25
	target_zoom=9.5

func _light():
	var day:=.5+.5*cos(hour)
	if forest:
		forest.motes.set_shader_parameter("darkness",1.-smoothstep(.0,.38,day))
	sun.rotation=Vector3(-.81-.14*day,1.52+.64*sin(hour),0.)
	sun.light_color=Color("8fb0ff").lerp(Color("ffeaca"),day)
	sun.light_energy=.2+day*.72
	env.ambient_light_energy=.21+.41*day
	env.ambient_light_color=Color("6683bb").lerp(Color("d2e1fa"),day)
	var rain:=weather_view.strength
	var flash:=weather_view.flash
	sun.light_energy*=1.-.5*rain
	sun.light_color=sun.light_color.lerp(Color("a9c8f8"),rain*.75)
	env.ambient_light_energy=env.ambient_light_energy*(1.-.14*rain)+flash*.57
	env.ambient_light_color=env.ambient_light_color.lerp(Color("bad6ff"),rain*.65+flash*.3)

func select_weather(option:int):
	var w:=sim.weather
	if sim.map.version<2:
		guide.notify("Requiere un mundo con ecosistema")
		return
	if option==4:
		if not w.strikes:
			guide.notify("Todavía no han caído rayos")
			return
		_free_camera()
		guide.clear()
		camp_view=false
		follow=-1
		focus=Vector3(w.last_cell.x,map.height(w.last_cell.x,w.last_cell.y)+1.,w.last_cell.y)
		target_zoom=13.
		guide.notify("Último rayo · "+("Provocó un incendio" if w.lit else "Sin incendio"))
		return
	var c:=Vector2i(roundi(focus.x),roundi(focus.z))
	w.choose(sim,option,c)
	guide.notify("Clima · "+w.NAMES[option]+(" · En pausa" if paused else ""))

func _locate(c:Vector2i):
	_free_camera()
	guide.clear()
	for t in sim.routes.towns:
		if c.distance_squared_to(t.site.store)<144:
			visit_town(t.number)
			return
	camp_view=false
	follow=-1
	focus=Vector3(c.x,map.height(c.x,c.y)+1.,c.y)
	target_zoom=minf(zoom,18.)
	zoom=target_zoom

func choose_creature(kind:int):
	editor.cancel(self)
	guide.clear()
	guide.camp_open=false
	guide.opened=false
	guide.creature=kind
	guide.placed=0
	guide.timeout=0.
	guide.preview=Guide.NONE
	follow=-1
	camp_view=false
	guide.queue_redraw()

func _place_creature(pos:Vector2):
	if guide.cancel_placement.has_point(pos):
		guide.creature=-1
		return
	if guide.placement_box().has_point(pos): return
	var cell:=guide.ground_cell(pos)
	if cell==Guide.NONE or not sim.nav.walkable(cell):
		guide.notify("Busca tierra transitable")
		return
	var before:=sim.routes.towns.size()
	if not sim.place(guide.creature,cell):
		if guide.creature==Walkers.HUMAN and sim.human_limit_reached(cell):
			guide.notify(guide.LIMIT_NOTICE)
		else:
			guide.notify("Falta espacio para dos refugios" if guide.creature==Walkers.HUMAN else "Busca tierra transitable")
		return
	population=sim.animals.size()
	guide.placed+=1
	guide.timeout=0.
	if guide.creature==Walkers.HUMAN:
		var id:=sim.town.people[-1].village
		guide.select_town(id)
		guide.creature=Walkers.HUMAN
		if before<sim.routes.towns.size(): guide.notify("Nueva aldea · "+Walkers.Routes.Realms.place_name(id))

func _prepare_camera():
	navigation.prepare(get_viewport().get_visible_rect().size,yaw)

func _free_camera():
	framing_world=false
	guide.harbor.tracking=false
	camp_view=false
	follow=-1
	zoom_point=false

func _wheel(pos:Vector2,inward:bool,factor:=1.):
	var tracking:=follow>=population
	if not tracking: _free_camera()
	_prepare_camera()
	var steps:=factor if factor>0. else 1.
	var scale:=pow(.86,steps if inward else -steps)
	target_zoom=clampf(target_zoom*scale,WorldCamera.MIN_SIZE,navigation.max_size)
	if tracking: return
	zoom_cursor=pos-navigation.screen*.5
	navigation.anchor(focus,zoom_cursor,zoom)
	zoom_point=true

func _pan(pixels:Vector2):
	_free_camera()
	_prepare_camera()
	target_zoom=zoom
	focus=navigation.limit(focus+navigation.pan(pixels)*zoom,zoom)

func _overview():
	_free_camera()
	guide.clear()
	guide.camp_open=false
	guide.opened=false
	_prepare_camera()
	framing_world=true
	target_zoom=navigation.overview_size

func cycle_margin():
	_prepare_camera()
	navigation.margin=(navigation.margin+1)%WorldCamera.MARGINS.size()
	_prepare_camera()
	if framing_world: target_zoom=navigation.overview_size
	guide.notify("Margen exterior · %d %%"%WorldCamera.MARGINS[navigation.margin])

func _left_click(pos:Vector2):
	if toolbar.covers(pos): return
	if (guide.fire_tool or guide.creature>=0 or guide.planting) and hud.visible and hud.text!="" and Rect2(hud.position,hud.get_minimum_size()).has_point(pos): return
	if guide.strategy_panel.click(self,pos): return
	if guide.creature>=0:
		_place_creature(pos)
		return
	if guide.fire_tool:
		for panel in guide.panels:
			if panel.has_point(pos): return
		if guide.notice.has_point(pos): return
		guide.fire_at(pos)
		return
	var human:=guide.pick_human(pos)
	if human>=0:
		follow=human
		zoom_point=false
		camp_view=false
		target_zoom=7.5
		guide.notify("Siguiendo a "+sim.town.people[human-population].first_name+" · P para soltar")
		return
	if _select_territory(pos): return
	if guide.port_open:
		guide.harbor.click(guide,pos)
		return
	if guide.realms_open:
		guide.realm_panel.click(guide,pos)
		return
	if guide.routes_open and guide.route_panel.click(guide,pos): return
	var pick:=guide.click(pos,false)
	if pick!=-2: follow=pick
	if pick==-1 and guide.field_id>=0: _inspect_site(guide.town.fields[guide.field_id].base)
	if pick==-1 and guide.hut_id>=0: _inspect_site(guide.town.huts[guide.hut_id].base)
	if pick>=0:
		zoom_point=false
		target_zoom=7.5 if pick>=population else 9.
		camp_view=false

func _unhandled_input(e:InputEvent):
	if benchmark>0. or warmup_start: return
	if saves.enabled and saves.menu.visible: return
	if atlas.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode in [KEY_M,KEY_ESCAPE]: atlas.close()
			elif e.keycode>=KEY_1 and e.keycode<=KEY_9: atlas._layer(e.keycode-KEY_1)
		return
	# A pointer move or a wheel over the map touches only camera/UI state.
	# A click, a tool stroke or a shortcut may mutate the model.
	if war_step.job>=0:
		var motion:=e is InputEventMouseMotion
		var wheel:bool=e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]
		if (not motion and not wheel) or editor.drawing or toolbar.editing():
			finish_world_step()
	if toolbar.handle(e):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			left_down=false
			dragging=false
		return
	if e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				left_down=true
				left_start=e.position
				dragging=false
				for panel in guide.panels:
					if panel.has_point(e.position):
						left_down=false
						_left_click(e.position)
						return
			else:
				var select:bool=left_down and not dragging and e.position.distance_to(left_start)<4.
				left_down=false
				dragging=false
				if select: _left_click(e.position)
			return
		if not e.pressed: return
		if e.button_index==MOUSE_BUTTON_RIGHT and guide.strategy_panel.choosing:
			guide.strategy_panel.cancel_choice()
			return
		if e.button_index==MOUSE_BUTTON_RIGHT and guide.creature>=0:
			guide.creature=-1
			return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_wheel(e.position,e.button_index==MOUSE_BUTTON_WHEEL_UP,e.factor)
	if e is InputEventMouseMotion:
		if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			zoom_point=false
			yaw-=e.relative.x*.008
		var motion:Vector2=e.relative
		var pan:bool=(e.button_mask&MOUSE_BUTTON_MASK_MIDDLE)!=0
		if left_down and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			if not dragging:
				motion=e.position-left_start
				if motion.length()<4.: return
				dragging=true
			pan=true
		if pan:
			_pan(-motion)
	if e is InputEventKey and e.pressed and not e.echo:
		command(e.keycode)

func command(code:int):
	finish_world_step()
	# Camera movement and modifier keys must not disarm a selected tool.
	if code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_E,KEY_Q,KEY_SHIFT,KEY_CTRL,KEY_ALT]: return
	if code in [KEY_F5,KEY_F9,KEY_M]: editor.flush(self)
	var active_fire:=guide.fire_tool
	if code in [KEY_H,KEY_TAB,KEY_Y,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]: zoom_point=false
	if code not in [KEY_SPACE,KEY_G,KEY_F5,KEY_F3,KEY_F11,KEY_N,KEY_C,KEY_T,KEY_F1,KEY_M,KEY_F9]:
		editor.cancel(self)
		guide.creature=-1
		guide.fire_tool=0
		guide.strategy_panel.cancel_choice()
	match code:
		KEY_0: open_port(guide.town.number if has_camp() else 0)
		KEY_F15,KEY_F16,KEY_F17,KEY_F18,KEY_F19,KEY_F20,KEY_F21:
			if sim.map.version<2:
				guide.notify("Requiere un mundo con ecosistema")
				return
			follow=-1
			guide.clear()
			guide.camp_open=false
			guide.opened=false
			var tool:=guide.power_for(code)
			guide.fire_tool=0 if active_fire==tool else tool
			guide.timeout=0.
		KEY_F14:
			if saves.enabled: saves._example(Session.CIVIL,"Guerra civil · Ejemplo")
		KEY_F13:
			if saves.enabled: saves.open_strategy()
		KEY_BACKSLASH:
			if saves.enabled: saves.open_territory()
		KEY_EQUAL:
			if saves.enabled: saves.open_siege()
		KEY_MINUS:
			if saves.enabled: saves.open_battle()
		KEY_BRACKETLEFT: open_forts()
		KEY_COMMA: open_mills()
		KEY_PERIOD:
			if saves.enabled: saves.open_mills()
		KEY_7:
			if saves.enabled: saves.open_districts()
		KEY_8:
			show_routes(true)
			if guide.realms_open:
				guide.realm_panel.districts=true
				view_landmark("yard" if guide.town.wards.yard!=guide.town.Site.NONE else "village")
		KEY_9:
			if saves.enabled: saves.open_river()
		KEY_Z:
			show_routes(true)
			if guide.realms_open:
				guide.realm_panel.culture=true
				view_landmark("village")
		KEY_I:
			show_routes(true)
			if guide.realms_open: guide.realm_panel.technology=true
		KEY_BRACKETRIGHT:
			show_routes(true)
			if guide.realms_open:
				guide.realm_panel.military=true
				guide.realm_panel.roster=true
		KEY_K:
			if guide.realm_panel.territorial: guide.realm_panel.territorial=false
			elif guide.realms_open and (guide.realm_panel.culture or guide.realm_panel.districts):
				guide.realm_panel.districts=false
				guide.realm_panel.milling=false
				guide.realm_panel.forts=false
				guide.realm_panel.culture=false
				_frame_routes()
			elif guide.realms_open and guide.realm_panel.technology:
				guide.realm_panel.technology=false
			elif guide.realms_open: _camp_focus()
			else: show_routes(true)
		KEY_V:
			if guide.routes_open and not guide.realms_open and not guide.port_open: _camp_focus()
			else: show_routes()
		KEY_Y:
			if has_camp(): follow_party()
		KEY_B: _camp_focus()
		KEY_J: _visit_plot()
		KEY_U: _visit_house()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
			if guide.port_open: open_port(code-KEY_1)
			elif guide.realms_open:
				guide.realm_panel.select(guide,code-KEY_1)
			elif guide.routes_open:
				visit_town(code-KEY_1)
			elif has_camp():
				var row:int=guide.page*6+code-KEY_1
				if row>=guide.town.living.size(): return
				guide.clear()
				guide.opened=false
				guide.camp_open=true
				follow=population+guide.town.living[row].id
				target_zoom=7.5
				camp_view=false
		KEY_F4,KEY_F2,KEY_F,KEY_P,KEY_X,KEY_G,KEY_L,KEY_O,KEY_PAGEUP,KEY_PAGEDOWN:
			if guide.realms_open and code in [KEY_PAGEUP,KEY_PAGEDOWN]:
				guide.realm_panel.scroll(guide,1 if code==KEY_PAGEDOWN else -1)
				return
			guide.action(code)
			if code==KEY_P: follow=-1
		KEY_F1: help=!help
		KEY_F3: stats=!stats
		KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_SPACE: paused=!paused
		KEY_C: cycling=!cycling
		KEY_N: hour=PI if cos(hour)>0. else 0.; _light()
		KEY_T: forest.toggle_cover()
		KEY_M:
			if map.version>1: atlas.open(sim,focus,guide.strategy_panel.layers.allies,guide.strategy_panel.selected,guide.strategy_panel.layers.enemies)
			else: guide.notify("El atlas está disponible en los mundos nuevos")
		KEY_F5:
			if saves.enabled: saves.manual()
		KEY_F12:
			if saves.enabled: saves.open_example(false,false,false,true)
		KEY_F10:
			if saves.enabled: saves.open_example(false,false,true)
		KEY_F6:
			if saves.enabled: saves.open_example(false,true)
		KEY_F7:
			if saves.enabled: saves.open_example(true)
		KEY_F8:
			if saves.enabled: saves.open_example()
		KEY_F9:
			if saves.enabled: saves.open_menu()
		KEY_R:
			var next:=Basin.Options.fresh_seed(world_seed)
			var profile:=Basin.Options.landscape(next)
			if saves.enabled: saves.new_world("Valle %d"%next,next,profile)
			else:
				world_seed=next
				options=profile
				population=options.fauna
				_generate()
		KEY_HOME: _overview()
		KEY_H: _free_camera(); guide.clear(); yaw=.37; target_zoom=23.; focus=Vector3(map.center(0.),map.water(0.)+1.,0.)
		KEY_TAB:
			if sim.living()<=0:
				guide.notify("No hay animales a la vista")
				return
			camp_view=false
			guide.clear()
			follow=0 if follow>=population else (follow+1)%population
			while sim.animals[follow].action==Walkers.ABSENT: follow=(follow+1)%population
			target_zoom=8.
		KEY_ESCAPE:
			if guide.realm_panel.territorial: close_territory()
			elif guide.routes_open: _camp_focus()
			else: guide.clear(); follow=-1

func _view(delta:float):
	var move:=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if benchmark<=0. and delta>0. and move.length_squared()>0:
		_pan(move.normalized()*get_viewport().get_visible_rect().size.y*delta*.75)
	var turn:=float(Input.is_key_pressed(KEY_E))-float(Input.is_key_pressed(KEY_Q))
	if turn!=0.:
		zoom_point=false
		yaw+=delta*1.54*turn
	if benchmark>0.:
		yaw=.37+elapsed*TAU/benchmark
		target_zoom=25.+14.*sin(elapsed*TAU/benchmark)
		if legion: target_zoom=57.
		elif benchmark_army: target_zoom=12.+3.*sin(elapsed*TAU/benchmark)
		elif benchmark_land: target_zoom=53.+24.*sin(elapsed*TAU/benchmark)
		elif benchmark_siege: target_zoom=23.+12.*sin(elapsed*TAU/benchmark)
		elif benchmark_mills: target_zoom=20.+10.*sin(elapsed*TAU/benchmark)
		elif benchmark_districts: target_zoom=22.+13.*sin(elapsed*TAU/benchmark)
		elif benchmark_river: target_zoom=12.+4.*sin(elapsed*TAU/benchmark)
		if benchmark_culture:
			guide.speed=4
			target_zoom=71.-58.*cos(elapsed*TAU/benchmark)
	_prepare_camera()
	var ease:=1.-exp(-delta*12.)
	if camp_view or follow>=0 or zoom_point: framing_world=false
	if framing_world:
		target_zoom=navigation.overview_size
		focus=focus.lerp(navigation.overview_center,ease)
		if focus.distance_squared_to(navigation.overview_center)<.000001: focus=navigation.overview_center
	target_zoom=clampf(target_zoom,WorldCamera.MIN_SIZE,navigation.max_size)
	if zoom!=target_zoom:
		zoom=lerpf(zoom,target_zoom,ease)
		if absf(zoom-target_zoom)<.0001: zoom=target_zoom
		if zoom_point: focus=navigation.at_size(zoom)
	camera.size=zoom
	if not is_equal_approx(camera.far,navigation.far_plane): camera.far=navigation.far_plane
	if _frame_camera_only and (follow>=0 or (guide.port_open and guide.harbor.tracking)):
		pass # Last published tracking target, until its next position arrives.
	elif guide.port_open and guide.harbor.tracking:
		var blend:=(posmod(sim.phase-1,Walkers.GROUPS)+_fraction())/Walkers.GROUPS
		var h:=guide.town.port
		focus=h.sample(guide.town,h.fraction(blend))+Vector3.UP*.96+Vector3(cos(yaw),0,-sin(yaw))*zoom*.295
	elif follow>=population:
		var p:=sim.town.people[follow-population]
		focus=p.previous.lerp(p.current,(posmod(sim.phase-1,Walkers.GROUPS)+_fraction())/Walkers.GROUPS)+Vector3.UP*.85
		var r:=sim.routes
		if p.service.joined>=0:
			var now:=r.towns[0].tick+(posmod(sim.phase-1,Walkers.GROUPS)+_fraction())/Walkers.GROUPS
			focus=camp.battle.location(p,now,r.campaign.BATTLE-now+r.campaign.battle_at if r.campaign.battle_at>=0 else INF)+Vector3.UP*.85
	elif follow>=0:
		focus=sim.interpolated(follow,_fraction())+Vector3.UP*.45
	elif not camp_view:
		focus=navigation.limit(focus,zoom)
	camera.rotation=Vector3(-WorldCamera.PITCH,yaw,0)
	camera.position=focus+camera.basis.z*maxf(112.,zoom+45.)

func _fraction() -> float:
	return 1. if pending_time>0. else accumulator/Walkers.SLICE

func _process(delta:float):
	_frame_camera_only=false
	if war_step.job>=0:
		if war_step.detached and not paused and not WorkerThreadPool.is_task_completed(war_step.job):
			# Godot retains the previously submitted frame's immutable state.
			# Keep free camera, billboards and water responsive during a long tick.
			_frame_camera_only=true
			presentation_frames+=1
			_pending_wall+=delta
			_deferred_camera_time+=delta
			_view(delta)
			var advance:=minf(1.,_deferred_camera_time/maxf(.016,_frame_span))
			camp.crowd.interpolate(lerpf(_last_blend,1.,advance))
			RenderingServer.global_shader_parameter_set("world_clock",_committed_clock+minf(minf(_scheduled_seconds,Walkers.STEP*3.),_deferred_camera_time*last_rate))
			return
		finish_world_step()
	var camera_delta:=delta
	delta+=_pending_wall
	_pending_wall=0.
	_deferred_camera_time=0.
	if warmup_start:
		if warmup_draws>0:
			if startup_trace: startup_trace.begin("warmup",sim.tick)
			_sync_visuals(0.)
			return
		warmup_ms=(Time.get_ticks_usec()-warmup_start)*.001
		warmup_start=0
		loading.finish()
		delta=0.
	if startup_trace: startup_trace.begin("play",sim.tick)
	if scale_run and scale_run.frame(self): return
	if atlas.visible:
		soundscape.update(self,delta,true)
		atlas.pump()
		if saves.enabled: saves.pump()
		return
	if saves.enabled:
		if saves.menu.visible:
			soundscape.update(self,delta,true)
			return
		if saves.skip_frame:
			delta=0.
			saves.skip_frame=false
	var defer_tick:=_wave_budget()
	sim_us=worker_us
	worker_us=0
	if legion: legion.peak_queue=maxf(legion.peak_queue,pending_time*1000.)
	var due:=_clock(delta)
	if defer_tick:
		pending_time=minf(due,MAX_CARRY)
	elif not paused and (not benchmark_army or elapsed>=2.):
		var revision:=guide.town.revision if has_camp() else 0
		var towns_before:=sim.routes.towns.size()
		var consumed:=0.
		if (sim.routes.strategy.deployed.size()>=160 or camp.last_population.y>=512) and is_processing() and DisplayServer.get_name()!="headless":
			queued+=due
		else:
			accumulator+=due+queued
			queued=0.
		var start_tick:=sim.tick
		while accumulator>=Walkers.SLICE:
			# Yield before another village update, never inside one. Carry the
			# exact remainder, and force catch-up if the queue starts growing.
			if sim.phase==0 and sim_us>=SIM_BUDGET_US and (accumulator<=MAX_CARRY or sim.tick-start_tick>=2 or war_step.wave) and sim.tick>start_tick:
				pending_time=minf(accumulator,MAX_CARRY)
				accumulator=0.
				break
			var start:=Time.get_ticks_usec()
			sim.advance_slice()
			var cost:=Time.get_ticks_usec()-start
			sim_us+=cost
			if benchmark>0. and elapsed>=2.: tick_samples.append(cost*.001)
			accumulator-=Walkers.SLICE
			consumed+=Walkers.SLICE
		if camp_view and guide.routes_open and not guide.port_open and not guide.realm_panel.districts and not guide.realm_panel.culture and not guide.realm_panel.territorial and towns_before<sim.routes.towns.size(): _frame_routes()
		elif camp_view and not guide.routes_open and has_camp() and revision!=guide.town.revision and guide.field_id<0 and guide.hut_id<0 and follow<0:
			_frame_village()
		if consumed>0.: _elapsed_world(consumed)
	var before_view:=Time.get_ticks_usec() if scale_run else 0
	_camera_dt=camera_delta
	_sync_visuals(delta)
	_camera_dt=-1.
	soundscape.update(self,delta)
	var before_save:=Time.get_ticks_usec() if scale_run else 0
	if saves.enabled: saves.update(delta)
	if scale_run: scale_run.record(self,before_view,before_save)

var _camera_dt:=-1.
var paused_camps:Array=[]
var paused_view:Array=[]
var only_losses:=false
var _cull_camera:=Transform3D.IDENTITY

# Between simulation ticks only the wave may have changed the population.
func _reuse_camps(blend:float) -> bool:
	only_losses=false
	if not sim.town or not camp.crowd.enabled or (not paused and not war_step.wave):
		paused_camps.clear()
		paused_view.clear()
		return false
	var n:=sim.routes
	# Visibility already includes a six-unit border. Stay inside its inner
	# half on a pan, retaining the safety margin for sprites and shadows.
	var frame:=camera.transform
	if paused and not paused_camps.is_empty() and not war_step.wave and n.strategy.deployed.is_empty() and n.mode!=n.WAR and frame.basis==_cull_camera.basis and frame.origin.distance_squared_to(_cull_camera.origin)<=9.:
		frame=_cull_camera
	var view:=[sim.get_instance_id(),sim.tick,blend,frame,camera.size,get_viewport().size,sim.town.people.size(),map.edits.revision,
		sim.weather.strikes,n.strategy.fronts.size(),n.strategy.deployed.size(),n.mode]
	var state:=[view,n.roster_revision,n.realms.revision,n.heraldry.revision]
	for t in n.towns:
		state.append(Vector3i(t.damage.revision,t.living.size(),t.revision))
	if state==paused_camps: return true
	# An invalidation rebuilds at the actual camera, never at the old centre.
	_cull_camera=camera.transform
	view[3]=_cull_camera
	only_losses=view==paused_view and n.total()<camp.last_population.y and n.strategy.fronts.is_empty() and n.mode!=n.WAR
	paused_view=view
	paused_camps=state
	return false

var _uniform_revision:=-1
var _ruler_revision:=-1

func _liveries():
	var n:=sim.routes
	n.heraldry.sync(n)
	if _uniform_revision==n.heraldry.revision and _ruler_revision==n.realms.revision: return
	_uniform_revision=n.heraldry.revision
	_ruler_revision=n.realms.revision
	var ink:=n.heraldry.colors
	var prior:=camp.art.colors
	for i in mini(ink.size(),n.towns.size()): n.towns[i].culture.livery=ink[i]
	if prior==ink: return
	# Only army poses carry dye. Leave the ordinary civilian atlas intact.
	camp.art.reflag(ink)
	camp.crowd.reflag()
	for local in camps:
		if not local.town: continue
		var town:=local.town
		var work=town.crossing.seaway
		var refresh:=town.number>=prior.size() or prior[town.number]!=town.culture.livery
		if work and work.peer>=0 and work.peer<n.towns.size():
			refresh=refresh or work.peer>=prior.size() or prior[work.peer]!=n.towns[work.peer].culture.livery
		if refresh:
			local.last_tick=-1
			if work: local.bridge_revision=-1
	paused_camps.clear()
	paused_view.clear()

func _sync_visuals(delta:float):
	_liveries()
	if sim.town and not camp.town:
		camp.attach_town(sim.town)
		if not guide.town: guide.select_town(0)
		political_view.bind(self)
	power_view.sync(self,delta)
	RenderingServer.global_shader_parameter_set("world_clock",visual_time)
	if follow>=population and not sim.town.people[follow-population].alive:
		var p:=sim.town.people[follow-population]
		var fallen:=p.id in sim.routes.towns[p.village].tech.fallen
		guide.notify(p.first_name+(" cayó en batalla" if fallen else " ha fallecido"))
		follow=-1
	if follow>=0 and follow<population and sim.animals[follow].action==Walkers.ABSENT:
		guide.notify("La presa ha sido capturada")
		follow=-1
	_view(delta if _camera_dt<0. else _camera_dt)
	var previous_revision:=map.edits.revision
	editor.sync(self,delta)
	# Painting already advances the flood by one budget. Don't process a
	# second front and invalidate the same paths twice in a single frame.
	if previous_revision==map.edits.revision: map.edits.settle(sim)
	if guide.town and guide.town.number>=sim.routes.towns.size() and sim.town:
		guide.select_town(0)
	if guide.town and guide.town.settled() and guide.town.living.is_empty():
		if guide.release_village(): camp_view=false
	terrain.sync_edits(forest)
	weather_view.sync(self,delta)
	guide.strategy_panel.update(guide,delta)
	guide.tags.update(guide,delta)
	political_view.sync(guide,delta)
	forest.set_zoom(zoom)
	terrain.set_zoom(zoom)
	var distant:=zoom>68.
	if sun.shadow_enabled!=(shadows_enabled and not distant):
		sun.shadow_enabled=shadows_enabled and not distant
	if env.ssao_enabled!=(occlusion_enabled and not distant):
		env.ssao_enabled=occlusion_enabled and not distant
	for local in camps:
		local.screen_camera=camera
		local.set_far(distant)
	for key in sim.eco.stone_changes: terrain.draw_stones(key)
	sim.eco.stone_changes.clear()
	forest.sync_plants()
	firelight.sync(self)
	var blend:=(posmod(sim.phase-1,Walkers.GROUPS)+_fraction())/Walkers.GROUPS
	var sample_start:=Time.get_ticks_usec() if benchmark_army and elapsed>=2. else 0
	# A saturated queue used to display the endpoint for the entire tick.
	# Publish the start of the new segment and let the shader cover it
	# while the worker is busy. The simulation and selection keep both ends.
	if not paused and war_step.detached and queued>=Walkers.STEP and _frame_span>.025 and sim.phase==0 and not camp.far and sim.routes.strategy.deployed.is_empty() and sim.routes.mode!=sim.routes.WAR:
		blend=0.
	_last_blend=blend
	_committed_clock=visual_time
	camp.crowd.interpolate(blend)
	var reuse:=_reuse_camps(blend)
	if not reuse:
		camp.battle.formation.begin(camp,sim.routes)
		camp.sync(blend,camera.basis.x,sim.routes.campaign.defenders,only_losses)
		_add_camps()
		for i in range(1,camps.size()): camps[i].sync(blend,camera.basis.x,sim.routes.campaign.defenders,only_losses)
		if camp.crowd.enabled and not only_losses: camp.crowd.finish()
	firelight.victims(self,blend,_fraction())
	var upload:=false
	for local in camps:
		local.gates(sim.routes,blend)
		if local.paths_dirty:
			upload=true
			local.paths_dirty=false
	if upload: camp.path_tex.update(camp.paths)
	if distant and (zoom<115. or target_zoom<=68.):
		var deadline:=Time.get_ticks_usec()+1500
		for local in camps:
			local.prepare_detail(deadline)
			if Time.get_ticks_usec()>=deadline: break
	var sample_combat:=Time.get_ticks_usec() if sample_start else 0
	if not reuse: camp.battle.sync(camp,sim.routes,camera.basis.x,blend,not paused,focus,zoom*1.35)
	if sample_start:
		animation_us+=Time.get_ticks_usec()-sample_combat
		models_us+=sample_combat-sample_start
	if guide.hut_id>=0:
		forest.track(0,guide.town.huts[guide.hut_id].base+Vector3.UP*1.05,1.34)
	elif guide.field_id>=0:
		forest.track(0,guide.town.fields[guide.field_id].base+Vector3.UP*.32,1.31)
	elif guide.realm_panel.districts and guide.realms_open and camp_view:
		forest.track(0,focus-Vector3(cos(yaw),0.,-sin(yaw))*target_zoom*.295,2.1)
	else: forest.track(follow,focus)
	camp.material.set_shader_parameter("tracked",focus if follow>=0 else Vector3(0,-100,0))
	forest.update_fauna(sim,_fraction(),camera.basis.x)
	guide.update_view(delta,follow,_fraction())
	toolbar.refresh(paused,guide.speed)
	hud.visible=toolbar.opened<0 or ((help or stats) and not toolbar.audio_panel.opened)
	hud.position.y=toolbar.panel.end.y+30. if toolbar.opened>=0 else 40.
	var lines:=PackedStringArray()
	if paused: lines.append("En pausa")
	if hint>0. and not help and not stats and capture.is_empty() and benchmark<=0.:
		hint-=delta
		lines.append("Arrastra con el izquierdo para mover, gira con el derecho y acerca con la rueda.")
		hud.modulate.a=clampf(hint,0.,1.)
	else:
		hint=0.
		hud.modulate.a=1.
	if help:
		lines.append("WASD · mover    Q/E · girar    Rueda · zoom    H · volver\nClic · inspeccionar    Arrastrar · mover    Tab · seguir    Esc · soltar    T · despejar copas\nC · ciclo solar    N · día/noche    Espacio · pausa\nR · nuevo mundo    F1 · ayuda    F3 · rendimiento    F11 · pantalla completa")
		lines.append("F2 · ecosistema    P · sembrar    F · recoger    X · talar o extraer\nG · velocidad de ×1 a ×5    Reinos · territorios y fronteras")
		lines.append("B · aldea    J · cultivos    U · viviendas    F4 · grupo\nL · familias    O · oficios    Re Pág / Av Pág · lista    1–6 · seguir")
		lines.append("V · aldeas y rutas    1–4 · visitar    Y · seguir viaje    F8 · copiar ejemplo\nK · reinos    M · atlas    F5 · guardar    F7 · ejemplo de reinos    F9 · partidas")
		lines.append("I · tecnología    Z · cultura    F12 · culturas    0 · río    9 · navegación")
		lines.append("Godot Engine   godotengine.org/license")
	if stats:
		lines.append("%d FPS   %d animales   %d árboles   Semilla %d\nSim. %.2f ms   Cola %.0f ms   %d lotes   %.0f MiB de vídeo (motor)"%[Engine.get_frames_per_second(),sim.living(),forest.tree_count,world_seed,sim_us*.001,pending_time*1000.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.])
	hud.text="\n".join(lines)
	if warmup_start: return
	if not capture.is_empty():
		capture_frame+=1
		if capture_frame==35:
			await RenderingServer.frame_post_draw
			var err:=get_viewport().get_texture().get_image().save_png(capture)
			print("Captura ",capture," ",error_string(err))
			_finish_sample()
			return
	if benchmark>0.: _measure()

# The audio thread releases stopped streams on its next mix. Let it drain
# after a scripted capture or benchmark before tearing down the buses.
func _finish_sample():
	set_process(false)
	if soundscape.available:
		soundscape.reset()
		await get_tree().create_timer(.25).timeout
	get_tree().quit()

# The camera uses the same battlefield as the tactical simulation.
func _arena() -> Vector3:
	return sim.routes.campaign.Combat.arena(sim.routes.towns[sim.routes.dest])

func _duration(frames:PackedFloat32Array) -> float:
	var total:=0.
	for ms in frames: total+=ms
	return total

func _measure():
	var now:=Time.get_ticks_usec()
	if last_usec>0:
		var ms:=(now-last_usec)*.001
		peak_from_play_ms=maxf(peak_from_play_ms,ms)
		elapsed+=ms*.001
		if elapsed>2.:
			timings.append(ms)
			if legion: legion.sample(sim,sim_us,now)
		if benchmark_army and elapsed>2. and not camp.battle.fighters.is_empty():
			arrow_peak=maxi(arrow_peak,camp.battle.arrows.size()+camp.battle.stones.size())
			effects_peak=maxi(effects_peak,camp.battle.particles+camp.battle.hits.size()+camp.battle.dust.size()+camp.battle.sparks.size())
			battle_frames.append(ms)
			formation_peak=maxi(formation_peak,camp.battle.fighters.size())
			if not camp.battle.arrows.is_empty(): missile_frames+=1
	last_usec=now
	if elapsed>=benchmark+2.:
		timings.sort()
		var total:=0.
		var slow:=0
		for ms in timings:
			total+=ms
			if ms>1000./60.: slow+=1
		var n:=timings.size()
		tick_samples.sort()
		var report:={
			"births":sim.eco.born,"deaths":sim.eco.deaths,"meals":sim.eco.eaten,
			"routes":sim.nav.routes,"failed":sim.nav.failures,"replans":sim.replans,
			"seed":world_seed,"population":population,"trees":forest.tree_count,
			"frames":n,"seconds":total*.001,"fps":n*1000./total,
			"p95_ms":timings[int(n*.95)],"p99_ms":timings[int(n*.99)],
			"max_ms":timings[-1],"over_16_67":slow,
			"slice_p95_ms":tick_samples[int(tick_samples.size()*.95)] if tick_samples.size()>0 else null,
			"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
			"warmup_ms":warmup_ms,"peak_from_play_ms":peak_from_play_ms,
			"generation_ms":build_ms,"gpu":RenderingServer.get_video_adapter_name(),
			"viewport":str(get_viewport().get_visible_rect().size)
		}
		report["people"]=sim.routes.total()
		report["map_size"]=map.extent*2
		report["towns"]=sim.routes.towns.size()
		if has_camp():
			report["trades"]=sim.routes.swaps
			report["migrants"]=sim.routes.migrants
			report["roads"]=sim.routes.links.size()
			report["speed"]=guide.speed
			if benchmark_land:
				report["territories"]=guide.show_land
				report["frontiers"]=guide.show_boundaries
				report["land_m2"]=sim.routes.territory.sizes
				report["capitals"]=sim.routes.territory.crowns
				report["updated_cells"]=sim.routes.territory.updates
			if benchmark_army:
				battle_frames.sort()
				report["combatants"]=formation_peak
				report["projectiles_peak"]=arrow_peak
				report["effects_peak"]=effects_peak
				report["navigation_ms"]=sim.nav.search_us*.001
				report["strategy_ms"]=sim.routes.strategy.timings.x*.001
				report["fronts_ms"]=sim.routes.strategy.timings.y*.001
				report["animation_ms_frame"]=animation_us*.001/n
				report["village_render_prep_ms_frame"]=models_us*.001/n
				report["active_wars"]=sim.routes.strategy.wars.size()
				var soldiers:=0
				for t in sim.routes.towns:
					for p in t.living:
						if p.service.unit: soldiers+=1
				report["soldiers"]=soldiers
				report["living_animals"]=sim.living()
				report["arrow_frames"]=missile_frames
				report["combat_frames"]=battle_frames.size()
				report["combat_fps"]=battle_frames.size()*1000./maxf(1.,_duration(battle_frames))
				report["combat_p99"]=battle_frames[int(.99*battle_frames.size())] if not battle_frames.is_empty() else 0.
				report["sound_events"]=camp.battle.sound.emitted
				report["result"]=sim.routes.campaign.last_result
			report["tick"]=sim.tick
			report["campaigns"]=sim.routes.campaign.wars
			report["conquests"]=sim.routes.campaign.conquests
			report["revolts"]=sim.routes.campaign.revolts
			report["realms_open"]=guide.realms_open
			report["port_open"]=guide.port_open
			report["districts_open"]=guide.realm_panel.districts
			report["fort_open"]=guide.realm_panel.forts
			report["paved_cells"]=sim.nav.paved.size()
			report["mill_open"]=guide.realm_panel.milling
			for t in sim.routes.towns:
				report["gates"]=report.get("gates",0)+t.works.gates.size()
				report["sieges"]=report.get("sieges",0)+t.works.sieges
				report["mills"]=report.get("mills",0)+int(t.mill.completed>0)
				report["grain_ground"]=report.get("grain_ground",0)+t.mill.ground
				report["bread_baked"]=report.get("bread_baked",0)+t.mill.baked
				report["bread_eaten"]=report.get("bread_eaten",0)+t.mill.eaten
				report["wells"]=report.get("wells",0)+t.wards.wells.size()
				report["towers"]=report.get("towers",0)+t.wards.towers.size()
				report["bows"]=report.get("bows",0)+t.tech.total(2)
				report["swords"]=report.get("swords",0)+t.tech.total(3)
				report["drills"]=report.get("drills",0)+t.wards.drills
				report["boats"]=report.get("boats",0)+int(t.port.built==t.port.LABOR)
				report["fish_caught"]=report.get("fish_caught",0)+t.port.caught
				report["fish_eaten"]=report.get("fish_eaten",0)+t.port.eaten
				report["river_trades"]=report.get("river_trades",0)+t.port.sales
				report["river_colonies"]=report.get("river_colonies",0)+t.port.colonies
				report["battle_deaths"]=report.get("battle_deaths",0)+t.tech.fallen.size()
				report["spears"]=report.get("spears",0)+t.tech.total(0)
				report["armor"]=report.get("armor",0)+t.tech.total(1)
				report["births_human"]=report.get("births_human",0)+t.family.births
				report["deaths_human"]=report.get("deaths_human",0)+t.family.deaths
				report["huts"]=report.get("huts",0)+t.completed
				report["human_meals"]=report.get("human_meals",0)+t.meals
				report["fields"]=report.get("fields",0)+t.fields.size()
				report["lessons"]=report.get("lessons",0)+t.trades.lessons
				report["tools"]=report.get("tools",0)+t.trades.tools.size()
				report["successions"]=report.get("successions",0)+t.trades.successions
				report["harvested"]=report.get("harvested",0)+t.harvested
				report["grain_meals"]=report.get("grain_meals",0)+t.grain_meals
		report["valley_audio"]=soundscape.available
		report["valley_audio_events"]=soundscape.emitted
		report["valley_audio_clips"]=soundscape.played
		report["valley_audio_peak"]=soundscape.peak_voices
		report["valley_audio_surveys"]=soundscape.surveys
		report["valley_audio_ms_frame"]=soundscape.cost_us*.001/maxi(1,soundscape.frames)
		if legion: report.merge(legion.report(sim,now))
		print("BENCH ",JSON.stringify(report))
		var file:=FileAccess.open("user://bench-%d.json"%population,FileAccess.WRITE)
		if file: file.store_string(JSON.stringify(report,"  "))
		benchmark=0.
		_finish_sample()
