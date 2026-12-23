extends "res://tests/sound_scene.gd"

const Store=preload("res://persistence/save_store.gd")
const Score=preload("res://render/ambient_music.gd")

# Fast-forward only the scheduler. The audio buffer, end-of-track signal,
# pause/resume and fight transitions use the actual Godot audio players.
func _run():
	folder="res://build/lab/musica/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"test-save")
	root.add_child(game)
	game.set_process(false)
	mix=game.soundscape
	if not mix.available:
		push_error("La captura requiere Godot con ventana")
		quit(1)
		return
	var sample:=States.restore(Store._read("res://examples/estrategia.sav",true).snapshot.world)
	game._generate(sample,States.capture_view(game))
	game.paused=false
	game.guide.speed=5
	game.focus=Vector3.ZERO
	game.zoom=126.
	var original:=var_to_bytes(States.capture(sample))
	var player:Score=mix.ambient
	player.rng.seed=842
	player.restart()
	check(player.bus==mix.bus_names[5] and player.remaining>=5. and player.remaining<=12.,"Inicio y canal Música")
	var wait:=player.remaining
	for i in 20: mix.update(game,.25,true)
	check(player.remaining==wait and not player.playing,"La espera no avanza en el Atlas")
	capture.buffer_length=2.
	AudioServer.add_bus_effect(mix.bus(5),capture)
	var heard:Array[String]=[]
	for i in 3:
		var delay:=player.remaining
		for j in ceili(delay/.2)-1: mix.update(game,.2)
		check(not player.playing,"Respeta el intervalo a ×5")
		mix.update(game,.22)
		if not player.playing or player.stream==null:
			check(false,"Comienza la pista "+str(i))
			quit(1)
			return
		var key:=player.last_song
		check(key not in heard and player.stream==mix.bank[key] and not player.stream.loop,"Orden sin reemplazo")
		heard.append(key)
		print(key," · espera ",snappedf(delay,.01)," s · duración ",snappedf(player.stream.get_length(),.01)," s")
		for j in 16: mix.update(game,.21)
		player.seek(37.)
		await create_timer(.25).timeout
		output.clear()
		await _record(7.,key)
		_save_mix(folder+key+".wav")
		if i==0:
			var before:=player.get_playback_position()
			game.paused=true
			for j in 6: mix.update(game,.2)
			check(player.stream_paused and player.level==0.,"Pausa con fundido")
			await create_timer(.32).timeout
			game.paused=false
			mix.update(game,.21)
			check(not player.stream_paused and absf(player.get_playback_position()-before)<.25,"Retoma la misma posición")
			mix.levels[5]=0
			mix.apply_levels()
			for j in 6: mix.update(game,.2)
			check(player.stream_paused and AudioServer.is_bus_mute(mix.bus(5)),"Deslizador Música")
			mix.levels[5]=mix.DEFAULTS[5]
			mix.apply_levels()
			var front:Dictionary=sample.routes.strategy.fronts[0]
			var city:=sample.routes.towns[front.dest]
			_place(city.point(city.site.store),16.,true)
			check(mix.fight and mix.music.playing and player.stream_paused,"El frente tiene prioridad")
			_place(Vector3.ZERO,126.,true)
			_place(Vector3.ZERO,126.,true)
			check(player.playing and not player.stream_paused and player.last_song==key and not mix.music.playing,"La canción vuelve al salir del combate")
		player.seek(player.stream.get_length()-.25)
		await create_timer(.95).timeout
		check(not player.stream and player.remaining>=50. and player.remaining<=115.,"Fin natural e intervalo aleatorio")
		if player.stream: break
	check(heard.size()==3,"Se oyeron las tres canciones")
	if heard.size()==3:
		mix.update(game,player.remaining+.05)
		check(player.last_song!=heard.back(),"Sin repetición entre tandas")
	AudioServer.remove_bus_effect(mix.bus(5),0)
	AudioServer.add_bus_effect(mix.bus(3),capture)
	game.zoom=14.
	mix.levels[2]=0
	mix.apply_levels()
	var queue:=sample.eco.sounds
	mix.update(game,.2)
	queue.rabbit_caught(game.focus)
	mix.update(game,.05)
	check(mix.played.get("conejo",0)==1 and queue.rabbit_at==Vector2.INF,"Conejo en Fauna con Oficios silenciado")
	queue.rabbit_caught(game.focus)
	mix.update(game,.05)
	check(mix.played.get("conejo",0)==1,"Sin repetir capturas simultáneas")
	output.clear()
	await _record(1.1,"conejo")
	_save_mix(folder+"conejo.wav")
	mix.levels[3]=0
	mix.apply_levels()
	mix.update(game,.1)
	queue.rabbit_caught(game.focus)
	mix.update(game,.1)
	check(queue.rabbit_at==Vector2.INF and mix.played.get("conejo",0)==1,"Fauna en silencio")
	check(original==var_to_bytes(States.capture(sample)),"La música no modifica la simulación")
	AudioServer.remove_bus_effect(mix.bus(3),0)
	mix.reset()
	check(not player.playing and player.stream==null,"Reinicio limpio al cambiar de mundo")
	await create_timer(.25).timeout
	print("MÚSICA · orden ",heard," · pico ",highest," · errores ",errors)
	quit(int(errors>0))
