extends SceneTree
const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
const States=preload("res://persistence/world_state.gd")
var game:Scene
var errors:=0
var done:={}
var folder:="res://docs/pruebas/aldeas/"

func _initialize():
	call_deferred("_run")

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func click(at:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=at
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func snap(label:String):
	game.guide.timeout=0.
	game._process(.75)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png(ProjectSettings.globalize_path(folder+label+".png"))==OK,label)
	done[label]=true
	print(label," | tick ",game.sim.tick," | edificios ",game.sim.town.completed," | parcelas ",game.sim.town.fields.size())

func _run():
	game=Scene.new()
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/ejemplo-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	game.hint=0.
	game._process(0.)
	var initial:=game.saves.active_id
	var world:=var_to_bytes(States.capture(game.sim))
	key(KEY_V)
	game.zoom=game.target_zoom
	await snap("inicio")
	check(game.guide.route_panel.example.has_area(),"Acceso al ejemplo")
	key(KEY_F8)
	var copy:=game.saves.active_id
	await snap("ejemplo")
	check(initial!=copy and game.sim.routes.total()==55 and game.sim.routes.towns.size()==3 and game.guide.town.number==2 and game.guide.routes_open,"Copia del ejemplo con tres aldeas")
	check(game.saves.store.list_worlds().size()==2,"Dos ranuras independientes")
	key(KEY_Y)
	game.zoom=game.target_zoom
	await snap("joel")
	var merchant:=game.sim.town.people[game.sim.routes.party[0]]
	check(game.follow==game.population+merchant.id and game.guide.town.number==merchant.village,"Tecla Y")
	var previous:=game.sim.routes.swaps
	for i in 1600:
		game.sim.advance()
		if game.sim.routes.swaps>previous: break
	check(game.sim.routes.swaps==previous+1 and game.sim.routes.balanced(),"Finalizar el trueque después de cargar el ejemplo")
	print("Entrega en el paso ",game.sim.tick," · ",game.sim.routes.notices[-1])
	game._process(0.)
	key(KEY_V)
	key(KEY_2)
	key(KEY_O)
	game.zoom=game.target_zoom
	await snap("oficios")
	check(game.guide.town.number==1 and game.guide.trades_open,"Oficios de Sauceda")
	check(game.saves.load_slot(initial,"auto"),"Volver a la partida original")
	check(var_to_bytes(States.capture(game.sim))==world,"Partida anterior intacta")
	check(game.saves.load_slot(copy,"auto"),"Recuperar la copia")
	check(game.sim.routes.swaps==previous+1 and game.guide.town.number==1 and game.guide.trades_open,"Estado de la segunda aldea tras cambiar de partida")
	print("EJEMPLO Y CAMBIO DE PARTIDA | errores ",errors)
	quit(1 if errors else 0)
