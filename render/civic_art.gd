extends "res://render/village_art.gd"

# All civic works share the building shader and sit in the terrain's coordinates.
const GOLD:=Color("f3c45d")
const ROCK:=Color("887b73")
const MARBLE:=Color("dbcca5")

func hearth() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pole(Vector3.DOWN*.13,Vector3.UP*.06,.49,Color("4c332b"),10)
	for i in 11:
		var a:=i*TAU/11.
		var at:=Vector3(cos(a),0,sin(a))*.46
		_pole(at-Vector3.UP*.19,at+Vector3.UP*(.16+.03*(i%3)),.16,STONE[i%4],5)
	for i in 6:
		var a:=i*TAU/6.
		var at:=Vector3(cos(a),0,sin(a))*.35
		_pole(at+Vector3.UP*.09,-at*.27+Vector3.UP*.54,.081,WOOD[i%3],5)
		_pole(at*.62+Vector3.UP*.09,at*.63+Vector3.UP*.16,.109,Color("ff742e"))
	return st.commit()

func idol(t:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var linen:Color=Color(t.culture.livery.darkened(.18),.5)
	var faith:=t.culture.faith
	_box(Vector3(0,.04,0),Vector3(1.23,.48,1.23),ROCK)
	_box(Vector3(0,.32,0),Vector3(1.06,.13,1.06),MARBLE)
	_box(Vector3(0,.54,0),Vector3(.85,.34,.85),ROCK.lightened(.22))
	_box(Vector3(0,.72,0),Vector3(.99,.11,.99),MARBLE)
	_box(Vector3(0,.51,.44),Vector3(.61,.24,.04),TIMBER)
	for i in 5:
		_box(Vector3((i-2)*.105,.51,.47),Vector3(.05,.13-.04*(i%2),.03),GOLD)
	for side in [-1.,1.]:
		_box(Vector3(.145*side,.84,.06),Vector3(.24,.16,.43),ROCK)
	for band in 5:
		var width:=.66-band*.048
		_box(Vector3(0,.95+band*.113,0),Vector3(width,.12,width*.86),MARBLE.darkened(.04*(band%2)))
	_box(Vector3(0,1.48,0),Vector3(.55,.11,.52),GOLD)
	_box(Vector3(0,1.72,0),Vector3(.65,.39,.48),MARBLE)
	_box(Vector3(0,1.89,0),Vector3(.86,.14,.56),linen)
	_box(Vector3(0,1.52,-.24),Vector3(.65,.78,.13),linen.darkened(.25))
	_box(Vector3(0,1.76,.26),Vector3(.16,.38,.04),linen)
	_box(Vector3(0,2.16,0),Vector3(.46,.48,.45),MARBLE.lightened(.19))
	for side in [-1.,1.]:
		_box(Vector3(side*.11,2.18,.23),Vector3(.079,.057,.024),TIMBER)
		_box(Vector3(side*.24,2.08,0),Vector3(.08,.36,.3),ROCK)
		_box(Vector3(side*.4,1.68,0),Vector3(.19,.34,.31),MARBLE)
		_box(Vector3(side*.4,1.58,.19),Vector3(.18,.24,.33),MARBLE.lightened(.13))
	_box(Vector3(0,2.1,.24),Vector3(.075,.115,.06),MARBLE)
	_box(Vector3(0,2.36,0),Vector3(.61,.16,.6),GOLD)
	_pole(Vector3(.4,.8,.31),Vector3(.4,2.47,.31),.045,TIMBER)
	_pole(Vector3(.4,2.23,.31),Vector3(.4,2.46,.31),.104,GOLD)
	# Distinct silhouettes for a sun disk, antlered crown, stele and blue wave.
	match faith:
		0:
			_pole(Vector3(0,2.5,-.28),Vector3(0,2.5,-.16),.408,GOLD,10)
			for i in 7:
				var v:=Vector3(cos(i*PI/6.),sin(i*PI/6.),0.)
				var p:=Vector3(0,2.5,-.22)
				_pole(p+v*.34,p+v*.56,.048,GOLD,4)
		1:
			for side in [-1.,1.]:
				_pole(Vector3(side*.15,2.42,0),Vector3(side*.41,2.73,0),.067,TIMBER)
				for i in 2:
					var p:=Vector3(side*(.27+i*.14),2.57+i*.11,0)
					_pole(p,p+Vector3.UP*.19,.061,GOLD)
		2:
			_box(Vector3(0,2.57,0),Vector3(.46,.29,.51),ROCK)
			_box(Vector3(0,2.77,0),Vector3(.27,.14,.28),MARBLE)
		3:
			for i in 6:
				_box(Vector3((i-2.5)*.083,2.43+.09*sin(i),0),Vector3(.09,.23,.45),Color("267a88"))
	return st.commit()

func pier(t:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c:=t.culture.dock
	var from:=t.point(c)
	var map:=t.eco.map
	var delta:=map.shoreline(c.x,c.y)-from.x
	var direction:=signf(delta)
	var deck:=map.water_at(c.x,c.y)-from.y+.44
	var reach:=absf(delta)+2.15
	if t.port.Coast.is_sea(map):
		# The sea pier is modelled along +X then rotated toward its berth.
		var water:=t.port.berth(t)
		var distance:=minf(3.,Vector2(c).distance_to(water))
		reach=distance-.91
		delta=.78
		direction=1.
		deck=map.water_at(water.x,water.y)-from.y+.44
	var count:=ceili(reach/.24)
	var step:=reach/count
	var pivot:=absf(delta)+.16
	var cloth:Color=Color(t.culture.livery.darkened(.18),.5)
	for i in count:
		var length:=(i+.5)*step
		var y:=lerpf(.115,deck,clampf(length/pivot,0.,1.))
		var width:=2.39 if length>pivot else 1.43
		_box(Vector3(length*direction,y,0),Vector3(step+.01,.11,width),WOOD[(i+2)%3].lightened(.17))
		for side in [-1.,1.]:
			_box(Vector3(length*direction,y+.061,(width*.5-.2)*side),Vector3(.039,.026,.046),TIMBER)
	for side in [-1.,1.]:
		_pole(Vector3(0,.014,.53*side),Vector3(pivot*direction,deck-.1,.53*side),.099,TIMBER)
		_pole(Vector3(pivot*direction,deck-.1,.81*side),Vector3(reach*direction,deck-.1,.81*side),.105,TIMBER)
		var start:=Vector3((pivot+.14)*direction,deck+.45,side*1.04)
		var end:=Vector3((reach-.17)*direction,deck+.45,side*1.04)
		for at in [start,end]:
			_pole(at+Vector3.DOWN*1.64,at+Vector3.UP*.14,.111,TIMBER)
			_pole(at,at+Vector3.UP*.11,.126,CORD)
		_pole(start,start.lerp(end,.5)+Vector3.DOWN*.16,.026,CORD,4)
		_pole(start.lerp(end,.5)+Vector3.DOWN*.16,end,.026,CORD,4)
	var flag:=Vector3((reach-.17)*direction,deck,-1.04)
	_pole(flag,flag+Vector3.UP*1.96,.049,TIMBER)
	for i in 5:
		var pos:=flag+Vector3((i+.55)*.14*direction,1.61-.054*sin(i),.052*cos(i))
		_box(pos,Vector3(.146,.49-.17*(i/4),.058),cloth if i!=1 else GOLD)
	for i in 2:
		var pos:=Vector3(direction*(reach-.42-.46*i),deck+.055,.62)
		_pole(pos,pos+Vector3.UP*.39,.216,WOOD[2],8)
		for y in [.08,.29]: _pole(pos+Vector3.UP*y,pos+Vector3.UP*(y+.04),.225,TIMBER,8)
	return st.commit()
