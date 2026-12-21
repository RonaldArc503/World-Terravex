extends SceneTree
const Art=preload("res://render/people_art.gd")
const Town=Art.Town
var errors:=0

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		errors+=1
	else: print("OK · ",what)

func _initialize():
	var art:=Art.new()
	var p:=Town.Person.new()
	p.age=30
	p.id=1
	p.task=Town.ROAM
	p.path=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT])
	for gear in [0,1,4,26]:
		p.gear=gear
		p.service.unit=int(gear!=0)
		var first:=art.sprite(p,0)
		for k in 12:
			if art.sprite(p,k)!=first: errors+=1
		check(errors==0,"Reposo sin desplazamiento · "+str(gear))
		p.current.x=.19
		var frames:={}
		for k in 12: frames[art.sprite(p,k)]=true
		check(frames.size()>=3,"Marcha · "+str(gear))
		if gear==26:
			var edges:={}
			for tex in frames:
				var strip:Image=tex.get_image().get_region(Rect2i(24,3,8,22))
				edges[hash(strip.get_data())]=true
			check(edges.size()<=2,"Hoja sujeta a la mano al correr")
		p.current.x=0.
	var sheet:=Image.create(320,352,false,Image.FORMAT_RGBA8)
	sheet.fill(Color("64583e"))
	for action in 11:
		p.gear=4 if action==3 else 26
		var poses:={}
		for i in 10:
			var frame:=art.combat(p,i,action).get_image()
			poses[hash(frame.get_data())]=true
			sheet.blend_rect(frame,Rect2i(0,0,32,32),Vector2i(i,action)*32)
		if action in [0,1,2,3,9,10]: check(poses.size()>=5,"Variación del gesto "+str(action))
	sheet.resize(960,1056,Image.INTERPOLATE_NEAREST)
	sheet.save_png("res://docs/pruebas/estrategia/poses.png")
	print("POSES | errores ",errors)
	quit(int(errors>0))
