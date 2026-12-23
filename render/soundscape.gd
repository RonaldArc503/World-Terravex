extends Node

const Sim=preload("res://simulation/walkers.gd")
const Events=preload("res://simulation/sound_events.gd")
const AmbientMusic=preload("res://render/ambient_music.gd")
const BUSES:=["Valle","Ambiente","Oficios","Fauna","Combate","Música","Interfaz"]
const DEFAULTS:=[85,85,82,72,85,60,55]
const SETTINGS:="user://sonido.cfg"
const BEDS:=["amanecer","corriente","noche","ribera","incendio","fogata","cascada","viento","lluvia","aguacero"]
const HITS:=[["hacha1","hacha2","hacha3","hacha4","hacha5","hacha6","hacha7","hacha8","astilla1","astilla2"],
	["piedra1","piedra2","piedra3"],["tabla1","tabla2"],["sierra"],["yunque"],["remate"],
	["caida"],["azada1","azada2"],["siega"]]
const WILDLIFE:=[["ulula1","ulula2","ulula3"],["claro"],["grillo1","grillo2"],["vuelo"],
	["rana1","rana2"],["alas1","alas2"],["hojas1","hojas2","hojas3","hojas4"]]
# Indexed by SoundEvents. Seconds are real time, including at speed ×5.
const WORK_GAIN:=[.54,.43,.44,.31,.32,.43,.40,.64,.30]
const WORK_GAP:=[.32,.32,.32,1.45,.66,.32,2.,.52,.72]
const FAUNA_GAIN:=[.22,.17,.20,.11,.16,.10,.29]
const THUNDER:=["trueno1","trueno2"]
const RUMBLE:=["retumbo"]
const BLADE:=["filo"]
const RABBIT:=["conejo"]
const TRACKS:=4
const EFFECTS:=6

var bank:Dictionary={}
var layers:Array[AudioStreamPlayer]=[]
var voices:Array[AudioStreamPlayer2D]=[]
var music:AudioStreamPlayer
var ambient:AmbientMusic
var power_voices:Array[AudioStreamPlayer2D]=[]
var sources:={}
var swords:AudioStreamPlayer
var sword_until:=-1.
var sword_origin:=Vector2.ZERO
var click:AudioStreamPlayer
var levels:=DEFAULTS.duplicate()
var muted:=false
var available:=false
var rng:=RandomNumberGenerator.new()
var wanted:Dictionary={}
var cooldown:Dictionary={}
var played:Dictionary={}
var recent:Dictionary={}
var last_strike:=0
var thunder_at:=-1.
var thunder_source:=Vector2.ZERO
var clock:=0.
var elapsed:=1.
var fight:=false
var next_score:=0.
var cursor:=0
var quiet:=false
var center:=Vector2.ZERO
var right:=Vector2.RIGHT
var reach:=0.
var detail:=0.
var bus_names:Array[StringName]=[]
var emitted:=0
var surveys:=0
var cost_us:=0
var peak_voices:=0
var next_call:=0.
var fading:=true
var fade_time:=0.
var frames:=0

func setup(disabled:bool):
	if disabled or DisplayServer.get_name()=="headless": return
	rng.randomize()
	# Resolve every stream before the first frame, never in a combat callback.
	for key in BEDS+["guerra","espadas"]+AmbientMusic.SONGS:
		var stream:=load("res://audio/"+key+".ogg") as AudioStreamOggVorbis
		if not stream: return
		stream.loop=key in BEDS or key=="espadas"
		bank[key]=stream
	for group in HITS+WILDLIFE+[THUNDER,RUMBLE,BLADE,RABBIT,["descenso","detonacion"]]:
		for key in group:
			var clip:=load("res://audio/"+key+".wav") as AudioStreamWAV
			if not clip: return
			bank[key]=clip
	for i in BUSES.size():
		var id:=AudioServer.bus_count
		var label:=StringName("Cuenca_"+str(get_instance_id())+"_"+BUSES[i])
		AudioServer.add_bus()
		AudioServer.set_bus_name(id,label)
		AudioServer.set_bus_send(id,&"Master" if i==0 else bus_names[0])
		bus_names.append(label)
	var limiter:=AudioEffectLimiter.new()
	limiter.ceiling_db=-1.
	AudioServer.add_bus_effect(bus(0),limiter)
	for i in TRACKS:
		var bed:=AudioStreamPlayer.new()
		bed.bus=bus_names[1]
		add_child(bed)
		layers.append(bed)
	for i in EFFECTS:
		var fx:=AudioStreamPlayer2D.new()
		fx.max_distance=100000.
		add_child(fx)
		voices.append(fx)
	for i in 12:
		var power:=AudioStreamPlayer2D.new()
		power.max_distance=100000.
		power.bus=bus_names[4]
		add_child(power)
		power_voices.append(power)
	music=AudioStreamPlayer.new()
	music.stream=bank.guerra
	music.bus=bus_names[5]
	add_child(music)
	ambient=AmbientMusic.new()
	ambient.bus=bus_names[5]
	add_child(ambient)
	swords=AudioStreamPlayer.new()
	swords.stream=bank.espadas
	swords.bus=bus_names[4]
	add_child(swords)
	click=AudioStreamPlayer.new()
	click.stream=bank.tabla1
	click.bus=bus_names[6]
	click.volume_db=-22.
	click.pitch_scale=1.6
	add_child(click)
	available=true
	read_settings()

func bus(i:int) -> int:
	return AudioServer.get_bus_index(bus_names[i])

func _exit_tree():
	for i in range(bus_names.size()-1,-1,-1):
		var idx:=bus(i)
		if idx>0: AudioServer.remove_bus(idx)

func read_settings():
	var cfg:=ConfigFile.new()
	if FileAccess.file_exists(SETTINGS) and cfg.load(SETTINGS)==OK:
		for i in BUSES.size():
			var val=cfg.get_value("mix",BUSES[i],DEFAULTS[i])
			if val is int: levels[i]=clampi(val,0,100)
		muted=cfg.get_value("mix","silencio",false)==true
	apply_levels()

func save_settings():
	if not available: return
	var cfg:=ConfigFile.new()
	for i in BUSES.size(): cfg.set_value("mix",BUSES[i],levels[i])
	cfg.set_value("mix","silencio",muted)
	if cfg.save(SETTINGS)!=OK: push_warning("No se pudo guardar el volumen local")

func apply_levels():
	if not available: return
	fading=true
	elapsed=1.
	for i in BUSES.size():
		AudioServer.set_bus_volume_db(bus(i),linear_to_db(maxf(.001,levels[i]*.01)))
		AudioServer.set_bus_mute(bus(i),levels[i]==0 or (i==0 and muted))

func ui():
	if available and not click.playing: click.play()

func reset():
	if not available: return
	for player in layers:
		player.stop()
		player.stream=null
	for player in voices+power_voices: player.stop()
	sources.clear()
	click.stop()
	music.stop()
	ambient.restart()
	swords.stop()
	sword_until=-1.
	fight=false
	next_score=0.
	last_strike=0
	thunder_at=-1.
	clock=0.
	elapsed=1.
	cursor=0
	surveys=0
	cost_us=0
	peak_voices=0
	emitted=0
	next_call=1.5
	fading=true
	fade_time=0.
	frames=0
	cooldown.clear()
	recent.clear()
	played.clear()
	wanted.clear()

func _variant(group:Array) -> String:
	var k:=rng.randi_range(0,group.size()-1)
	if group.size()>1 and recent.get(group[0],-1)==k: k=(k+1)%group.size()
	recent[group[0]]=k
	return group[k]

func _cue(group:Array,at:Vector2,gain:float,channel:int,delay:float,radius:float=reach) -> bool:
	if muted or not levels[0] or not levels[channel] or radius<=0. or cooldown.get(group[0],0.)>clock: return false
	var diff:=at-center
	var weight:=1.-smoothstep(radius*.14,radius,diff.length())
	if weight*gain<.008: return false
	for fx in voices:
		if fx.playing: continue
		var key:=_variant(group)
		var screen:=get_viewport().get_visible_rect().size
		var pan:=clampf(diff.dot(right)/radius,-.9,.9)
		fx.position=screen*Vector2(.5+.48*pan,.5)
		fx.bus=bus_names[channel]
		fx.stream=bank[key]
		fx.volume_linear=weight*gain
		fx.pitch_scale=rng.randf_range(.965,1.035)
		fx.play()
		cooldown[group[0]]=clock+delay
		played[key]=played.get(key,0)+1
		emitted+=1
		return true
	return false

# Independent channels keep the tail of the preceding explosion alive.
# Phase comes from the same clock as the flight, including a loaded drop.
func power_cue(kind:int,cell:Vector2i,flight:=false,offset:=0.):
	if not available: return
	if kind==4:
		_cue(RUMBLE,Vector2(cell),.85,4,.42,114.)
		return
	if kind==7:
		_cue(HITS[0].slice(8),center,.92,4,.12,70.)
		_cue(HITS[5],center,.38,4,.3,70.)
		return
	var key:="descenso" if flight else "detonacion"
	var gain:=.87 if flight else (.76 if kind==5 else .53)
	for fx in power_voices:
		if fx.playing: continue
		fx.stream=bank[key]
		fx.pitch_scale=1. if flight else (1. if kind==5 else 1.28)
		sources[fx]=[Vector2(cell),gain,150. if kind==5 else 98.]
		_power_pan(fx,sources[fx],1.)
		fx.play(offset*fx.pitch_scale)
		played[key]=played.get(key,0)+1
		emitted+=1
		return

func _power_pan(fx:AudioStreamPlayer2D,source:Array,attenuation:float):
	var diff:Vector2=source[0]-center
	var pan:=clampf(diff.dot(right)/maxf(15.,reach),-.92,.92)
	fx.position=get_viewport().get_visible_rect().size*Vector2(.5+.48*pan,.5)
	fx.volume_linear=source[1]*attenuation*(1.-smoothstep(8.,source[2],diff.length()))

func manual(cell:Vector2i,wood:bool):
	if not available or quiet: return
	var i:=Events.AXE if wood else Events.PICK
	_cue(HITS[i],Vector2(cell),WORK_GAIN[i]*detail,2,.28)

func _workers(events:Events):
	if events.pending.is_empty(): return
	var ordered:=events.pending.keys()
	if ordered.size()>1:
		ordered.sort_custom(func(a,b): return events.pending[a].z<events.pending[b].z)
	var hits:=0
	for k:int in ordered:
		var p:Vector3=events.pending[k]
		if _cue(HITS[k],Vector2(p.x,p.y),detail*WORK_GAIN[k],2,WORK_GAP[k]): hits+=1
		if hits>=2: break
	events.pending.clear()

func _wildlife(sim:Sim,night:float,woods:float,water:float,close:float):
	if detail<.08 or levels[3]==0: return
	# Rotate a bounded window, independent of the number of animals.
	if woods>.15 and close>.1 and clock>=cooldown.get("hojas1",0.):
		var best:=minf(reach,11.)
		var foot:=Vector2.ZERO
		var size:=0.
		for j in mini(48,sim.animals.size()):
			cursor=(cursor+1)%sim.animals.size()
			var a:=sim.animals[cursor]
			if a.action==Sim.ABSENT or a.waypoint>=a.path.size(): continue
			var pos:=sim.positions[cursor]
			var at:=Vector2(pos.x,pos.z)
			var d:=at.distance_to(center)
			if d>=best: continue
			best=d
			size=Sim.SIZE[a.kind]
			foot=at
		if size>0.: _cue(WILDLIFE[6],foot,FAUNA_GAIN[6]*close*size,3,.43)
	if clock<next_call: return
	var choices:=[]
	if night>.55:
		if woods>.36: choices.append(0)
		choices.append(2)
		if water>.22:
			choices.append(4)
			if close>.6: choices.append(3)
	elif woods>.23:
		choices.append(1)
	if close>.7 and woods>.22: choices.append(5)
	if choices.is_empty(): return
	var k:int=choices[rng.randi_range(0,choices.size()-1)]
	var delay:float=[50.,22.,23.,25.,35.,30.][k]
	_cue(WILDLIFE[k],center+right*rng.randf_range(-.45,.45)*reach,FAUNA_GAIN[k]*detail,3,delay)
	next_call=clock+rng.randf_range(5.,11.)

func _desire(key:String,gain:float):
	if gain>.006: wanted[key]=gain

func _rain(sim:Sim,zoom:float):
	if sim.weather.amount>0:
		var intensity:=sim.weather.amount*.01
		var storm:=smoothstep(.52,.95,intensity)
		var gain:=(1.-smoothstep(36.,132.,zoom)*.8)*intensity
		for key in wanted: wanted[key]*=1.-intensity*(.18 if key=="incendio" else .58)
		_desire("lluvia",.58*gain*(1.-storm))
		_desire("aguacero",.43*gain*storm)

func _survey(sim:Sim,zoom:float,day:float):
	surveys+=1
	var map:=sim.map
	var net:=sim.routes
	var edge:=maxf(absf(center.x),absf(center.y))-map.extent
	var local:=(1.-smoothstep(42.,88.,zoom))*(1.-smoothstep(0.,14.,edge))
	var night:=1.-smoothstep(.04,.42,day)
	wanted.clear()
	_desire("viento",.54*(1.-local))
	fight=false
	if local<=.01:
		if edge<=0.: _rain(sim,zoom)
		return
	var near_water:=map.distance_to_bank(center.x,center.y)
	var water:=1.-smoothstep(0.,16.,near_water)
	var falls:=0.
	for course in map.channels:
		for z in course.falls:
			if absf(center.y-z)>26.: continue
			var d:=center.distance_to(Vector2(course.section(z).x,z))
			falls=maxf(falls,1.-smoothstep(3.,26.,d))
	if map.version==1:
		for z in map.falls:
			falls=maxf(falls,1.-smoothstep(3.,26.,center.distance_to(Vector2(map.center(z),z))))
	var tile:=sim.eco.tile(Vector2i(center.round()))
	var count:=0
	for y in range(tile.y-1,tile.y+2):
		for x in range(tile.x-1,tile.x+2):
			var key:=Vector2i(x,y)
			if sim.eco.tiles.has(key): count+=sim.eco.tiles[key].size()
	var woods:=smoothstep(2.,38.,count)
	var fire:=0.
	var blaze:=0.
	var mass:=0.
	# One shared loop for a large nearby fire, independent of the total
	# number of fires on the map. Small sources use the campfire crackle.
	for c in sim.wild.fires:
		var d2:=center.distance_squared_to(Vector2(c))
		if d2>=576.: continue
		var proximity:=1.-smoothstep(3.,24.,sqrt(d2))
		mass+=proximity
		blaze=maxf(blaze,proximity)
		if mass>=9. and blaze>=1.: break
	for t in net.towns:
		if t.culture.fire!=t.Site.NONE:
			fire=maxf(fire,1.-smoothstep(2.,15.,center.distance_to(Vector2(t.culture.fire))))
		for k in t.damage.sites:
			var burn:int=t.damage.sites[k].fire
			if burn<=0: continue
			var at:Vector3=t.damage.point(t,k)
			var proximity:float=(1.-smoothstep(3.,24.,center.distance_to(Vector2(at.x,at.z))))*minf(1.,burn/40.)
			mass+=proximity*3.
			blaze=maxf(blaze,proximity)
	var intense:=smoothstep(3.,9.,mass)
	var foreground:=maxf(blaze,fire)*detail
	var river:=water*local*(1.-.88*falls)*(1.-.7*foreground)
	var chirps:=(1.-night)*smoothstep(.08,.65,woods)
	var close:=1.-smoothstep(11.,29.,zoom)
	_desire("cascada",.50*falls*local*(1.-.4*foreground))
	_desire("ribera",.41*river*chirps)
	_desire("corriente",.36*river*(1.-chirps) if map.version==1 or not map.channels.is_empty() else 0.)
	_desire("amanecer",(.14+.31*woods)*(1.-night)*(1.-water*chirps*.9)*local*(1.-.55*falls))
	_desire("noche",(.24+.14*woods)*night*local*(1.-.42*foreground))
	_desire("fogata",maxf(.80*fire,.52*blaze)*detail*(1.-intense*.84))
	_desire("incendio",.72*blaze*intense*detail)
	_rain(sim,zoom)
	for f in net.strategy.fronts:
		if f.battle_at<0: continue
		var pos:Vector2i=net.towns[f.dest].site.store
		if center.distance_to(Vector2(pos))<maxf(21.,zoom*1.35):
			fight=true
			break
	if net.campaign.battle_at>=0 and net.dest>=0:
		fight=fight or center.distance_to(Vector2(net.towns[net.dest].site.store))<maxf(21.,zoom*1.35)
	if not quiet and edge<=0.:
		if sim.weather.amount<70: _wildlife(sim,night,woods,water*(1.-falls),close)
		if fight and not music.playing and clock>=next_score and levels[5]>0:
			music.volume_db=-60.
			music.play()
			next_score=clock+120.
			played.guerra=played.get("guerra",0)+1
			emitted+=1

func _schedule_layers():
	# The quietest layer yields its slot. A small bias keeps neighbours
	# from continually exchanging places on a boundary.
	var existing:={}
	for layer in layers:
		if layer.playing: existing[layer.get_meta("key")]=true
	var order:=wanted.keys()
	order.sort_custom(func(a,b): return wanted[a]*(1.12 if existing.has(a) else 1.)>wanted[b]*(1.12 if existing.has(b) else 1.))
	for i in range(TRACKS,order.size()): wanted.erase(order[i])
	for layer in layers:
		if not layer.playing and not quiet and levels[1]>0:
			for key in order:
				if not wanted.has(key) or existing.has(key): continue
				existing[key]=true
				layer.stream=bank[key]
				layer.volume_db=-65.
				layer.set_meta("key",key)
				layer.play(rng.randf()*layer.stream.get_length()*.92)
				fading=true
				played[key]=played.get(key,0)+1
				emitted+=1
				break

func _thunder(sim:Sim):
	var w:=sim.weather
	if w.strikes!=last_strike:
		last_strike=w.strikes
		thunder_source=Vector2(w.last_cell)
		var dist:=center.distance_to(thunder_source)
		thunder_at=clock+.09+dist*.014 if dist<112. else -1.
	if quiet or not levels[1]:
		thunder_at=-1.
		return
	if thunder_at<0. or clock<thunder_at: return
	var near:=center.distance_to(thunder_source)<32.
	# Use a free effects voice and a real-time distance delay even at ×5.
	if _cue(THUNDER if near else RUMBLE,thunder_source,.76 if near else .50,1,1.55 if near else 6.,112.) or clock>thunder_at+.22:
		thunder_at=-1.

# One isolated strike for a sword hit. Only a sustained exchange brings
# in the stereo fight, shared by all fronts and timed in real seconds.
func _swords(events:Events,dt:float):
	var radius:=maxf(16.,reach)
	var audible:bool=not quiet and levels[4]>0 and detail>.04
	events.sword_radius_sq=radius*radius if audible else 0.
	if audible and events.sword_hits and center.distance_squared_to(events.sword_at)<radius*radius:
		var sustained:=events.sword_hits>1 or (clock<sword_until and sword_origin.distance_to(events.sword_at)<radius)
		sword_origin=events.sword_at
		sword_until=clock+1.45
		_cue(BLADE,sword_origin,.54*detail,4,.62,radius)
		if sustained and not swords.playing:
			swords.volume_db=-60.
			swords.play(fmod(clock,bank.espadas.get_length()))
			played.espadas=played.get("espadas",0)+1
			emitted+=1
	events.sword_hits=0
	events.sword_distance_sq=INF
	if not audible:
		sword_until=-1.
		if swords.playing: swords.stop()
		for fx in voices:
			if fx.playing and fx.stream==bank.filo: fx.stop()
		return
	if not swords.playing: return
	var goal:=0.
	if clock<sword_until:
		goal=.62*detail*(1.-smoothstep(radius*.25,radius,center.distance_to(sword_origin)))
	var volume:=lerpf(swords.volume_linear,goal,1.-exp(-dt*(9. if goal>0. else 12.)))
	if goal==0. and volume<.001: swords.stop()
	else: swords.volume_linear=volume

func update(game,dt:float,overlay:=false):
	if not available: return
	var started:=Time.get_ticks_usec()
	frames+=1
	var sim:Sim=game.sim
	var queue:=sim.eco.sounds
	var silent:bool=game.paused or overlay or muted or levels[0]==0
	if silent!=quiet:
		quiet=silent
		elapsed=1.
		fading=true
		if quiet:
			for fx in voices: fx.stop()
	clock+=dt
	elapsed+=dt
	center=Vector2(game.focus.x,game.focus.z)
	var basis:Vector3=game.camera.basis.x
	right=Vector2(basis.x,basis.z).normalized()
	var zoom:float=game.zoom
	reach=clampf(zoom*.86,10.,34.)
	if not sources.is_empty():
		var attenuation:=1./sqrt(float(sources.size()))
		for fx in sources.keys():
			if fx.playing: _power_pan(fx,sources[fx],attenuation)
			else: sources.erase(fx)
	detail=1.-smoothstep(15.,54.,zoom)
	_swords(queue,dt)
	_thunder(sim)
	queue.center=center
	var rabbit_radius:=minf(reach,18.)
	queue.rabbit_radius_sq=rabbit_radius*rabbit_radius if not quiet and detail>.08 and levels[3]>0 else 0.
	if queue.rabbit_at!=Vector2.INF:
		if queue.rabbit_radius_sq>0.: _cue(RABBIT,queue.rabbit_at,detail*.28,3,1.4,rabbit_radius)
		queue.rabbit_at=Vector2.INF
	queue.tracked=game.follow-game.population
	queue.radius_sq=reach*reach if not quiet and detail>.04 and levels[2]>0 else 0.
	if quiet or queue.radius_sq==0.: queue.pending.clear()
	else: _workers(queue)
	var survey:bool=elapsed>=.2 and not overlay and not muted and levels[0]>0
	if survey:
		elapsed=0.
		var previous:=wanted
		wanted={}
		var in_battle:=fight
		_survey(sim,zoom,.5+.5*cos(game.hour))
		_schedule_layers()
		fading=fading or previous!=wanted or in_battle!=fight
	var song:=ambient.advance(dt,bank,quiet or levels[5]==0 or fight or music.playing)
	if not song.is_empty():
		played[song]=played.get(song,0)+1
		emitted+=1
	# Skip audio-server reads and writes once the gains have settled.
	# Keep event dispatch above this gate so a hit never waits for a fade.
	fade_time+=dt
	if (fading and fade_time>=.03) or survey:
		fading=_fade(minf(.25,fade_time))
		fade_time=0.
	cost_us+=Time.get_ticks_usec()-started

func _fade(dt:float) -> bool:
	var moving:=false
	var fade:=1.-exp(-dt*3.8)
	var active:=int(swords.playing)+int(ambient.playing and not ambient.stream_paused)
	for layer in layers:
		if not layer.playing: continue
		active+=1
		var goal:float=wanted.get(layer.get_meta("key"),0.)
		if quiet: goal*=.16
		if fight: goal*=.65
		if levels[1]==0 or muted or not levels[0]: goal=0.
		var current:=layer.volume_linear
		if goal>0. and absf(goal-current)<.0001: continue
		var vol:=lerpf(current,goal,fade)
		if goal==0. and vol<.001: layer.stop()
		elif absf(goal-vol)<.001: layer.volume_linear=goal
		else:
			layer.volume_linear=vol
			moving=true
	if music.playing:
		var goal:=.43 if fight and not quiet and levels[5]>0 else 0.
		var current:=music.volume_linear
		var vol:=lerpf(current,goal,1.-exp(-dt*2.4))
		if goal==0. and vol<.001: music.stop()
		elif absf(goal-vol)>.001:
			music.volume_linear=vol
			moving=true
		elif absf(goal-current)>.0001: music.volume_linear=goal
		active+=1
	for fx in voices:
		if fx.playing: active+=1
	peak_voices=maxi(peak_voices,active)
	return moving
