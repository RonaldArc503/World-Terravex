extends "res://tests/sound_scene.gd"

# Render the four work clips through the normal voices, bus and limiter.
# Only the mixer is stepped here. work_audio.gd checks the real jobs.
func _run():
	folder="res://build/lab/1648/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.founders=true
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"audio-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	mix=game.soundscape
	if not mix.available:
		push_error("Se requiere el mezclador del juego")
		quit(1)
		return
	game.paused=false
	game.follow=-1
	game.guide.speed=5
	mix.reset()
	mix.rng.seed=741
	for j in range(1,mix.levels.size()):
		if j!=2: mix.levels[j]=0
	mix.apply_levels()
	capture.buffer_length=2.
	AudioServer.add_bus_effect(mix.bus(0),capture)
	AudioServer.set_bus_volume_db(mix.bus(0),-80.)
	var cell:=game.sim.town.site.store
	_place(game.sim.town.point(cell),11.,true)
	await process_frame
	await process_frame
	var q:=game.sim.eco.sounds
	for cue in [[Queue.FALL,3.2,"Caída"],[Queue.HOE,1.55,"Azada A"],[Queue.HOE,1.55,"Azada B"],[Queue.REAP,1.1,"Trigo"]]:
		var count:int=mix.emitted
		q.emit(cue[0],cell,1)
		mix.update(game,.016)
		check(mix.emitted==count+1 and q.pending.is_empty(),"Inicio "+cue[2])
		q.emit(cue[0],cell,2)
		mix.update(game,.016)
		check(mix.emitted==count+1,"Intervalo mínimo "+cue[2])
		await _record(cue[1],cue[2])
	print("Voces reproducidas ",mix.played)
	for key in ["caida","azada1","azada2","siega"]:
		check(mix.played.get(key,0)==1,"Una reproducción de "+key)
	_save_mix(folder+"campo.wav")
	AudioServer.remove_bus_effect(mix.bus(0),1)
	var count:int=mix.emitted
	_place(Vector3.ZERO,100.,true)
	q.emit(Queue.FALL,cell,2)
	mix.update(game,.016)
	check(q.radius_sq==0. and mix.emitted==count,"Zoom mundial")
	_place(game.sim.town.point(cell),10.,true)
	mix.levels[2]=0
	mix.apply_levels()
	q.emit(Queue.HOE,cell,3)
	mix.update(game,.016)
	check(mix.emitted==count and q.pending.is_empty(),"Canal de oficios apagado")
	mix.levels[2]=82
	mix.apply_levels()
	mix.update(game,.016)
	for i in 1000:
		for kind in [Queue.FALL,Queue.HOE,Queue.REAP]: q.emit(kind,cell,i)
	mix.update(game,.016)
	check(mix.emitted==count+2 and q.pending.is_empty() and mix.voices.size()==6,"Dos voces por tanda")
	game.paused=true
	mix.update(game,.016)
	check(q.radius_sq==0. and not mix.voices.any(func(v): return v.playing),"Pausa sin efectos")
	print("CAMPO | banco ",mix.bank.size()," · pico ",highest," · errores ",errors)
	quit(int(errors>0))
