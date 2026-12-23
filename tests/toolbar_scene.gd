extends "res://tests/realm_scene.gd"

const Store=preload("res://persistence/save_store.gd")
const Nature=preload("res://simulation/nature.gd")

func hover(pos:Vector2):
	var motion:=InputEventMouseMotion.new()
	motion.position=pos
	root.push_input(motion,true)

func frame(seconds:=.0):
	game._process(seconds)
	await process_frame
	await RenderingServer.frame_post_draw

func finish_test():
	game.set_process(false)
	if game.soundscape.available:
		game.soundscape.reset()
		await game.get_tree().create_timer(.25).timeout
	quit(int(errors>0))

func shot(label:String):
	for i in 10: await frame()
	var img:=root.get_texture().get_image()
	check(img.save_png(ProjectSettings.globalize_path(folder+label+".png"))==OK,label)
	print(label," · ",img.get_size())

func _run():
	folder="res://build/lab/barra/"+str(DisplayServer.window_get_size().x)+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"demo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	var sim:=States.restore(Store._read("res://examples/molinos.sav",true).snapshot.world)
	game._generate(sim,States.capture_view(game))
	game._free_camera()
	game.paused=true
	game.hint=0.
	game.hour=.36
	var g:=game.guide
	g.clear()
	g.camp_open=false
	g.opened=false
	g.show_names=false
	g.show_land=false
	game.focus=sim.town.point(sim.town.site.store)+Vector3.UP*1.15
	game.zoom=21.
	game.target_zoom=21.
	game.yaw=.78
	var bar:=game.toolbar
	await frame()
	await frame()
	var screen:=root.get_visible_rect()
	var pt:=screen.get_center()
	check(bar.headers.size()==8 and bar.size==screen.size,"Ocho controles y escala de la ventana")
	await shot("barra")
	var before:=var_to_bytes(States.capture(sim))
	for i in [bar.WORLD,bar.CREATURES,bar.ARMS,bar.REALMS,bar.SETTINGS,bar.SPEED]:
		hover(bar.headers[i].get_center())
		check(not bar.tooltip.is_empty(),"Nombre de la categoría")
		click(bar.headers[i].get_center())
		check(bar.opened==i,"Un solo panel")
		for tab in bar.GROUPS[i]:
			click(bar.tabs[tab].get_center())
			await frame()
			check(screen.encloses(bar.panel),"Cabe "+tab)
			for key in bar.items:
				check(bar.panel.encloses(bar.items[key]),"Cabe la herramienta "+str(key))
				hover(bar.items[key].get_center())
				check(not bar.tooltip.is_empty(),"Nombre de herramienta")
	hover(Vector2(450,230))
	await shot("velocidad")
	for n in [1,2,3,4,5,1]:
		menu(bar.SPEED,n)
		check(g.speed==n and game.paused and bar.opened==bar.SPEED,"Selección directa ×"+str(n))
	check(before==var_to_bytes(States.capture(sim)),"Cambiar la velocidad y recorrer pestañas conserva el mundo")
	click(bar.headers[bar.MAP].get_center())
	check(game.atlas.visible,"Mapa directo")
	key(KEY_ESCAPE)
	check(not game.atlas.visible and bar.opened==bar.SPEED,"Volver del Atlas sin perder la barra")
	open_tab(bar.SETTINGS,"Gráficos")
	await shot("configuracion")
	click(bar.items.shadows.get_center())
	await frame()
	check(not game.sun.shadow_enabled,"Sombras configurables")
	menu(bar.SETTINGS,"shadows")
	menu(bar.SETTINGS,"ssao")
	await frame()
	check(game.sun.shadow_enabled and not game.env.ssao_enabled,"Oclusión independiente")
	menu(bar.SETTINGS,"ssao")
	open_tab(bar.REALMS,"Territorio")
	var original:=bar.panel
	for code in ["land","lines","names","lines"]:
		click(bar.items[code].get_center())
		check(bar.opened==bar.REALMS and bar.section=="Territorio" and bar.panel==original,"Territorio permanece al elegir "+code)
		if not bar.items.has("names"):
			quit(1)
			return
	check(bar._active("land") and bar._active("lines") and bar._active("names"),"Tres capas activas")
	g.timeout=0.
	hover(Vector2(450,230))
	await shot("territorio")
	click(bar.items.info.get_center())
	hover(Vector2(450,230))
	await shot("informacion")
	check(g.realm_panel.territorial and not g.panels.is_empty() and bar.items.size()==9,"Información y nueve opciones")
	for box in g.panels: check(not bar.panel.intersects(box),"Información sin solapar el menú")
	click(bar.items.info.get_center())
	await frame()
	await frame()
	check(not g.realm_panel.territorial and bar.panel==original,"Recuperar el espacio de la barra")
	click(bar.headers[bar.REALMS].get_center())
	key(KEY_W)
	check(bar.section=="Territorio","La misma cabecera y la cámara conservan la pestaña")
	click(bar.items.names.get_center())
	click(bar.items.lines.get_center())
	check(g.show_land and not g.show_names and not g.show_boundaries,"Desactivar dos capas seguidas")
	await shot("solo-territorios")
	click(bar.tabs["Desarrollo"].get_center())
	click(bar.tabs["Territorio"].get_center())
	check(bar._active("land") and not bar._active("names"),"Conservar capas al cambiar de pestaña")
	click(bar.items.land.get_center())
	click(pt)
	check(bar.opened<0 and not g.show_land,"Clic sobre el valle cierra la bandeja")
	await shot("valle")
	open_tab(bar.WORLD,"Entorno")
	hover(Vector2(540,240))
	await shot("mundo")
	menu(bar.WORLD,KEY_0)
	check(g.port_open,"Puerto del río")
	g.clear()
	game._free_camera()
	game.focus=sim.town.point(sim.town.site.store)+Vector3.UP*1.15
	game.zoom=21.
	game.target_zoom=21.
	await frame()
	click(bar.headers[bar.CREATURES].get_center())
	check(bar.items.size()==sim.SPECIES.size()+1,"Todas las especies")
	# Exercise overflow independently of the project's minimum logical width.
	bar.size.x=405
	check(bar.next.has_area() and not bar.items.has(sim.HUMAN),"Fila estrecha con desplazamiento")
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed=true
	wheel.position=bar.panel.get_center()
	var zoom:=game.target_zoom
	root.push_input(wheel,true)
	check(bar.offset==1 and game.target_zoom==zoom,"Rueda sin zoom sobre el panel")
	for i in 4: click(bar.next.get_center())
	check(bar.items.has(sim.HUMAN),"Acceder al último elemento")
	var first:=bar.offset
	click(bar.items[sim.HUMAN].get_center())
	check(bar.offset==first and bar.items.has(sim.HUMAN) and g.creature==sim.HUMAN,"Conservar desplazamiento al elegir")
	bar.size.x=screen.size.x
	click(bar.items[sim.FOX].get_center())
	click(bar.headers[bar.CREATURES].get_center())
	hover(bar.items[sim.FOX].get_center())
	await shot("criaturas")
	check(bar._active(sim.FOX),"Resaltado de criatura activa")
	var count:=sim.animals.size()
	click(pt)
	check(bar.opened==-1 and sim.animals.size()==count,"Clic exterior consumido")
	var land:=Vector2.ZERO
	for x in range(-100,101,10):
		var v:=pt+Vector2(x,68)
		var cell:=g.ground_cell(v)
		if sim.can_place(sim.FOX,cell) and not sim.eco.trees.has(cell):
			land=v
			break
	check(land!=Vector2.ZERO,"Terreno de prueba")
	click(land)
	click(land)
	check(sim.animals.size()==count+2 and g.placed==2,"Dos clics colocan dos animales")
	key(KEY_ESCAPE)
	menu(bar.ARMS,KEY_F17)
	key(KEY_W)
	key(KEY_Q)
	check(g.creature<0 and g.fire_tool==Nature.LIGHTNING,"Seleccionar rayo")
	click(bar.headers[bar.ARMS].get_center())
	hover(bar.items[KEY_F17].get_center())
	g.timeout=0.
	await shot("naturaleza")
	click(bar.panel.position+Vector2(2,2))
	click(bar.headers[bar.SPEED].get_center())
	click(bar.items[2].get_center())
	check(g.fire_tool==Nature.LIGHTNING and sim.weather.strikes==0,"Controles sin descargas")
	click(bar.headers[bar.MAP].get_center())
	key(KEY_ESCAPE)
	check(g.fire_tool==Nature.LIGHTNING,"Mapa conserva herramienta")
	click(bar.headers[bar.REALMS].get_center())
	click(land)
	check(sim.weather.strikes==0 and bar.opened<0,"Cerrar sin impacto")
	game.paused=false
	await frame()
	var aim:=g.ground_cell(land)
	click(land)
	await frame()
	var error:=game.weather_view.anchor.distance_to(land)
	print("Rayo · error ",error," px · fauna alcanzada ",sim.wild.risk.animals_lost)
	check(error<1. and sim.weather.last_cell==aim and game.weather_view.flash>0.,"Impacto en el punto elegido")
	check(sim.animals[-1].action==sim.ABSENT and sim.animals[-2].action==sim.ABSENT,"Daño a la fauna")
	await frame(.055)
	await shot("rayo")
	for i in 16: await frame(.025)
	var played:=game.soundscape.played
	check(played.has("trueno1") or played.has("trueno2"),"Trueno audible")
	click(pt)
	check(sim.weather.strikes==2 and g.fire_tool==Nature.LIGHTNING,"Rayo repetido")
	click(bar.headers[bar.WORLD].get_center())
	key(KEY_ESCAPE)
	check(g.fire_tool==0 and bar.opened<0,"Escape con panel abierto")
	var home:=sim.town
	var target:=home.huts[0].base
	var building:=Vector2i(home.Damage.HOUSE,0)
	Nature.cast(sim,target,true)
	check(home.damage.sites.has(building) and home.damage.sites[building].hp<=64,"Daño a una estructura")
	var person:=home.living[0]
	var health:=person.service.health
	Nature.cast(sim,person.current,true)
	check(person.service.health<health,"Daño a un habitante")
	for c in sim.eco.trees:
		if c.length()>18 or sim.wild.fires.has(c): continue
		Nature.cast(sim,sim.eco.trees[c].point,true)
		check(sim.wild.fires.has(c),"Impacto sobre vegetación")
		break
	menu(bar.ARMS,KEY_F15)
	click(land)
	check(sim.wild.fires.has(aim),"Incendio en el suelo elegido")
	await frame(.1)
	await shot("incendio")
	var copy:=States.restore(States.capture(sim))
	check(copy!=null and copy.wild.fires==sim.wild.fires and copy.wild.ground==sim.wild.ground,"Guardar y recuperar focos y daños")
	if copy:
		for i in 130: copy.advance()
		check(not copy.wild.ground.has(aim),"Agotamiento del combustible")
	menu(bar.ARMS,KEY_F16)
	click(land)
	check(not sim.wild.fires.has(aim),"Apagado manual")
	menu(bar.ARMS,KEY_F16)
	check(not g.fire_tool,"Deseleccionar por segundo clic")
	menu(bar.REALMS,KEY_K)
	check(g.realms_open,"Gobierno")
	g.clear()
	menu(bar.SETTINGS,"sound")
	check(bar.audio_panel.opened and bar.opened==bar.SETTINGS,"Mezclador y pestañas")
	check(screen.encloses(bar.audio_panel.BOX) and not bar.panel.intersects(bar.audio_panel.BOX),"El mezclador no tapa la barra")
	await shot("audio")
	click(bar.headers[bar.PAUSE].get_center())
	check(game.paused and bar.audio_panel.opened,"La pausa conserva el mezclador")
	click(bar.tabs["Vista"].get_center())
	check(not bar.audio_panel.opened and bar.section=="Vista","Del mezclador a Vista en un clic")
	click(bar.items.margin.get_center())
	check(bar.opened==bar.SETTINGS and "%" in bar.tooltip,"Margen actualizado")
	click(bar.tabs["Gráficos"].get_center())
	click(bar.items[KEY_F3].get_center())
	await frame()
	check(game.stats and game.hud.visible and game.hud.position.y>bar.panel.end.y,"Rendimiento visible bajo el menú")
	click(bar.items[KEY_F3].get_center())
	wheel.position=pt
	root.push_input(wheel,true)
	check(bar.opened==bar.SETTINGS,"El zoom del mundo no cierra el menú")
	click(Vector2(5,screen.size.y-4))
	check(bar.opened<0 and (not bar.tray.visible or bar.tween.is_running()),"Clic exterior para cerrar")
	print("BARRA | errores ",errors)
	await finish_test()
