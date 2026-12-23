extends "res://tests/realm_scene.gd"

const Store=preload("res://persistence/save_store.gd")
const Combat=preload("res://simulation/skirmish.gd")

func _run():
	folder="res://build/lab/espada/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"partida-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var mix:=game.soundscape
	if not mix.available:
		quit(1)
		return
	var sim:=States.restore(Store._read("res://examples/batalla.sav",true).snapshot.world)
	var net:=sim.routes
	game._generate(sim,States.capture_view(game))
	game.guide.clear()
	game.guide.camp_open=false
	game.guide.show_names=false
	game.guide.show_land=false
	game.hint=0.
	game.follow=-1
	game.camp_view=false
	game.guide.speed=1
	game.focus=Combat.arena(net.towns[net.dest])+Vector3.UP*.9
	game.zoom=10.
	game.target_zoom=10.
	game.yaw=.42
	game.paused=false
	mix.rng.seed=842
	var q:=sim.eco.sounds
	var capture:=AudioEffectCapture.new()
	capture.buffer_length=2.
	AudioServer.add_bus_effect(mix.bus(4),capture)
	for i in 3:
		game._process(0.)
		await process_frame
		await RenderingServer.frame_post_draw
	var start:=sim.tick
	var first:=-1
	var exchange:=-1
	var peak:=0.
	print("Inicio de toma ",Engine.get_frames_drawn())
	for frame in 465:
		game._process(1./30.)
		await process_frame
		await RenderingServer.frame_post_draw
		if first<0 and mix.played.has("filo"): first=sim.tick-start
		if exchange<0 and mix.played.has("espadas"): exchange=sim.tick-start
		var n:=capture.get_frames_available()
		if n and mix.swords.playing:
			for s in capture.get_buffer(n): peak=maxf(peak,maxf(absf(s.x),absf(s.y)))
		else: capture.clear_buffer()
		if frame==210: check(mix.swords.playing and mix.swords.volume_linear>.1,"Intercambio audible")
	print("Contacto ",first," · pelea ",exchange," · filo ",mix.played.get("filo",0)," · entradas ",mix.played.get("espadas",0)," · pico de combate ",peak)
	check(first==30 and exchange==37,"Contacto real y segundo golpe de la partida de ejemplo")
	check(peak>.005 and peak<1. and mix.swords.bus==mix.bus_names[4],"Salida en Combate")
	check(not mix.swords.playing,"Fundido al cesar el combate")
	var state:=var_to_bytes(States.capture(sim))
	for i in 1000: q.sword_contact(game.focus)
	mix.update(game,.01)
	check(mix.swords.playing and q.sword_hits==0 and mix.played.espadas==2,"Una capa para mil impactos")
	game.paused=true
	mix.update(game,.02)
	check(not mix.swords.playing and q.sword_radius_sq==0.,"Pausa")
	game.paused=false
	mix.update(game,.02)
	q.sword_contact(game.focus+Vector3.RIGHT*80.)
	check(q.sword_hits==0,"Contacto lejano")
	q.sword_contact(game.focus)
	mix.update(game,.02,true)
	check(not mix.swords.playing and q.sword_hits==0,"Atlas sin cola")
	mix.levels[4]=0
	mix.apply_levels()
	mix.update(game,.02)
	check(q.sword_radius_sq==0. and AudioServer.is_bus_mute(mix.bus(4)),"Volumen de Combate")
	check(state==var_to_bytes(States.capture(sim)),"La escucha no modifica la partida")
	print("ESPADAS | errores ",errors)
	quit(int(errors>0))
