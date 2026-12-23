extends SceneTree
const Scene=preload("res://main.gd")
const Town=preload("res://simulation/settlement.gd")
const States=preload("res://persistence/world_state.gd")
var game:Scene
var errors:=0
var done:={}
var folder:="res://docs/pruebas/agricultura/"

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
	game.save_folder=ProjectSettings.globalize_path("res://build/lab/agro-")+str(int(Time.get_unix_time_from_system()*1e6))
	root.add_child(game)
	game.set_process(false)
	game.hint=0.
	game._process(0.)
	var town:=game.sim.town
	game.paused=true
	for n in 5800:
		game.sim.advance()
		if n%35==0: game._process(.0)
		if town.fields.is_empty(): continue
		var field:=town.fields[0]
		if field.stage==Town.Field.SOWN and not done.has("siembra"):
			key(KEY_J)
			await snap("siembra")
			check(game.guide.field_id==0 and game.follow==-1,"Atajo J")
		if town.huts.size()>=3 and town.huts[2].stage==2 and not done.has("obra"):
			key(KEY_B)
			await snap("obra")
		if field.stage==Town.Field.GROWING and field.progress()>.58 and not done.has("brotes"):
			key(KEY_B)
			game._process(.0)
			await process_frame
			await process_frame
			click(game.guide.plots[0].get_center())
			await snap("brotes")
			check(game.guide.field_id==0,"Clic de campo")
		if field.stage==Town.Field.RIPE and not done.has("siega") and field.worker>=0:
			var person:=town.people[field.worker]
			if not person.walking() and person.remaining<31:
				key(KEY_B)
				key(KEY_J)
				await snap("siega")
		if not done.has("transporte"):
			for p in town.people:
				if p.cargo==Town.GRAIN and p.travel>0.:
					key(KEY_1+p.id)
					await snap("transporte")
					break
		if town.grain>0 and not done.has("granero"):
			key(KEY_B)
			game._process(.6)
			await process_frame
			await process_frame
			click(game.guide.buildings[town.granary].get_center())
			await snap("granero")
			check(game.guide.hut_id==town.granary,"Clic del granero")
		if town.stock.x>=13 and town.stock.y>=6 and not done.has("almacen"):
			key(KEY_B)
			game._process(.75)
			await process_frame
			await process_frame
			click(game.guide.buildings[town.depot].get_center())
			await snap("almacen")
		if town.lodge>=0 and town.fields.size()>=3 and not done.has("casa"):
			key(KEY_B)
			game._process(.75)
			await process_frame
			await process_frame
			click(game.guide.buildings[town.lodge].get_center())
			await snap("casa")
		if n>4450 and town.lodge>=0 and town.fields.size()>=3:
			var green:=0
			var gold:=0
			for f in town.fields:
				if f.stage==Town.Field.RIPE: gold+=1
				if f.stage==Town.Field.GROWING and f.progress()>.35: green+=1
			if green>0 and gold>0: break
	key(KEY_B)
	await snap("aldea")
	key(KEY_M)
	key(KEY_5)
	game.atlas.pointer=game.atlas._pin(town.fields[0].origin+Vector2i.ONE)
	await snap("atlas")
	check(game.atlas.visible and game.atlas.selected==4,"Atlas de cultivos")
	key(KEY_M)
	check(game.camp.plots.size()==town.fields.size() and game.camp.meshes.size()==town.huts.size(),"Mallas de aldea")
	key(KEY_J)
	key(KEY_J)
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
	print("ESCENA AGRÍCOLA | errores ",errors)
	quit(1 if errors else 0)
