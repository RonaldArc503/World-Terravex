extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Basin=preload("res://world/basin.gd")
const POSTS:=[Vector3(-.84,0,-.84),Vector3(.84,0,-.84),Vector3(.84,0,.84),Vector3(-.84,0,.84)]
const WOOD:=[Color("865033"),Color("75422d"),Color("aa6b3d"),Color("613c2a")]
const STRAW:=[Color("c28b3b"),Color("cd9e4b"),Color("e2b857"),Color("f6cf6c"),Color("b37e3a")]
const STONE:=[Color("95877a"),Color("736961"),Color("b29f87"),Color("88736a")]
const CORD:=Color("eac185")
var rng:=RandomNumberGenerator.new()
var st:=SurfaceTool.new()

func _tri(a:Vector3,b:Vector3,c:Vector3,normal:Vector3,tint:Color):
	st.set_color(tint)
	st.set_normal(normal)
	st.add_vertex(a)
	if (c-a).cross(b-a).dot(normal)>0.:
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(c)
		st.add_vertex(b)

func _pole(start:Vector3,end:Vector3,r:float,tint:Color,sides:=6):
	var axis:=(end-start).normalized()
	var u:=axis.cross(Vector3.RIGHT if absf(axis.y)>.85 else Vector3.UP).normalized()
	var v:=axis.cross(u)
	for i in sides:
		var a:=TAU*i/sides
		var b:=TAU*(i+1)/sides
		var x:=(u*cos(a)+v*sin(a))*r
		var y:=(u*cos(b)+v*sin(b))*r
		var normal:=(x+y).normalized()
		_tri(start+x,start+y,end+y,normal,tint)
		_tri(start+x,end+y,end+x,normal,tint)
		_tri(start,start+y,start+x,-axis,tint.lightened(.085))
		_tri(end,end+x,end+y,axis,tint.lightened(.085))

func _rock(pos:Vector3,size:float):
	_pole(pos,pos+Vector3.UP*size*.9,size,STONE[rng.randi()%4],5)

func _footings(h:Town.Hut,world:Basin,progress:float):
	for i in 4:
		var p:Vector3=POSTS[i]
		var q:Vector3=POSTS[(i+1)%4]
		var foot:=world.height(h.base.x+p.x,h.base.z+p.z)-h.base.y
		_pole(p+Vector3.UP*(foot-.18),p+Vector3.UP*.39,.067,WOOD[0])
		if h.stage==0:
			_pole(p+Vector3.UP*.32,q+Vector3.UP*.32,.019,CORD,4)
			_pole(p+Vector3.UP*.3,p+Vector3.UP*.38,.08,Color("e77745"))
		if progress<=i*.25: continue
		for j in 6:
			var at:=p.lerp(q,j/6.)
			var soil:=world.height(h.base.x+at.x,h.base.z+at.z)-h.base.y
			_pole(at+Vector3.UP*minf(-.12,soil-.1),at+Vector3.UP*.11,.218,STONE[rng.randi()%4],5)
		_pole(p+Vector3.UP*.16,q+Vector3.UP*.16,.112,WOOD[1])
	if progress>=1.:
		for j in 10:
			var x:=(j-4.5)*.165
			_pole(Vector3(x,.135,-.9),Vector3(x,.135,.94),.105,WOOD[j%3])
		var low:=world.height(h.base.x,h.base.z+1.28)-h.base.y
		for j in 5:
			var x:=(j-2)*.17
			_pole(Vector3(x,.19,.91),Vector3(x,low+.045,1.45),.099,WOOD[j%3])

func _frame(progress:float):
	for i in 4:
		if progress<=i*.25: break
		var p:Vector3=POSTS[i]
		_pole(p,p+Vector3.UP*1.55,.099,WOOD[1])
		_pole(p+Vector3.UP*1.22,p+Vector3.UP*1.39,.113,CORD)
	if progress<1.: return
	for side:float in [-1.,1.]:
		_pole(Vector3(.84*side,1.42,-1.),Vector3(.84*side,1.42,1.),.094,WOOD[0])
		_pole(Vector3(-1.,1.4,.84*side),Vector3(1.,1.4,.84*side),.081,WOOD[2])
	for z in [-.91,0.,.91]:
		for side:float in [-1.,1.]:
			_pole(Vector3(1.12*side,1.22,z),Vector3(-.1*side,2.48,z),.089,WOOD[2])
	_pole(Vector3(0.,2.36,-1.24),Vector3(0.,2.36,1.24),.1,WOOD[1])

func _walls(progress:float,accent:Color):
	for i in floori(progress*9.):
		var y:=.29+i*.138
		_pole(Vector3(-.89,y,-.84),Vector3(.89,y,-.84),.087,WOOD[i%3])
		for side:float in [-1.,1.]:
			_pole(Vector3(side*.84,y,-.91),Vector3(side*.84,y,.91),.088,WOOD[(i+1)%3])
			_pole(Vector3(side*.93,y,.85),Vector3(side*.38,y,.85),.084,WOOD[i%3])
	if progress<1.: return
	for z in [.86,-.86]:
		for i in 7:
			var x:=.82-i*.115
			_pole(Vector3(-x,1.49+i*.123,z),Vector3(x,1.49+i*.123,z),.085,WOOD[1+i%2])
	for side:float in [-1.,1.]:
		_pole(Vector3(.36*side,.2,.91),Vector3(.36*side,1.46,.91),.075,WOOD[1])
	for i in 9:
		var x:=(i-4)*.076
		_pole(Vector3(x,.21,.73),Vector3(x,1.4,.73),.056,Color("302328"),4)
		_pole(Vector3(x,1.2+absf(x)*.31,.98),Vector3(x,1.44,.98),.058,accent,4)
	_pole(Vector3(-.44,1.47,1.),Vector3(.44,1.47,1.),.056,CORD)
	_pole(Vector3(0.,1.74,.98),Vector3(0.,1.77,1.02),.128,accent)
	_pole(Vector3(0.,1.74,1.03),Vector3(0.,1.77,1.06),.067,CORD,4)

func _roof(progress:float,tiles:=Color.TRANSPARENT):
	for side:float in [-1.,1.]:
		for layer in 4:
			if progress<=layer*.25: break
			for j in 23:
				var z:=(j-11)*.109
				var run:=1.23-layer*.297+rng.randf_range(-.048,.048)
				var height:=2.46-run*.995+layer*.047
				var tip:=Vector3(side*run,height,z)
				var tint:Color=STRAW[(rng.randi()%3+layer/2)%5]
				if tiles.a>0.: tint=tiles.lightened(rng.randf_range(.02,.19))
				tint.a=.5
				_pole(tip,tip+Vector3(-.45*side,.445,0.),.108,tint)
				_pole(tip+Vector3(.08*side,.048,0.),tip+Vector3(-.18*side,.32,0.),.019,tint.lightened(.25),4)
		if progress>=1.:
			for z in [-.81,.81]:
				_pole(Vector3(side*1.24,1.38,z),Vector3(0.,2.76,z),.035,WOOD[0],5)
	if progress>=1.:
		_pole(Vector3(0.,2.72,-1.31),Vector3(0.,2.72,1.31),.108,WOOD[0])
		for z in [-1.13,0.,1.13]:
			_pole(Vector3(0.,2.72,z-.051),Vector3(0.,2.72,z+.051),.123,CORD)

func build(h:Town.Hut,world:Basin,id:int,culture:Town.Culture=null,era:=0) -> ArrayMesh:
	rng.seed=world.world_seed+id
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var amount:=float(h.stage)
	if h.stage<4: amount+=floorf(h.labor*4./Town.LABOR[h.stage])*.25
	_footings(h,world,minf(1.,amount))
	if amount>1.: _frame(minf(1.,amount-1.))
	var style:=culture.style if culture else 0
	var cloth:Color=culture.livery.darkened(.25) if style>0 else (Color("cb552d") if id==0 else Color("338577"))
	cloth.a=.5
	if amount>2.: _walls(minf(1.,amount-2.),cloth)
	if amount>3.: _roof(minf(1.,amount-3.),cloth.darkened(.2) if style==2 or era>=2 else Color.TRANSPARENT)
	if amount>=4. and era>=1:
		for side in [-1.,1.]:
			_pole(Vector3(.9*side,.05,1.04),Vector3(.9*side,1.51,1.04),.071,WOOD[1])
		if era>=2:
			_pole(Vector3(-.96,1.53,1.13),Vector3(.96,1.53,1.13),.085,cloth)
		if era==3:
			for j in 6: _rock(Vector3(-.46,1.97+.16*j,-.5),.19)
	if amount>=4. and style>0:
		for side in [-1.,1.]:
			_pole(Vector3(1.22*side,1.34,1.29),Vector3(0.,2.75,1.29),.079,cloth)
			_pole(Vector3(.81*side,1.53,1.29),Vector3(0.,2.38,1.29),.038,CORD)
	var left:=h.delivered-h.used
	var y:=world.height(h.base.x-.76,h.base.z+1.16)-h.base.y
	for i in mini(6,left.x):
		var p:=Vector3(-.77,y+.085+(i/2)*.128,1.1+(i%2)*.155)
		_pole(p-Vector3.RIGHT*.34,p+Vector3.RIGHT*.34,.081,WOOD[i%3])
	y=world.height(h.base.x+.8,h.base.z+1.16)-h.base.y
	for i in mini(4,left.y):
		_rock(Vector3(.65+.2*(i%2),y+(i/2)*.114,1.09+.11*(i/2)),.14)
	return st.commit()

func basket(count:int) -> ArrayMesh:
	rng.seed=62
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5: _pole(Vector3(0.,i*.064,0.),Vector3(0.,i*.064+.067,0.),.235+i*.019,WOOD[2-i%2])
	for i in mini(10,count):
		var p:=Vector3(sin(i*2.4)*.18,.31+i*.012,cos(i*2.4)*.18)
		_pole(p,p+Vector3.UP*.088,.083,Color("ee5036") if i%2==0 else Color("ecae44"))
	return st.commit()
