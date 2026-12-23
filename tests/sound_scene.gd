extends "res://tests/realm_scene.gd"

const Queue=preload("res://simulation/sound_events.gd")
var capture:=AudioEffectCapture.new()
var mix
var output:=PackedVector2Array()
var highest:=0.

func _place(at:Vector3,z:float,day:bool):
	game.focus=at
	game.zoom=z
	game.target_zoom=z
	game.hour=0. if day else PI
	game._light()
	game.guide.speed=5
	for i in 14: mix.update(game,.21)

func _record(seconds:float,label:String):
	var start:=Time.get_ticks_msec()
	capture.clear_buffer()
	var top:=0.
	var n:=0
	while Time.get_ticks_msec()-start<seconds*1000.:
		await process_frame
		mix.update(game,.04)
		var count:=capture.get_frames_available()
		if count==0: continue
		var frames:=capture.get_buffer(count)
		for frame in frames: top=maxf(top,maxf(absf(frame.x),absf(frame.y)))
		n+=count
		output.append_array(frames)
	highest=maxf(highest,top)
	print(label," · ",n," muestras por canal · pico ",snappedf(top,.0001)," · ",mix.wanted.keys())
	if top<.003:
		for player in mix.layers:
			print("Canal ",player.get_meta("key","libre")," ",player.volume_db," ",player.playing," ",player.get_playback_position())
	check(n>0 and top>.003 and top<1.,"Salida de audio "+label)

func _run():
	folder="res://build/lab/1652/sonido/" if "--prueba-incendio" in OS.get_cmdline_user_args() else "res://docs/pruebas/sonido/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/audio/partida-")+str(Time.get_ticks_usec())
	root.add_child(game)
	game.set_process(false)
	mix=game.soundscape
	if not mix.available:
		push_error("La prueba de sonido requiere una ventana y los recursos importados")
		quit(1)
		return
	check(mix.bank.size()==59 and mix.layers.size()==4 and mix.voices.size()==6,"Banco y reproductores")
	capture.buffer_length=2.
	AudioServer.add_bus_effect(mix.bus(0),capture)
	# Keep the automated test silent on the speakers, after capturing the mix.
	AudioServer.set_bus_volume_db(mix.bus(0),-80.)
	var store=preload("res://persistence/save_store.gd")
	var sample:=States.restore(store._read("res://examples/estrategia.sav",true).snapshot.world)
	game._generate(sample,States.capture_view(game))
	game.hint=0.
	game.guide.clear()
	game.guide.camp_open=false
	game.paused=false
	game.camp_view=false
	game.follow=-1
	game._process(0.)
	mix.rng.seed=842
	await process_frame
	await process_frame
	check(sample.routes.strategy.fronts.size()>=2,"Dos frentes")
	var original:=var_to_bytes(States.capture(sample))
	_place(Vector3.ZERO,138.,true)
	check(mix.wanted.keys()==["viento"],"Vista mundial con viento")
	await _record(1.5,"Mundo")
	var course=game.map.channels[0]
	var z:float=course.falls[0]
	var water:=Vector3(course.section(z).x,0,z)
	_place(water,11.,true)
	check(mix.wanted.has("cascada"),"Salto real")
	await _record(1.5,"Cascada")
	var shore:=Vector3.ZERO
	var found:=false
	for i in range(1-game.map.extent,game.map.extent-1,4):
		var section:Vector4=course.section(i)
		shore=Vector3(section.x+section.z,0,i)
		_place(shore,11.,true)
		if mix.wanted.has("ribera") and not mix.wanted.has("cascada"):
			found=true
			break
	check(found,"Ribera diurna")
	await _record(1.5,"Día")
	_place(shore,11.,false)
	check(mix.wanted.has("corriente") and mix.wanted.has("noche") and not mix.wanted.has("ribera"),"Corriente nocturna sin aves")
	await _record(1.5,"Noche")
	var t:=sample.town
	check(t.culture.fire!=t.Site.NONE,"Fogata en el ejemplo")
	var fire:=t.point(t.culture.fire)
	_place(fire,8.,false)
	check(mix.wanted.has("fogata"),"Fogata próxima")
	await _record(1.5,"Fogata")
	var q:=sample.eco.sounds
	mix.cooldown.clear()
	for i in 1000: q.emit(Queue.AXE,t.culture.fire,i)
	check(q.pending.size()==1,"Mil golpes simultáneos se agrupan")
	var before:int=mix.emitted
	mix.update(game,.01)
	check(q.pending.is_empty() and mix.emitted==before+1,"Un solo golpe real")
	await _record(.72,"Hacha")
	q.emit(Queue.PICK,t.culture.fire)
	mix.update(game,.05)
	await _record(.65,"Cantera")
	q.emit(Queue.METAL,t.culture.fire)
	mix.update(game,.05)
	await _record(1.2,"Taller")
	game.paused=true
	q.emit(Queue.WOOD,t.culture.fire)
	mix.update(game,.1)
	check(q.pending.is_empty() and q.radius_sq==0.,"Pausa sin cola atrasada")
	game.paused=false
	mix.update(game,.1,true)
	check(mix.quiet,"Atlas y menús")
	var front:Dictionary=sample.routes.strategy.fronts[0]
	var city:=sample.routes.towns[front.dest]
	var field:=city.point(city.site.store)
	mix.next_score=0.
	if mix.music.playing: mix.music.stop()
	_place(field,16.,true)
	check(mix.fight and mix.music.playing,"Encuentro con un frente")
	await _record(2.,"Batalla")
	var count:int=mix.played.get("guerra",0)
	_place(Vector3.ZERO,130.,true)
	check(not mix.music.playing,"La música se apaga al alejarse")
	_place(field,16.,true)
	check(count==mix.played.get("guerra",0),"Sin repetir música al regresar")
	check(original==var_to_bytes(States.capture(sample)),"La mezcla no altera la partida")
	var key:=Vector2i(t.Damage.HOUSE,0)
	t.damage.sites[key]={"hp":67,"fire":85,"since":t.tick,"repair":false,"rebuilding":false}
	_place(t.huts[0].base,10.,false)
	check(not mix.wanted.has("incendio") and mix.wanted.has("fogata"),"Crepitar de un foco aislado")
	t.damage.sites.erase(key)
	var grove:=Vector2i.ZERO
	for c in sample.eco.trees:
		if sample.eco.tiles[sample.eco.tile(c)].size()>=16:
			grove=c
			break
	for c in sample.eco.trees:
		if c.distance_squared_to(grove)<100:
			sample.wild.light(sample,c)
			if sample.wild.fires.size()>=14: break
	print("Árboles del incendio ",sample.wild.fires.size())
	_place(t.point(grove),10.,false)
	check(mix.wanted.get("incendio",0.)>.35,"Fuego intenso con varios focos próximos")
	await _record(1.5,"Incendio grande")
	check(mix.layers.any(func(layer): return layer.playing and layer.stream==mix.bank.incendio),"Bucle intenso en reproducción")
	_place(t.point(grove)+Vector3.RIGHT*55.,10.,false)
	check(not mix.wanted.has("incendio"),"Incendio lejano inaudible")
	sample.wild.fires.clear()
	_place(t.point(grove),10.,false)
	check(not mix.wanted.has("incendio"),"Fin del incendio")
	AudioServer.remove_bus_effect(mix.bus(0),1)
	mix.apply_levels()
	game.paused=true
	game.zoom=17.
	game.target_zoom=17.
	game.focus=fire
	game._process(0.)
	click(game.toolbar.headers[game.toolbar.SETTINGS].get_center())
	click(game.toolbar.tabs.Audio.get_center())
	click(game.toolbar.items.sound.get_center())
	var panel=game.toolbar.audio_panel
	check(panel.opened,"Configuración y Sonido")
	click(panel.bar(2).get_center())
	check(mix.levels[2]==50,"Volumen por grupo")
	await snap("mezclador")
	click(panel.MUTE.get_center())
	check(mix.muted and AudioServer.is_bus_mute(mix.bus(0)),"Silencio general")
	mix.muted=false
	mix.levels[2]=100
	mix.read_settings()
	check(mix.levels[2]==50 and mix.muted,"Preferencias persistentes")
	click(panel.RESET.get_center())
	check(mix.levels==mix.DEFAULTS and not mix.muted,"Restablecer")
	click(panel.CLOSE.get_center())
	check(not panel.opened,"Cerrar")
	_save_mix("res://build/lab/audio/mezcla.wav")
	print("SONIDO | ",mix.bank.size()," recursos · pico ",highest," · errores ",errors)
	quit(int(errors>0))

func _save_mix(path:String):
	var wav:=AudioStreamWAV.new()
	var pcm:=PackedByteArray()
	pcm.resize(output.size()*4)
	for i in output.size():
		pcm.encode_s16(i*4,clampi(roundi(output[i].x*32767.),-32768,32767))
		pcm.encode_s16(i*4+2,clampi(roundi(output[i].y*32767.),-32768,32767))
	wav.data=pcm
	wav.mix_rate=int(AudioServer.get_mix_rate())
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=true
	check(wav.save_to_wav(ProjectSettings.globalize_path(path))==OK,"Captura estéreo")
