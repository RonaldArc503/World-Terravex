extends "res://render/village_art.gd"

const PLANKS:=[Color("603324"),Color("91432a"),Color("c67b42"),Color("9c512c"),Color("e2ab62")]
const CREAM:=Color("ffe5ab")
const SEA:=Color("80d5da")
const GILT:=Color("f6b33e")

# In local space, the bow points down the positive Z axis.
func _rib(i:int,j:int,side:float) -> Vector3:
	var u:=(i-6.)/6.
	var arc:=pow(absf(u),2.5)
	var width:=.055+(.825-.08*u)*(1.-arc)
	return Vector3(side*width*(.48+.13*j),-.24+j*.18+arc*(.28+.07*u),2.03*u)

func hull(t:Town,stage:int) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint:Color=t.culture.COLORS[t.culture.group]
	for i in 12:
		var lo:=_rib(i,1,-1.)
		var hi:=_rib(i+1,1,1.)
		if i%2==0:
			for side in [-1.,1.]:
				_pole(_rib(i,0,side),_rib(i,4,side),.056,TIMBER,4)
		_box((lo+hi)*.5+Vector3.UP*.14,Vector3(maxf(.12,hi.x-lo.x),.07,.325),PLANKS[2+i%2])
		for side in [-1.,1.]:
			for j in mini(stage+1,4):
				var color:Color=tint if j==3 else PLANKS[j]
				var a:=_rib(i,j,side)
				var b:=_rib(i+1,j,side)
				var c:=_rib(i+1,j+1,side)
				var d:=_rib(i,j+1,side)
				var normal:Vector3=(d-a).cross(b-a).normalized()*side
				_face(a,b,c,d,normal,color)
				_pole(d,c,.044 if j==3 else .019,PLANKS[4] if j==3 else TIMBER,5)
				if j==3 and i%2==0:
					_box(a.lerp(d,.42),Vector3(.093,.079,.075),GILT)
	if stage>=2:
		for i in [3,6,9]:
			var size:=absf(_rib(i,3,1.).x)
			_box(Vector3(0.,.365,(i-6)*.334),Vector3(size*1.94,.085,.28),PLANKS[4])
		for side in [-1.,1.]:
			var v:=Vector3(0,.42,1.98*side)
			_pole(v,v+Vector3(0,.55,.16*side),.096,PLANKS[1])
			_pole(v+Vector3(0,.39,.12*side),v+Vector3(0,.49,.16*side),.105,GILT)
	return st.commit()

func _cloth(u:float,v:float) -> Vector3:
	var edge:=1.04-.38*v
	return Vector3(u*edge+.14*v,1.05+1.79*v+.16*u,.38+.36*(1.-u*u)*sin(.25+v*2.55)-u*.26)

func rig(t:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint:Color=t.culture.COLORS[t.culture.group]
	_pole(Vector3(0,.32,.32),Vector3(0,3.43,.32),.063,TIMBER)
	for v in [0.,1.]:
		_pole(_cloth(-1.1,v),_cloth(1.1,v),.049,PLANKS[2])
	for side in [-1.,1.]:
		_pole(Vector3(0,.91,side*2.05),Vector3(0,3.16,.32),.018,CORD,4)
	for i in 14:
		for j in 12:
			var u:=i/7.-1.
			var v:=j/12.
			var motif:=absi(2*i-13)+absi(2*j-11)
			var color:=CREAM if i%2 else Color("efcb89")
			if j in [0,11] or i in [0,13] or motif<=6: color=tint
			if motif==2 or (j==1 and i not in [0,13]): color=GILT
			_face(_cloth(u,v),_cloth(u+1./7.,v),_cloth(u+1./7.,v+1./12.),_cloth(u,v+1./12.),Vector3(.2,.3,1.).normalized(),color)
	for i in 6:
		_box(Vector3(-.076-i*.126,3.24+.052*sin(i*1.3),.32+.048*cos(i)),Vector3(.13,.28-.027*i,.045),tint if i!=1 else GILT)
	_pole(Vector3(0,3.41,.32),Vector3(0,3.51,.32),.096,GILT)
	return st.commit()

func oars() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_x in [-1.,1.]:
		var edge:=Vector3(sign_x*.61,.13,0)
		var blade:=Vector3(sign_x*1.57,-.46,-.22)
		_pole(edge,blade,.044,PLANKS[2])
		_pole(blade,blade+Vector3(sign_x*.28,-.18,-.07),.112,PLANKS[4],5)
	return st.commit()

func wake() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		for i in 14:
			var p:=Vector3(side*(.56+.092*i),.065,.95-.31*i)
			_box(p,Vector3(.13,.022,.21),SEA if i%3 else Color("e7fff9"))
			if i%2==1: _box(p+Vector3(.21*side,.01,-.1),Vector3(.08,.025,.083),CREAM)
	return st.commit()

func net() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=Vector3(1.38,.06,-.25)
	_pole(Vector3(.62,.47,-.7),center,.025,CORD)
	for i in 12:
		var a:=center+Vector3(cos(i*PI/6.),0,sin(i*PI/6.))*.54
		var b:=center+Vector3(cos((i+1)*PI/6.),0,sin((i+1)*PI/6.))*.54
		_pole(a,b,.035,CORD,4)
		_pole(a,center-(b-center),.017,SEA,4)
		if i%3==0: _box(a,Vector3(.115,.14,.115),CLAY[2])
	return st.commit()

func cargo(trading:bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var base:=Vector3(.31-i*.62,.38,.96)
		if trading:
			for j in 4:
				_box(base+Vector3.UP*(.06+j*.122),Vector3(.54,.109,.62),PLANKS[1+j%2])
			for x in [-.16,.16]: _box(base+Vector3(x,.26,0),Vector3(.056,.49,.642),CORD)
		else:
			_pole(base,base+Vector3.UP*.34,.295,PLANKS[2],8)
			_pole(base+Vector3.UP*.30,base+Vector3.UP*.36,.312,GILT,8)
			for j in 3:
				var fish:=base+Vector3((j-1)*.14,.4,0.)
				_pole(fish-Vector3.BACK*.17,fish+Vector3.BACK*.17,.078,SEA,5)
				_box(fish+Vector3.BACK*.19,Vector3(.105,.12,.08),Color("488483"))
	return st.commit()
