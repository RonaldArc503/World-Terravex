extends "res://render/village_art.gd"

const HUB:=Vector3(0,3.74,1.48)
const VANILLA:=Color("f9e7b7")
const SHADOW:=Color("37232a")
const GOLD:=Color("f4ac38")
const RED:=Color("b53725")
const STEEL:=Color("485564")
const N:=12

func _ring(i:int) -> Vector3:
	var a:=(i-.5)*TAU/N
	return Vector3(sin(a),0,cos(a))

func _course(y:float,top:float,r:float,end:float,colors:Array,offset:=0):
	for i in N:
		var a:=_ring(i)
		var b:=_ring(i+1)
		var normal:=((a+b).normalized()+Vector3.UP*(r-end)/(top-y)).normalized()
		_face(a*r+Vector3.UP*y,b*r+Vector3.UP*y,b*end+Vector3.UP*top,a*end+Vector3.UP*top,normal,colors[(i+offset)%colors.size()])

func _window(p:Vector3,dir:Vector3):
	var width:=Vector3(.44,.59,.09) if dir.z else Vector3(.09,.59,.44)
	_box(p,width,TIMBER)
	_box(p+dir*.028,width*Vector3(.83,.81,.83),SHADOW)
	_box(p+dir*.055,Vector3(.055,.48,.055),CORD)
	_box(p+dir*.067,width*Vector3(1.,.09,1.),WOOD[2])
	_box(p+dir*.05+Vector3.DOWN*.34,width*Vector3(1.36,.15,1.36),WOOD[1])

func _mill(detail:bool):
	_course(-.32,.68,1.48,1.41,STONE)
	_course(.68,3.33,1.38,1.03,[LINEN,VANILLA,Color("e6c78c"),Color("f4dba4")])
	_course(3.33,4.32,1.07,1.07,WOOD)
	_course(4.32,5.62,1.46,.08,SLATE)
	if not detail: return
	for j in 3:
		_course(j*.22,(j+1)*.22,1.49-j*.024,1.47-j*.024,STONE,j)
	for j in 7:
		_course(4.32+j*.18,4.5+j*.18,1.54-j*.195,1.29-j*.195,SLATE,j/2)
	_pole(Vector3(0,5.52,0),Vector3(0,6.09,0),.063,WOOD[2])
	_pole(Vector3(0,5.56,0),Vector3(0,5.72,0),.14,GOLD)
	for j in 6:
		_box(Vector3(.09+j*.1,5.96+.033*sin(j*.92),.045*sin(j*.8)),Vector3(.108,.29-j*.034,.055),RED.lightened(.04*(j%2)))
	for i in N:
		var a:=_ring(i)
		var b:=_ring(i+1)
		_pole(a*1.41+Vector3.UP*.6,a*1.08+Vector3.UP*3.35,.047,WOOD[1])
		var rim:=a*1.76+Vector3.UP*2.34
		var next:=b*1.76+Vector3.UP*2.34
		_pole(a*1.29+Vector3.UP*1.6,rim,.06,TIMBER)
		_pole(rim,next,.094,WOOD[2])
		_pole(rim,rim+Vector3.UP*.59,.045,TIMBER)
		_pole(rim+Vector3.UP*.56,next+Vector3.UP*.56,.046,WOOD[1])
	_pole(Vector3.UP*2.25,Vector3.UP*2.35,1.74,WOOD[1],N)
	for y:float in [.63,3.28,4.26]:
		var r:=1.44-y*.105 if y<3. else 1.13
		_pole(Vector3.UP*y,Vector3.UP*(y+.115),r,TIMBER,N)
	_box(Vector3(0,.77,1.31),Vector3(.84,1.52,.31),TIMBER)
	for i in 6: _box(Vector3(-.303+i*.121,.73,1.48),Vector3(.112,1.38,.05),WOOD[1+i%2])
	for y in [.3,1.16]: _box(Vector3(0,y,1.519),Vector3(.75,.098,.05),SHADOW)
	_box(Vector3(.22,.72,1.58),Vector3(.083,.12,.07),GOLD)
	for sign_x:float in [-1.,1.]:
		_window(Vector3(sign_x*1.27,1.45,0),Vector3.RIGHT*sign_x)
		_window(Vector3(sign_x*1.05,3.8,0),Vector3.RIGHT*sign_x)
	_window(Vector3(0,2.94,1.04),Vector3.BACK)
	_pole(Vector3(0,3.74,.61),HUB,.16,TIMBER)
	_sack(Vector3(.73,0,1.32))
	_sack(Vector3(1.07,0,1.13))
	_pole(Vector3(-.9,.37,1.17),Vector3(-.9,.37,1.43),.39,STONE[0],12)
	_pole(Vector3(-.9,.37,1.43),Vector3(-.9,.37,1.45),.1,SHADOW)

func sails(detail:bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a:=i*PI*.5
		var radial:=Vector3(cos(a),sin(a),0)
		var side:=Vector3(-radial.y,radial.x,0)
		_pole(Vector3.ZERO,radial*3.18,.079,TIMBER)
		var panels:=9 if detail else 1
		for j in panels:
			var start:=.76+2.36*j/panels
			var end:=.76+2.36*(j+1)/panels
			var p:=radial*start
			var q:=radial*end
			var hem:=side*(.44+start*.1)+Vector3.FORWARD*.15
			var tip:=side*(.44+end*.1)+Vector3.FORWARD*.15
			var tint:=RED if detail and j in [6,8] else (VANILLA if j%2 else Color("eed599"))
			var normal:=Vector3.BACK+side*.23
			_face(p,q,q+tip,p+hem,normal.normalized(),tint)
			_face(p,q,q+tip,p+hem,-normal.normalized(),tint.darkened(.12))
			if detail:
				_pole(p,p+hem,.026,WOOD[2],4)
				_pole(p+hem,q+tip,.03,TIMBER,4)
				_pole(p+hem*.49,q+tip*.49,.018,WOOD[2],4)
		if detail: _pole(radial*3.12,radial*3.12+side*.76+Vector3.FORWARD*.15,.04,TIMBER)
	_pole(Vector3.FORWARD*.13,Vector3.BACK*.18,.29,WOOD[1],8)
	_pole(Vector3.BACK*.18,Vector3.BACK*.25,.205,STEEL,8)
	_pole(Vector3.BACK*.25,Vector3.BACK*.32,.116,GOLD,8)
	return st.commit()

func _bakery(detail:bool):
	_box(Vector3(0,.63,0),Vector3(2.76,1.81,1.87),LINEN)
	_box(Vector3(.84,2.43,-.3),Vector3(.45,1.67,.47),CLAY[0])
	for s:float in [-1.,1.]:
		for j in 6:
			var p:=Vector3(s*(1.68-.28*j),1.47+.188*j,0)
			_tile(p,p+Vector3(-.32*s,.214,0),2.46,CLAY[(j+2)%4])
	if not detail: return
	for j in 9:
		var half:=1.38-.149*j
		_box(Vector3(0,1.57+j*.098,0),Vector3(2.*half,.1,1.86),WOOD[1+j%2])
	_box(Vector3(.84,3.26,-.3),Vector3(.6,.18,.62),STONE[3])
	_box(Vector3(.84,3.36,-.3),Vector3(.32,.07,.37),SHADOW)
	for s:float in [-1.,1.]:
		_box(Vector3(s*1.34,.77,.89),Vector3(.15,1.64,.19),TIMBER)
		_window(Vector3(1.39*s,.87,0),Vector3.RIGHT*s)
	_box(Vector3(0,.18,0),Vector3(2.83,.42,1.97),STONE[0])
	_box(Vector3(-.72,.6,1.),Vector3(.85,1.1,.16),TIMBER)
	_box(Vector3(-.72,.5,1.1),Vector3(.64,.66,.08),SHADOW)
	for j in 9:
		var a:=j*PI/8.
		_box(Vector3(-.72+.445*cos(a),.77+.45*sin(a),1.127),Vector3(.22,.24,.22),CLAY[j%4])
		_box(Vector3(-.97+j*.065,.44,1.18),Vector3(.072,.17+.25*absf(sin(j*3.7)),.09),GOLD if j%2 else Color("e56323"))
	_box(Vector3(.55,.81,.956),Vector3(1.1,1.14,.11),SHADOW)
	for j in 8:
		var x:=.011+j*.152
		var tint:=RED if j%2 else VANILLA
		_face(Vector3(x,1.56,.94),Vector3(x+.16,1.56,.94),Vector3(x+.16,1.29,1.57),Vector3(x,1.29,1.57),Vector3(0,.9,.4),tint)
		_box(Vector3(x+.08,1.23,1.57),Vector3(.155,.14,.05),tint)
	_box(Vector3(.58,.3,1.19),Vector3(1.26,.6,.5),WOOD[0])
	_box(Vector3(.58,.61,1.19),Vector3(1.35,.08,.6),TIMBER)
	for j in 4:
		var p:=Vector3(.14+j*.29,.73,1.27)
		_box(p,Vector3(.24,.145,.3),Color("e29539"))
		for k in 2: _box(p+Vector3(0,.08,k*.11-.07),Vector3(.14,.03,.036),VANILLA)

func _silo(detail:bool):
	_course(.14,2.45,.89,.89,WOOD)
	_course(2.45,3.38,1.17,.04,SLATE)
	if not detail: return
	for i in N:
		var d:=_ring(i)
		_pole(d*.89+Vector3.UP*.18,d*.89+Vector3.UP*2.47,.036,TIMBER,4)
	for y:float in [.31,1.2,2.21]: _pole(Vector3.UP*y,Vector3.UP*(y+.112),.94,STEEL,N)
	_pole(Vector3.DOWN*.21,Vector3.UP*.2,.97,STONE[0],N)
	for j in 5: _course(2.46+j*.17,2.63+j*.17,1.21-.21*j,.97-.21*j,SLATE,j)
	_pole(Vector3.UP*3.24,Vector3.UP*3.5,.134,GOLD)
	_window(Vector3(0,1.62,.89),Vector3.BACK)
	for x in [.4,.82]: _pole(Vector3(x,.03,.93),Vector3(x,2.46,.78),.046,WOOD[2])
	for i in 9: _box(Vector3(.61,.21+i*.25,.94-.015*i),Vector3(.51,.07,.082),CORD)
	_sack(Vector3(-.47,0,.93))
	_sack(Vector3(-.78,0,.72))

func structure_mesh(index:int,complete:bool,detail:bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if not complete:
		var r:=.82 if index==2 else 1.15
		for i in 4:
			var a:Vector3=POSTS[i]*r
			var b:Vector3=POSTS[(i+1)%4]*r
			_pole(a,b,.21,STONE[i])
			_pole(a,a+Vector3.UP*1.61,.071,TIMBER)
			_pole(a,b+Vector3.UP*1.43,.056,WOOD[2])
	elif index==0: _mill(detail)
	elif index==1: _bakery(detail)
	else: _silo(detail)
	return st.commit()
