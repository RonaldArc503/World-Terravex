extends "res://render/village_art.gd"

const GOLD:=Color("f7be5b")
const RED:=Color("b94032")
const IRON:=Color("8fa8ae")
const DARK:=Color("52312b")

func _banner(at:Vector3,color:Color):
	_pole(at,at+Vector3.UP*2.48,.055,DARK)
	_pole(at+Vector3.UP*2.3,at+Vector3.UP*2.55,.077,GOLD)
	for i in 9:
		var p:=at+Vector3(.085+i*.1,2.03+.06*sin(i*.8),.062*sin(i*.62))
		_box(p,Vector3(.104,.56-.13*maxi(i-6,0),.052),color.lightened(.025*(i%4)))
		if i>1 and i<6:
			_box(p,Vector3(.11,.3-.11*absf(i-3.5),.069),GOLD)

func spring() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pole(Vector3.DOWN*.13,Vector3.UP*.045,.69,Color("5a5343"),12)
	_pole(Vector3.UP*.044,Vector3.UP*.075,.57,Color("329997"),12)
	_pole(Vector3.UP*.075,Vector3.UP*.082,.35,Color("337a8c"),12)
	for i in 15:
		var a:=TAU*i/15.
		var c:=Vector3(cos(a),0.,sin(a))*(.62+.05*sin(i*12.))
		_pole(c-Vector3.UP*.08,c+Vector3.UP*(.12+.06*(i%3)),.15+.02*(i%4),STONE[i%4],6)
		if i in [7,8,9,11,14]:
			var tip:=c*1.16+Vector3.UP*(.29+.13*(i%3))
			_pole(c,tip,.034,Color("83a152"),4)
			_pole(tip,tip+Vector3.UP*.11,.052,WOOD[2],5)
	for i in 3:
		_box(Vector3(.24-.17*i,.087,.14*i-.14),Vector3(.15,.009,.044),Color("a3ead7"))
	return st.commit()

func well() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pole(Vector3.DOWN*.22,Vector3.UP*.16,.72,STONE[1],12)
	_pole(Vector3.UP*.13,Vector3.UP*.45,.53,Color("3b9dae"),12)
	for row in 3:
		for i in 12:
			var a:float=(i+row*.5)*TAU/12.
			var d:=Vector3(cos(a),0,sin(a))
			var p:=d*.56+Vector3.UP*(.21+row*.159)
			var side:=d.cross(Vector3.UP)*.138
			_pole(p-side,p+side,.122,STONE[(i+row)%4],6)
	for sign_x in [-1.,1.]:
		var x:float=sign_x*.61
		_box(Vector3(x,.91,0),Vector3(.13,1.97,.13),WOOD[2])
		_box(Vector3(x,1.63,0),Vector3(.19,.14,.2),DARK)
		for j in 6:
			var start:=Vector3(sign_x*.98,1.63,(j-2.5)*.246)
			_tile(start,Vector3(0,2.12,start.z),.249,SLATE[j%3+1])
	_pole(Vector3(-.78,1.29,0),Vector3(.88,1.29,0),.073,DARK)
	for j in 5:
		var x:float=(j-2)*.048
		_pole(Vector3(x,1.29,0),Vector3(x+.041,1.29,0),.103,CORD)
	_pole(Vector3(0,1.23,.08),Vector3(0,.79,.08),.018,CORD)
	_pole(Vector3(0,.64,.08),Vector3(0,.91,.08),.145,WOOD[2],8)
	_pole(Vector3(0,.86,.08),Vector3(0,.9,.08),.155,IRON,8)
	_box(Vector3(.88,1.17,0),Vector3(.06,.32,.065),WOOD[1])
	_pole(Vector3(.88,1.04,0),Vector3(1.09,1.04,0),.04,GOLD)
	_box(Vector3(0,2.14,0),Vector3(.17,.1,1.58),TIMBER)
	return st.commit()

func tower(t:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var color:Color=t.culture.COLORS[maxi(0,t.culture.group)]
	for i in 4:
		var a:Vector3=POSTS[i]*.83
		var b:Vector3=POSTS[(i+1)%4]*.83
		_box(a,Vector3(.42,.62,.42),STONE[i])
		_pole(a,a+Vector3.UP*4.03,.113,WOOD[i],6)
		for j in 2:
			var from:=a+Vector3.UP*(.23+j*1.26)
			var to:=b+Vector3.UP*(.23+j*1.26)
			_pole(from,to,.079,WOOD[1])
			_pole(from,to+Vector3.UP*1.26,.067,WOOD[2])
			_pole(to,from+Vector3.UP*1.26,.062,WOOD[0])
		var top:=a*1.34+Vector3.UP*2.77
		var other:=b*1.34+Vector3.UP*2.77
		for j in 7:
			var picket:=top.lerp(other,j/7.)
			_pole(picket,picket+Vector3.UP*(.69 if j%2==0 else .53),.13,WOOD[(j+1)%3],5)
		_pole(top+Vector3.UP*.42,other+Vector3.UP*.42,.072,DARK)
	_box(Vector3(0,2.74,0),Vector3(2.21,.17,2.21),TIMBER)
	for i in 9:
		var width:=2.66-i*.26
		_box(Vector3(0,4.03+i*.12,0),Vector3(width,.15,width),SLATE[i%3+1] if i<8 else GOLD)
	for i in 2:
		var x:float=-.52+i*.46
		_pole(Vector3(x,-.16,1.22),Vector3(x,2.9,.85),.046,WOOD[1])
	for i in 9:
		_pole(Vector3(-.53,.15+i*.31,1.22-i*.041),Vector3(-.05,.15+i*.31,1.22-i*.041),.041,CORD)
	_banner(Vector3(0,3.72,0),color)
	for sign_x in [-1.,1.]:
		_box(Vector3(.49*sign_x,2.68,1.1),Vector3(.46,.79,.04),color)
		_box(Vector3(.49*sign_x,2.65,1.13),Vector3(.12,.49,.025),GOLD)
	return st.commit()

func yard(t:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin:=t.point(t.wards.yard)
	var color:Color=t.culture.COLORS[maxi(0,t.culture.group)]
	for x in range(-2,3):
		for z in range(-1,2):
			var cell:=t.point(t.wards.yard+Vector2i(x,z))-origin
			_box(cell-Vector3.UP*.16,Vector3(1.,.39,1.),Color("b58c5d").lightened(.026*posmod(x+z,3)))
			if z!=0 and x%2==0:
				for i in 12:
					var pos:=cell+Vector3.UP*.043+Vector3(cos(TAU*i/12.),0,sin(TAU*i/12.))*.375
					_box(pos,Vector3(.1,.02,.1),LINEN)
	for sign_x in [-1.,1.]:
		var c:=t.point(t.wards.yard+Vector2i(2*sign_x,-1))-origin+Vector3.FORWARD*.33
		_pole(c-Vector3.UP*.23,c+Vector3.UP*1.6,.082,TIMBER)
		_pole(c+Vector3.UP*.65,c+Vector3(.35,0,.21),.049,WOOD[1])
		for i in 5:
			var at:=c+Vector3(0,1.24,.069+i*.047)
			_pole(at,at+Vector3.BACK*.052,.49-i*.097,[TIMBER,LINEN,RED,LINEN,GOLD][i],12)
	for x in [-1.,1.]:
		_box(Vector3(x,.49,-1.27),Vector3(.14,1.24,.13),DARK)
	for y in [.37,.94]: _box(Vector3(0,y,-1.27),Vector3(2.24,.13,.14),WOOD[2])
	for j in 5:
		var x:=.14+j*.157
		_pole(Vector3(x,.18,-1.14),Vector3(x+.09,1.6,-1.14),.035,CORD)
		_pole(Vector3(x+.09,1.6,-1.14),Vector3(x+.12,1.88,-1.14),.065,IRON,4)
	_banner(Vector3(-.72,0,-1.22),color)
	for j in 2:
		var pos:=Vector3(-.46+j*.53,.47,-1.08)
		_pole(pos,pos+Vector3.BACK*.1,.31,DARK,8)
		_pole(pos+Vector3.BACK*.1,pos+Vector3.BACK*.15,.27,color,8)
		_pole(pos+Vector3.BACK*.15,pos+Vector3.BACK*.18,.099,GOLD,8)
	return st.commit()
