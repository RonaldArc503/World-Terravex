extends SceneTree

const Trails=preload("res://world/trails.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		errors+=1
		push_error(label)

func prepare(nav:Trails,native:bool):
	Trails.has_navigation=native
	var start:=Time.get_ticks_usec()
	nav.build()
	var built:=Time.get_ticks_usec()
	nav.whole=nav._grid(nav.area)
	var ready:=Time.get_ticks_usec()
	print("Navegación ",("C++" if native else "GDScript")," · regiones ",built-start," µs · mapa ",ready-built," µs")
	# A repeated build must retain labels and append only missing components.
	nav.costs[nav.index(Vector2i(-30,0))]=1.
	nav.build()
	nav.whole=null

func same_grid(a:AStarGrid2D,b:AStarGrid2D) -> bool:
	if not a or not b or a.region!=b.region: return false
	for y in range(a.region.position.y,a.region.end.y):
		for x in range(a.region.position.x,a.region.end.x):
			var c:=Vector2i(x,y)
			if a.is_point_solid(c)!=b.is_point_solid(c) or a.get_point_weight_scale(c)!=b.get_point_weight_scale(c):
				push_error("Diferencia en "+str(c))
				return false
	return true

func _initialize():
	if not Trails.has_navigation:
		push_error("Se requiere AmberMotion.navigation")
		quit(2)
		return
	var map:=Trails.Basin.new(31415,{"size":144})
	map.make_ocean()
	var control:=Trails.new(map)
	var changed:=Trails.new(map)
	var inner:=control.area.grow(-1)
	for y in range(inner.position.y,inner.end.y):
		for x in range(inner.position.x,inner.end.x):
			var c:=Vector2i(x,y)
			if x==-18 or abs(x+30)<=1 and abs(y)<=1: continue
			control.costs[control.index(c)]=1.+abs((x*17+y*13)%31)/10.
			if y%5==2 and x%4==2: control.obstacles[c]=true
	changed.costs=control.costs.duplicate()
	changed.obstacles=control.obstacles.duplicate()
	prepare(control,false)
	prepare(changed,true)
	check(changed.sizes.size()==4 and changed.sizes==control.sizes and changed.regions==control.regions,"Componentes e identificadores")
	var a:=Vector2i(-5,0)
	var b:=Vector2i(9,7)
	Trails.has_navigation=false
	var expected:=control.expedition(a,b)
	Trails.has_navigation=true
	var result:=changed.expedition(a,b)
	check(not result.is_empty() and result==expected,"Expedición con pesos")
	check(same_grid(control.whole,changed.whole),"Costes y obstáculos del mapa")
	result.clear()
	check(changed.expedition(a,b)==expected and changed.native_grids==2,"Caché independiente sin reconstruir la cuadrícula")
	check(changed.expedition(a,Vector2i(-30,0)).is_empty() and changed.path(a,changed.area.end).is_empty(),"Islas y bordes")
	for p:Vector2i in [a,b,inner.position,inner.end-Vector2i(2,2)]:
		var q:=p+Vector2i(3,2) if p.x<20 else p-Vector2i(3,2)
		Trails.has_navigation=false
		expected=control.path(p,q)
		Trails.has_navigation=true
		check(not expected.is_empty() and changed.path(p,q)==expected,"Ventana local "+str(p))
		var key:=control._key(p)
		check(same_grid(control.windows.get(key),changed.windows.get(key)),"Ventana y bordes "+str(p))
	for solid in [false,true]:
		for nav in [control,changed]: nav.block(Vector2i(2,2),solid)
		check(control.expedition(b,a)==changed.expedition(b,a),"Reapertura de una celda con peso")
	check(changed.native_builds==2 and changed.native_grids==6,"Uso de la extensión")
	check(ClassDB.class_call_static(&"AmberMotion",&"navigation",[])==-1,"Entrada incompleta")
	var spec:=PackedInt32Array([-1,-1,2,2,1])
	var labels:=PackedInt32Array([0,0,-1,0])
	var args:=[spec,PackedFloat32Array([1,1,1,1]),{},labels,PackedInt32Array([0,0,0,0])]
	check(ClassDB.class_call_static(&"AmberMotion",&"navigation",args)==-1 and args[3]==labels and labels[0]==0,"Rechazo sin publicar datos parciales")
	var small:=[spec.slice(0,4),args[1],{},control.whole]
	check(ClassDB.class_call_static(&"AmberMotion",&"navigation",small)==-1,"Rechazo de una cuadrícula fuera de límites")
	print("NAVEGACIÓN · ",changed.native_builds," reconstrucciones · ",changed.native_grids," cuadrículas · errores ",errors)
	quit(int(errors>0))
