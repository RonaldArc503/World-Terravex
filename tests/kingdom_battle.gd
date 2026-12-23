extends Node

# Standalone Node for both release exports. Pass -- <folder> 4000 <label> 15.
# Never start the save session. The example is opened read-only and all
# synthetic residents, equipment and fronts live only in this process.
const Scene=preload("res://main.gd")
const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const Legion=preload("res://simulation/legion_benchmark.gd")
const EACH:=4000
const TROOPS:=1000

class Probe extends Scene:
	var views:=0
	var cpu:=0
	var visual:=0
	var wait:=0
	func _process(dt:float):
		var start:=Time.get_ticks_usec()
		visual=0
		wait=0
		super(dt)
		cpu=Time.get_ticks_usec()-start
	func _sync_visuals(dt:float):
		var start:=Time.get_ticks_usec()
		super(dt)
		views+=1
		visual=Time.get_ticks_usec()-start
	func _post_draw():
		var running:=war_step.job>=0
		var start:=Time.get_ticks_usec()
		super()
		if running: wait+=Time.get_ticks_usec()-start

var game:Probe
var fixture:=Legion.new()
var crowns:Array[int]=[]
var failed:=false

func _ready():
	call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		push_error(message)
		failed=true

func populate(sim:State.Sim,front:Dictionary) -> bool:
	var net:=sim.routes
	fixture.deploy(net,TROOPS)
	for id:int in [front.origin,front.dest]:
		net.changed(id)
		crowns.append(net.realms.crown_of(id))
	if crowns[0]==crowns[1]: return false
	# Count the deployed troops and all subordinate villages before filling
	# each crown. Never add 4000 civilians on top of the soldiers.
	for id in crowns:
		var t:=net.towns[id]
		var missing:int=EACH-net.census(id).total
		if missing<0 or missing>net.growth_room(id): return false
		var cells:Array[Vector2i]=[]
		var region:=t.nav.regions[t.nav.index(t.site.store)]
		for dy in range(-19,20):
			for dx in range(-19,20):
				var c:=t.site.store+Vector2i(dx,dy)
				if t.nav.walkable(c) and t.nav.regions[t.nav.index(c)]==region and not t.nav.has_deck(c):
					cells.append(c)
		if cells.is_empty(): return false
		for i in missing:
			var p=t.family._newcomer(t,i%2==0,20+i%30,0)
			t.family.arrivals+=1
			t.nav.occupied[t.nav.index(p.cell)]-=1
			p.cell=cells[(i*107+45)%cells.size()]
			p.current=t.point(p.cell)
			p.previous=p.current
			p.remaining=i%34
			t.nav.occupied[t.nav.index(p.cell)]+=1
		t.family.house(t)
		net.changed(id)
	return net.census(crowns[0]).total==EACH and net.census(crowns[1]).total==EACH

func snapshot(sim:State.Sim,war:Dictionary) -> Dictionary:
	# Caller joins the worker before reading any live simulation object.
	var net:=sim.routes
	var losses:=0
	for n:int in war.losses.values(): losses+=n
	var dead:=0
	var hurt:=0
	for id in fixture.totals:
		var p:=sim.town.people[id]
		if not p.alive or p.service.health<=0: dead+=1
		elif p.service.health<100: hurt+=1
	var natives=net.strategy.get("native_contingents")
	var surveys=sim.nav.get("native_surveys")
	return {"tick":sim.tick,"phase":sim.phase,"world_total":net.total(),
		"native_surveys":int(surveys) if surveys!=null else 0,
		"census":[net.census(crowns[0]).total,net.census(crowns[1]).total],
		"deployed":net.strategy.deployed.size(),"native_contingents":int(natives) if natives!=null else 0,
		"native_counter_available":natives!=null,"dead_reinforcements":dead,"injured_reinforcements":hurt,
		"military_losses":losses,"civilian_losses":war.civil,"balanced":net.balanced()}

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<3 or int(args[1])!=EACH:
		push_error("Se espera -- carpeta 4000 etiqueta 15")
		get_tree().quit(2)
		return
	var folder:=args[0]
	var label:=args[2]
	var seconds:=float(args[3]) if args.size()>3 and args[3].is_valid_float() else 15.
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:
		push_error("No se pudo preparar la carpeta de medición")
		get_tree().quit(2)
		return
	var data:=Store._read("res://examples/estrategia.sav",true)
	if not data.has("snapshot"):
		push_error("Falta el ejemplo de estrategia")
		get_tree().quit(2)
		return
	var sim:=State.restore(data.snapshot.world)
	if not sim or sim.routes.strategy.fronts.is_empty():
		push_error("El ejemplo no tiene un frente activo")
		get_tree().quit(2)
		return
	var front:Dictionary=sim.routes.strategy.fronts[0]
	var war:Dictionary=sim.routes.strategy.wars[front.war]
	if not populate(sim,front):
		push_error("No se alcanzaron 4000 habitantes por corona tras el despliegue")
		get_tree().quit(2)
		return
	var initial:=snapshot(sim,war)
	check(initial.balanced,"Balance inicial")
	var viewport:=get_tree().root
	viewport.set_disable_input(true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=60
	game=Probe.new()
	game.options.size=144
	add_child(game)
	game.set_process(false)
	game.paused=true
	game.saves.enabled=false
	for i in 5:
		game._process(.016)
		await RenderingServer.frame_post_draw
	game._generate(sim,State.capture_view(game))
	game._free_camera()
	game.guide.clear()
	game.guide.select_town(front.dest)
	game.guide.camp_open=false
	game.guide.opened=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.hint=0.
	game.hour=.36
	game.cycling=false
	game._light()
	game.yaw=.34
	game.focus=Legion.Combat.arena(sim.routes.towns[front.dest])+Vector3.UP
	game.zoom=51.
	game.target_zoom=51.
	game.paused=true
	game.guide.speed=5
	game.shadows_enabled=true
	game.occlusion_enabled=true
	print("BATALLA ",label," · coronas ",crowns," · destino ",front.dest," · ",initial," · resolución ",viewport.size)
	for i in 24:
		game._process(.016)
		await RenderingServer.frame_post_draw
	var formation_peak:int=game.camp.battle.formation.count
	if "image" in args:
		viewport.get_texture().get_image().save_png(folder.path_join(label+".png"))
	# Warm graphics and the real CPU worker, then join once at each boundary.
	game.paused=false
	game.set_process(true)
	var warmup:=Time.get_ticks_usec()
	while Time.get_ticks_usec()-warmup<1000000:
		await RenderingServer.frame_post_draw
	game.finish_world_step()
	var before:=snapshot(sim,war)
	var clock:=game.visual_time
	var views:=game.views
	var rows:=PackedStringArray(["case,frame,wall_us,cpu_us,view_us,post_us,world_s,views,zoom,civilians,queue_s,draws,formation"])
	var samples:=PackedFloat64Array()
	var start:=Time.get_ticks_usec()
	var last:=start
	while last-start<seconds*1000000. or samples.size()<2:
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		var visible:int=game.camp.battle.formation.count
		formation_peak=maxi(formation_peak,visible)
		samples.append((now-last)*.001)
		rows.append("batalla5,%d,%d,%d,%d,%d,%.5f,%d,%.3f,%d,%.4f,%d,%d"%[
			samples.size(),now-last,game.cpu,game.visual,game.wait,game.visual_time-clock,
			game.views-views,game.zoom,game.camp.crowd.centers.size(),game.pending_time,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),visible])
		last=now
	game.set_process(false)
	var elapsed:=(last-start)*.000001
	var published:=game.visual_time-clock
	game.finish_world_step()
	var drained:=(Time.get_ticks_usec()-last)*.000001
	var final:=snapshot(sim,war)
	var steps:int=(final.tick-before.tick)*State.Sim.GROUPS+posmod(final.phase-1,State.Sim.GROUPS)-posmod(before.phase-1,State.Sim.GROUPS)
	check(absf(game.visual_time-clock-steps*State.Sim.SLICE)<.001,"Reloj de simulación")
	check(published>0. and game.guide.speed==5,"Simulación a velocidad seleccionada ×5")
	check(final.balanced,"Balance final")
	check(formation_peak>0,"Contingentes dibujados")
	check(final.census[0]<=EACH and final.census[1]<=EACH,"Límite de población por corona")
	var planned:int=final.native_contingents-before.native_contingents
	if final.native_counter_available: check(planned>0,"Planificación nativa del combate")
	samples.sort()
	var result:={"label":label,"crowns":crowns,"reinforcements":TROOPS,"requested_speed":5,
		"frames":samples.size(),"wall_s":elapsed,"fps":samples.size()/elapsed,"world_s":published,
		"rate":published/elapsed,"views_per_s":(game.views-views)/elapsed,"formation_peak":formation_peak,
		"p95_ms":samples[ceili(samples.size()*.95)-1],"p99_ms":samples[ceili(samples.size()*.99)-1],
		"max_ms":samples[-1],"drain_s":drained,"world_s_after_drain":game.visual_time-clock,
		"native_planned_rows":planned,"military_losses":final.military_losses-before.military_losses,
		"civilian_losses":final.civilian_losses-before.civilian_losses,
		"initial":initial,"after_warmup":before,"after_drain":final,"failed":failed}
	var csv:=FileAccess.open(folder.path_join(label+".csv"),FileAccess.WRITE)
	var report:=FileAccess.open(folder.path_join(label+".json"),FileAccess.WRITE)
	if csv and report:
		csv.store_line("\n".join(rows))
		csv.close()
		report.store_line(JSON.stringify(result,"  "))
		report.close()
	else:
		check(false,"No se pudieron escribir los resultados")
	print("FIN BATALLA ",JSON.stringify(result))
	if game.soundscape.available:
		game.soundscape.reset()
		await get_tree().create_timer(.25).timeout
	get_tree().quit(int(failed))
