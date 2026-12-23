extends SceneTree
const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
const States=preload("res://persistence/world_state.gd")
var game:Scene
var errors:=0
var done:={}
var folder:="res://docs/pruebas/familias/"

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
	game.founders=true
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/familia-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	var town:=game.sim.town
	game.paused=true
	for i in 15600:
		game.sim.advance()
		if i%65==0: game._process(.0)
		if town.family.pending_births(town)>0 and not done.has("espera"):
			key(KEY_L)
			for mom in town.living:
				if mom.due>0:
					key(KEY_1+mom.id)
					break
			await snap("espera")
		if town.family.births>0 and not done.has("bebe"):
			game._process(0.)
			key(KEY_PAGEDOWN)
			await process_frame
			await process_frame
			click(game.guide.residents[6].get_center())
			await snap("bebe")
			check(game.guide.family_open and game.follow==game.population+6,"Clic en recién nacido")
		if town.completed>=6 and not done.has("vivienda"):
			key(KEY_U)
			await snap("vivienda")
			check(game.guide.hut_id==5,"Visitar vivienda")
		if town.living.size()>6 and town.people[6].age>=7 and not done.has("infancia"):
			key(KEY_B)
			key(KEY_L)
			game.guide.page=1
			key(KEY_1)
			await snap("infancia")
		if town.living.size()>6 and town.people[6].age>=14 and not done.has("joven"):
			await snap("joven")
		if town.family.deaths>0 and not done.has("relevo"):
			await snap("relevo")
			check(game.camp.figures.size()==game.sim.routes.total(),"Baja visual")
		if town.family.arrivals>0 and town.completed>=7: break
	key(KEY_B)
	await snap("poblacion")
	key(KEY_L)
	await snap("registro")
	var selected:=-1
	for p in town.living:
		if p.generation>=2 and p.children.size()>0:
			selected=town.living.find(p)
			break
	check(selected>=0,"Segunda generación con hijos")
	if selected>=0:
		game.guide.page=selected/6
		key(KEY_1+(selected%6))
	game.zoom=game.target_zoom
	await snap("antes")
	var original:=game.follow
	var parent:=town.people[original-game.population]
	if parent.children.size()>0 and game.guide.relatives.has(parent.children[0]):
		var child:=parent.children[0]
		click(game.guide.relatives[child].get_center())
		await snap("descendiente")
		check(game.follow==game.population+child,"Seguir a descendiente")
		click(game.guide.relatives[parent.id].get_center())
		await snap("familia")
		check(game.follow==original,"Regreso al progenitor")
	else: check(false,"Enlaces de la ficha")
	var bytes:=var_to_bytes([States.capture(game.sim),States.capture_view(game)])
	key(KEY_F5)
	check(game.saves.flush(),"Guardado")
	for i in 50: game.sim.advance()
	game._process(0.)
	check(game.saves.load_slot(game.saves.active_id,"manual"),"Cargar desde disco")
	await snap("despues")
	check(bytes==var_to_bytes([States.capture(game.sim),States.capture_view(game)]),"Estado restaurado")
	var diff:=0
	var a:=Image.load_from_file(folder+"antes.png")
	var b:=Image.load_from_file(folder+"despues.png")
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x,y)!=b.get_pixel(x,y): diff+=1
	check(diff==0,"Render tras reanudar")
	print("Píxeles diferentes al cargar ",diff)
	print("ESCENA FAMILIAR | errores ",errors)
	quit(1 if errors else 0)
