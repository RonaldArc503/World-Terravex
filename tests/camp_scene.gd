extends SceneTree

const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
var game:Scene
var errors:=0

func _initialize():
	call_deferred("_run")

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game._unhandled_input(event)

func click(pos:Vector2):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=pos
	game._unhandled_input(e)

func verify(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func snap(tag:String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var name:="res://docs/pruebas/aldea/"+tag+".png"
	verify(root.get_texture().get_image().save_png(ProjectSettings.globalize_path(name))==OK,tag)

func jump(ticks:int):
	for t in ticks: game.sim.advance()
	game._process(.0)

func _run():
	game=Scene.new()
	game.founders=true
	root.add_child(game)
	game.hint=0.
	game.set_process(false)
	game._process(.0)
	var town:=game.sim.town
	var ui:=game.guide
	await snap("inicio")
	jump(56)
	await snap("cargas")
	var cargo:=-1
	for n in 110:
		for p in town.people:
			if p.cargo==Town.WOOD and p.walking(): cargo=p.id
		if cargo>=0: break
		jump(1)
	verify(cargo>=0,"Falta transporte")
	if cargo>=0:
		click(ui.residents[cargo].get_center())
		game._process(.5)
		verify(game.follow==game.population+cargo,"Inspección desde el grupo")
		await snap("transporte")
		key(KEY_ESCAPE)
		verify(game.follow==-1,"Soltar seguimiento")
	key(KEY_B)
	game._process(.5)
	jump(200-town.tick)
	await snap("estructura")
	for step in 100:
		if town.huts[0].stage==3 and town.huts[0].labor>27: break
		jump(4)
	await snap("tejado")
	for step in 80:
		if town.completed==2: break
		jump(10)
	await snap("campamento")
	verify(town.completed==2 and game.camp.signatures[0].x==16 and game.camp.signatures[1].x==16,"Mallas finales")
	click(game.camera.unproject_position(town.huts[0].base+Vector3.UP*1.3))
	game._process(.0)
	verify(ui.hut_id==0,"Inspeccionar refugio")
	await snap("refugio")
	key(KEY_2)
	game._process(.35)
	verify(game.follow==game.population+1,"Tecla de seguimiento")
	key(KEY_SPACE)
	var before:=town.tick
	game._process(.3)
	verify(town.tick==before,"Pausa")
	key(KEY_F2)
	verify(ui.opened and not ui.camp_open,"Panel ecológico")
	key(KEY_F4)
	verify(ui.camp_open and not ui.opened,"Panel del grupo")
	key(KEY_R)
	verify(game.sim.town.tick==0 and game.sim.town.pantry==0 and game.sim.town.completed==0 and game.follow==-1,"Regenerar")
	print("Escena | errores ",errors)
	quit(1 if errors else 0)
