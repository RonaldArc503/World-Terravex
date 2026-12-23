extends SceneTree
const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
const States=preload("res://persistence/world_state.gd")
var game:Scene
var errors:=0
var done:={}
var folder:="res://docs/pruebas/oficios/"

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

func visit(p:Town.Person):
	var index:=game.sim.town.living.find(p)
	game.guide.page=index/6
	key(KEY_1+index%6)
	game.zoom=game.target_zoom

func _run():
	game=Scene.new()
	game.founders=true
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/oficios-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	var town:=game.sim.town
	var book:=town.trades
	game.paused=true
	key(KEY_O)
	check(game.guide.trades_open,"Tecla O")
	var owners:=[]
	for i in 21000:
		owners.clear()
		for h in town.huts: owners.append(h.owner)
		game.sim.advance()
		if i%65==0: game._process(.0)
		if book.crafter>=0 and not done.has("taller"):
			var person:=town.people[book.crafter]
			if not person.walking():
				visit(person)
				await snap("taller")
		if i==6450:
			key(KEY_B)
			await snap("aldea")
			click(game.guide.actions[KEY_O].get_center())
			await snap("oficios")
			check(game.guide.trades_open,"Acceso con ratón")
		if not done.has("clase"):
			for p in town.living:
				if p.task==Town.STUDY and p.remaining==13:
					visit(p)
					await snap("clase")
					break
		if not done.has("maestro"):
			for p in town.living:
				if p.trade>=0 and p.skill[p.trade]>=70 and not p.sheltered and book.knows(p,p.trade):
					visit(p)
					await snap("maestro")
					break
		if book.inherited_tools>0 and not done.has("herramienta"):
			for p in town.living:
				if p.received>0 and book.possessions(p).size()>0:
					visit(p)
					await snap("herramienta")
					break
		if book.inherited_homes>0:
			for id in owners.size():
				var heir:=town.huts[id].owner
				if owners[id]<0 or heir<0 or owners[id]==heir: continue
				var p:=town.people[heir]
				check(p.received>0 and not town.people[owners[id]].alive,"Transmisión del título")
				print(town.huts[id].title(id)," · ",town.people[owners[id]].first_name," → ",p.first_name)
				visit(p)
				await snap("herencia")
				click(game.guide.buildings[id].get_center())
				await snap("propiedad")
				check(game.guide.hut_id==id and game.guide.relatives.has(p.id),"Visita al inmueble")
				click(game.guide.relatives[p.id].get_center())
				check(game.follow==game.population+p.id,"Seguir al titular")
				break
			if done.has("herencia"): break
	for label in ["oficios","clase","maestro","herencia","propiedad","taller","herramienta"]: check(done.has(label),label)
	game.zoom=game.target_zoom
	await snap("antes")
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
	print("ESCENA DE OFICIOS | errores ",errors)
	quit(1 if errors else 0)
