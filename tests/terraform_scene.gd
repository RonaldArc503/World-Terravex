extends "res://tests/editor_brush.gd"

const Geo=preload("res://world/terraform.gd")
const LEFT:=Vector2i(-28,0)
const RIGHT:=Vector2i(28,0)
const LAKE:=Vector2i(17,-20)
const PIT:=Vector2i(-17,14)

func view(c:Vector2i,size:float,angle:=0.):
	game.paused=true
	game._free_camera()
	game.zoom=size
	game.target_zoom=size
	game.focus=Vector3(c.x,1.,c.y)
	game.yaw=angle
	game.hint=0.
	game.guide.timeout=0.
	await frame()
	await frame()

func screen_at(c:Vector2i) -> Vector2:
	return game.camera.unproject_position(Vector3(c.x,game.map.height(c.x,c.y),c.y))

func draw(id:int,path:Array,radius:int,loop:=false):
	var ed:=game.editor
	ed.select(game,id)
	ed.mode=ed.OUTLINE if loop else ed.FREE
	ed.radius=radius
	ed.shape=ed.ROUND
	ed.intensity=.8
	var start:=screen_at(path.front())
	var end:=start
	check(root.get_visible_rect().has_point(start),"Inicio dentro de la pantalla")
	button(start,true)
	for c in path:
		end=screen_at(c)
		hover(end)
	if loop:
		end=start
		hover(start)
		check(ed.closed and ed.preview.size()>100,"Previsualización del área interior")
		if id==Geo.WATER: await shot("04-contorno")
	button(end,false)
	await settle()
	key(KEY_ESCAPE)
	await frame()

func ring(c:Vector2i,r:int) -> Array:
	var points:=[]
	for i in 44:
		points.append(c+Vector2i((Vector2.RIGHT.rotated(i*TAU/44)*r).round()))
	return points

func saved(label:String):
	var cells:=game.map.edits.cells.duplicate()
	var flood:=game.map.craters.flood.duplicate()
	var people:=game.sim.routes.total()
	var costs:=game.sim.nav.costs.duplicate()
	var id:=game.saves.active_id
	check(game.saves.checkpoint(),"Guardar "+label)
	var old:=game.sim
	check(game.saves.load_slot(id,"auto"),"Cargar "+label)
	check(old!=game.sim and game.map.edits.cells==cells and game.map.craters.flood==flood,"Relieve y nivel de agua "+label)
	check(game.sim.routes.total()==people and game.sim.nav.costs==costs,"Población y rutas "+label)
	print("12 · ",label," | ",cells.size()," celdas · ",people," personas · agua de impacto ",flood.size())
	await settle()

func _run():
	folder="res://build/lab/terraformacion/casos/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	game=Scene.new()
	game.options.size=144
	game.save_folder=ProjectSettings.globalize_path(folder+"mundo-"+str(Time.get_ticks_usec()))
	root.add_child(game)
	game.set_process(false)
	game.paused=true
	for n in 6: await frame(.016)
	var setup:=game.Basin.Options.normalize({"layout":1,"size":144,"rivers":0,"lakes":0,"mountains":0,"hills":0,"rolling":0,"plains":100})
	check(game.saves.new_world("Archipiélago",54421,setup,true),"Nuevo océano de prueba")
	await view(Vector2i.ZERO,106.)
	var sim:=game.sim
	var m:=game.map
	var e:=m.edits
	check(sim.animals.is_empty() and not sim.town and e.ocean,"Océano deshabitado")
	await draw(Geo.LAND,[Vector2i(54,0),Vector2i(49,21),Vector2i(36,36),Vector2i(17,39),Vector2i(4,34),Vector2i(-14,41),Vector2i(-32,38),Vector2i(-52,25),Vector2i(-55,7),Vector2i(-50,-14),Vector2i(-41,-36),Vector2i(-18,-40),Vector2i(-4,-34),Vector2i(19,-40),Vector2i(39,-32),Vector2i(44,-15)],2,true)
	print("01 · Isla | ",e.cells.size()," celdas · ",sim.eco.trees.size()," árboles · ",sim.eco.stones.size()," rocas")
	check(e.cells.size()>5500 and sim.nav.walkable(LEFT) and sim.nav.walkable(RIGHT),"Isla habitable")
	await shot("01-isla")
	for i in 100:
		if not sim.place(sim.HUMAN,LEFT):
			check(false,"Colocar aldeano "+str(i))
			break
	check(sim.routes.total()==100,"Censo inicial")
	if not sim.town:
		await finish_test()
		return
	for step in 1750:
		sim.advance()
		if step%100==0: await frame()
	print("02 · Aldea | ",sim.routes.total()," habitantes · ",sim.town.completed," casas · ",sim.town.fields.size()," parcelas")
	check(sim.town.completed>0 and sim.town.fields.size()>0,"Construcción y agricultura")
	check(sim.place(sim.HUMAN,RIGHT) and sim.routes.towns.size()==2,"Segundo reino")
	await view(LEFT,34.,.35)
	await shot("02-aldea")
	await saved("dos reinos")
	sim=game.sim
	m=game.map
	e=m.edits
	await view(Vector2i.ZERO,106.)
	var direct:=sim.nav.expedition(LEFT,RIGHT)
	await draw(Geo.MOUNTAIN,[Vector2i(0,-18),Vector2i(-2,-7),Vector2i(1,4),Vector2i(0,15)],3)
	var detour:=sim.nav.expedition(LEFT,RIGHT)
	check(not direct.is_empty() and detour.size()>direct.size() and not sim.nav.walkable(Vector2i.ZERO),"Desvío por cordillera")
	print("06 · Cordillera | ",direct.size()," → ",detour.size()," pasos")
	await view(Vector2i.ZERO,62.,.46)
	await shot("06-sierra")
	await view(Vector2i.ZERO,106.)
	game.editor.history(game,false)
	await settle()
	await draw(Geo.WATER,ring(LAKE,8),2,true)
	check(e.depth_at(m,LAKE)>1. and e.cells.get(LAKE,Vector4.ZERO).w==0.,"Lago interior")
	print("04 · Lago | cota ",e.level_at(m,LAKE))
	await draw(Geo.WATER,[Vector2i(16,-47),Vector2i(13,-35),LAKE],2)
	print("05 · Desembocadura | cota ",e.level_at(m,LAKE)," unión ",e.cells.get(LAKE,Vector4.ZERO).w)
	check(is_equal_approx(e.level_at(m,LAKE),m.LAKE_LEVEL) and e.cells.get(LAKE,Vector4.ZERO).w==1.,"Lago conectado al mar")
	await draw(Geo.DEEP,[Vector2i(0,47),Vector2i(-3,30),Vector2i(3,12),Vector2i(0,-9),Vector2i(-4,-20),Vector2i(1,-46)],2)
	print("03 y 07 · Canal | ",sim.nav.expedition(LEFT,RIGHT).size()," pasos")
	check(sim.nav.expedition(LEFT,RIGHT).is_empty(),"Reinos separados")
	await shot("03-canal")
	await draw(Geo.LAND,[Vector2i(-9,0),Vector2i(10,0)],4)
	check(not sim.nav.expedition(LEFT,RIGHT).is_empty(),"Istmo transitable")
	print("08 · Reconexión | ",sim.nav.expedition(LEFT,RIGHT).size()," pasos")
	await saved("istmo y desembocadura")
	sim=game.sim
	m=game.map
	e=m.edits
	await view(Vector2i.ZERO,106.)
	sim.powers.cast(sim,sim.powers.TSAR,PIT)
	for n in 135: await frame(.1)
	await settle()
	check(m.craters.depth.has(PIT) and e.bed_at(m,PIT)<m.LAKE_LEVEL,"Cráter Zar")
	await shot("09-crater")
	await draw(Geo.WATER,[Vector2i(-19,49),Vector2i(-16,30),Vector2i(-17,20)],2)
	print("09 · Cráter | profundidad ",e.depth_at(m,PIT)," · cenizas ",sim.eco.ash.size())
	check(e.depth_at(m,PIT)>1.,"Entrada de agua al cráter fuera del pincel")
	await shot("09-entrada")
	await saved("cráter inundado")
	await view(Vector2i.ZERO,106.)
	var ash:=game.sim.eco.ash.size()
	await draw(Geo.RESTORE,[PIT],13)
	e=game.map.edits
	print("10 · Restauración | cenizas ",ash," → ",game.sim.eco.ash.size()," · profundidad ",e.depth_at(game.map,PIT))
	check(e.depth_at(game.map,PIT)==0. and game.sim.eco.ash.size()<ash,"Restauración del cráter")
	await shot("10-regeneracion")
	await saved("restauración")
	print("TERRAFORMACIÓN · errores ",errors)
	await finish_test()
