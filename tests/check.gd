extends SceneTree

const Basin=preload("res://world/basin.gd")
const Walkers=preload("res://simulation/walkers.gd")
const Scene=preload("res://main.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1

func _initialize():
	call_deferred("_run")

func key(scene:Scene,code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	scene._unhandled_input(event)

func _run():
	for value in [31415,31416,414]:
		var basin:=Basin.new(value)
		var a:=Walkers.new(basin,120)
		var b:=Walkers.new(Basin.new(value),120)
		var initial:=a.positions.duplicate()
		for iz in range(-760,760):
			var z:=iz*.125
			check(basin.water(z+.125)<=basin.water(z),"Cauce ascendente")
			check(basin.shore(z,1.)-basin.shore(z,-1.)>2.,"Riberas cruzadas")
		for fall in basin.falls:
			check(basin.water(fall-1.)-basin.water(fall+1.)>2.4,"Salto sin desnivel")
		for t in 200:
			a.advance()
			b.advance()
			for i in a.animals.size():
				if a.animals[i].action==Walkers.ABSENT: continue
				var p:=a.positions[i]
				check(p.is_finite() and basin.distance_to_bank(p.x,p.z)>.84,"Agente fuera de tierra")
				check(absf(p.y-basin.height(p.x,p.z))<.001,"Altura del agente")
		check(a.positions==b.positions,"Repetibilidad")
		check(a.positions!=initial,"Movimiento")
		print("OK semilla ",value," | ",a.tick," ticks")
	var game:=Scene.new()
	root.add_child(game)
	await process_frame
	var first:=game.sim.tick
	key(game,KEY_SPACE)
	game._process(.21)
	check(game.sim.tick==first,"Pausa")
	key(game,KEY_SPACE)
	game._process(.21)
	check(game.sim.tick>first,"Reanudar")
	key(game,KEY_TAB)
	game._view(1.)
	check(game.follow==0 and game.camera.size<9.,"Seguimiento")
	key(game,KEY_T)
	check(game.forest.hidden,"Despejar")
	key(game,KEY_N)
	check(cos(game.hour)<0,"Anochecer")
	key(game,KEY_H)
	check(game.follow==-1 and game.target_zoom==23.,"Inicio")
	var previous:=game.map.world_seed
	key(game,KEY_R)
	check(game.map.world_seed!=previous and game.sim.tick==0 and game.map.settings.hills==0 and game.map.settings.mountains==0,"Regenerar")
	key(game,KEY_F1)
	key(game,KEY_F3)
	game._process(.016)
	check(game.hud.text.contains("WASD") and game.hud.text.contains("FPS"),"HUD")
	print("FIN | errores ",errors)
	quit(1 if errors>0 else 0)
