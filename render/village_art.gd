extends "res://render/hut_art.gd"

const Field=preload("res://simulation/cropland.gd")
const TIMBER:=Color("603422")
const LINEN:=Color("ead198")
const CLAY:=[Color("9f4028"),Color("c05c30"),Color("d8763a"),Color("c14f27")]
const SLATE:=[Color("265052"),Color("356567"),Color("427979"),Color("4a8782")]

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3,tint:Color):
	_tri(a,b,c,normal,tint)
	_tri(a,c,d,normal,tint)

func _box(center:Vector3,size:Vector3,tint:Color):
	var a:=center-size*.5
	var x:=Vector3.RIGHT*size.x
	var y:=Vector3.UP*size.y
	var z:=Vector3.BACK*size.z
	var b:=a+x+y+z
	_face(a,a+x,a+x+y,a+y,Vector3.FORWARD,tint)
	_face(a,a+y,a+y+z,a+z,Vector3.LEFT,tint)
	_face(a,a+z,a+x+z,a+x,Vector3.DOWN,tint)
	_face(b,b-x,b-x-y,b-y,Vector3.BACK,tint)
	_face(b,b-y,b-y-z,b-z,Vector3.RIGHT,tint)
	_face(b,b-z,b-x-z,b-x,Vector3.UP,tint.lightened(.06))

func _tile(start:Vector3,end:Vector3,width:float,col:Color):
	col.a=.5
	var z:=Vector3.BACK*width*.5
	var t:=Vector3.DOWN*.085
	var n:=(end-start).cross(z).normalized()
	if n.y<0.: n=-n
	_face(start-z,start+z,end+z,end-z,n,col)
	_face(start-z,start+z,start+z+t,start-z+t,Vector3.RIGHT*signf(start.x),col.darkened(.22))
	for side:float in [-1.,1.]:
		var a:=start+z*side
		var b:=end+z*side
		_face(a,b,b+t,a+t,Vector3.BACK*side,col.darkened(.12))

func _sack(p:Vector3):
	_pole(p,p+Vector3.UP*.28,.18,Color("c99755"),7)
	_pole(p+Vector3.UP*.28,p+Vector3.UP*.36,.136,LINEN)
	_pole(p+Vector3.UP*.36,p+Vector3.UP*.42,.067,TIMBER)
	_pole(p+Vector3.UP*.42,p+Vector3.UP*.48,.09,LINEN)

func silhouette(h:Town.Hut,town:Town) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size:Vector2i=town.Plan.SIZES[h.kind]
	var x:=size.x*.44
	var z:=size.y*.44
	var wall:=(1.42 if h.kind==Town.SHELTER else 2.)*minf(1.,(h.stage+.5)/3.)
	_box(Vector3(0.,wall*.5-.1,0.),Vector3(x*2.,wall+.2,z*2.),LINEN if h.kind in [Town.HOUSE,Town.LODGE] else WOOD[1])
	if h.stage>=3:
		var roof:Color=Color(town.culture.livery.darkened(.32),.5) if town.culture.style==2 else (STRAW[2] if h.kind in [Town.SHELTER,Town.LODGE] else CLAY[2])
		for side in [-1.,1.]:
			_tile(Vector3(side*(x+.18),wall,0),Vector3(0,wall+1.16,0),z*2.+.4,roof)
			_tri(Vector3(-x,wall,z*side),Vector3(x,wall,z*side),Vector3(0,wall+1.16,z*side),Vector3.BACK*side,LINEN)
	return st.commit()

func _turret(color:Color):
	var base:=Vector3(-.85,3.,-.53)
	_box(base,Vector3(.92,2.4,.92),LINEN)
	for i in 4:
		var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)
		_box(base+axis*.47+Vector3.UP*.68,Vector3(.25,.48,.25),Color("472832"))
		var post:=base+axis*.46+axis.cross(Vector3.UP)*.46
		_pole(post-Vector3.UP*.78,post+Vector3.UP*1.3,.083,TIMBER)
	_box(base+Vector3.UP*1.13,Vector3(1.15,.14,1.15),CORD)
	for layer in 5:
		var side:=1.5-.26*layer
		_box(base+Vector3.UP*(1.28+.17*layer),Vector3(side,.18,side),color.lightened(layer*.05))
	_pole(base+Vector3.UP*2.,base+Vector3.UP*2.39,.071,CORD)
	_pole(base+Vector3.UP*2.32,base+Vector3.UP*2.51,.13,Color("ffe16a"))

func structure(h:Town.Hut,id:int,town:Town) -> ArrayMesh:
	rng.seed=id*74+town.eco.map.world_seed
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var granary:=h.kind==Town.GRANARY
	var shed:=h.kind==Town.DEPOT
	var lodge:=h.kind==Town.LODGE
	var cottage:=h.kind==Town.HOUSE
	var era:=town.tech.era()
	var variant:=(id+town.number)%3
	var style:=town.culture.style
	var trim:Color=town.culture.livery.darkened(.32) if style>0 else Color("26716b")
	trim.a=.5
	var plaster:=Color("ead19e") if id%2==1 else Color("ddac82")
	if cottage:
		plaster=[Color("f6d59b"),Color("d29b71"),Color("f6e6c3")][variant]
	var x:=1.69 if lodge else 1.19
	var z:=.74 if shed else 1.19
	var floor_y:=.49 if granary else .14
	var wall_y:=1.75 if shed else 2.1
	if cottage and era>=2 and variant==2: wall_y+=.53
	var peak:=wall_y+(.67 if shed else 1.38)
	if cottage: peak+=[-.22,.23,.04][variant]
	var work:=floorf(h.progress()*16.)*.25
	var corners:=[Vector3(-x,0,-z),Vector3(x,0,-z),Vector3(x,0,z),Vector3(-x,0,z)]
	for i in 4:
		var a:Vector3=corners[i]
		var b:Vector3=corners[(i+1)%4]
		_pole(a-Vector3.UP*.37,a+Vector3.UP*.38,.066,TIMBER)
		if work<1.: _pole(a+Vector3.UP*.3,b+Vector3.UP*.3,.026,CORD,4)
		if work<=i*.25: continue
		for j in 7:
			if granary and j not in [0,3]: continue
			_box(a.lerp(b,j/7.)+Vector3.UP*(floor_y*.5-.17),Vector3(.37,floor_y+.36,.37),STONE[rng.randi()%4])
		if work>1.+i*.25:
			_box(a+Vector3.UP*(wall_y*.5),Vector3(.18,wall_y,.18),TIMBER)
			_box(a+Vector3.UP*(wall_y-.23),Vector3(.21,.1,.21),CORD)
	if work>=1.:
		for j in 12:
			_box(Vector3(0,floor_y,-z+(j+.5)*z/6.),Vector3(x*2.+.26,.14,z/6.),WOOD[j%3])
		if granary:
			for j in 3: _box(Vector3(0,.37-j*.15,z+.18+j*.16),Vector3(.88,.15,.21),WOOD[j])
	if work>=2.:
		for side:float in [-1.,1.]:
			_box(Vector3(x*side,wall_y,0),Vector3(.19,.16,z*2.+.5),WOOD[1])
			_box(Vector3(0,wall_y,z*side),Vector3(x*2.+.4,.18,.16),TIMBER)
			for depth in [-z,0.,z]:
				_pole(Vector3(side*(x+.21),wall_y-.15,depth),Vector3(0,peak,depth),.075,WOOD[1])
		_box(Vector3(0,peak,0),Vector3(.16,.15,z*2.+.46),TIMBER)
	var walls:=clampf(work-2.,0.,1.)
	if walls>0.:
		for j in floori(10.*walls):
			var height:=(wall_y-floor_y)*.1
			var y:=floor_y+(j+.5)*height
			var col:Color=LINEN if lodge else (plaster if cottage else WOOD[(j%3)])
			_box(Vector3(0,y,-z),Vector3(2.*x,.99*height,.135),col)
			for side:float in [-1.,1.]:
				if not shed or j<3:
					_box(Vector3(x*side,y,0),Vector3(.144,height*.99,z*2.),col)
				if not shed:
					_box(Vector3((x+.44)*.5*side,y,z),Vector3(x-.44,height*.99,.12),col)
	if walls>=1.:
		for side:float in [-1.,1.]:
			_tri(Vector3(-x,wall_y,side*z),Vector3(x,wall_y,side*z),Vector3(0,peak,side*z),Vector3.BACK*side,LINEN if lodge or cottage else WOOD[1])
			for offset:float in [-.87,.87]:
				_pole(Vector3(x*side,floor_y,offset*z),Vector3(x*side,wall_y,0.),.07,TIMBER,5)
		if not shed:
			_box(Vector3(0,(floor_y+wall_y)*.5,z-.08),Vector3(.91,wall_y-floor_y,.14),Color("322029"))
			for side:float in [-1.,1.]:
				_box(Vector3(side*.46,(floor_y+wall_y)*.5,z+.075),Vector3(.135,wall_y-floor_y,.126),TIMBER)
			if granary:
				_box(Vector3(0,wall_y+.26,z+.07),Vector3(.71,.76,.09),Color("853b27"))
				_pole(Vector3(0,wall_y-.02,z+.14),Vector3(0,wall_y+.53,z+.14),.032,CORD)
				for j in 3:
					for dx in [-.18,.18]:
						_pole(Vector3(0,wall_y+.07+j*.14,z+.15),Vector3(dx,wall_y+.22+j*.14,z+.15),.045,Color("ffd16b"))
			if lodge or cottage:
				var spacing:=1.04 if lodge else .85
				for dx in [-spacing,spacing]:
					_box(Vector3(dx,1.28,z+.09),Vector3(.69,.74,.12),TIMBER)
					_box(Vector3(dx,1.28,z+.16),Vector3(.48,.56,.06),Color("ffbf56"))
					_box(Vector3(dx,1.28,z+.2),Vector3(.056,.6,.076),WOOD[1])
					_box(Vector3(dx,1.28,z+.2),Vector3(.54,.06,.076),WOOD[1])
		var palette:Array=SLATE if shed else (STRAW if lodge else CLAY)
		if cottage:
			if era==0 or (era==1 and variant==0): palette=STRAW
			elif variant==2 or (era==3 and variant==0): palette=SLATE
		if style==2: palette=[trim.darkened(.18),trim,trim.lightened(.12),trim.lightened(.2)]
		for side:float in [-1.,1.]:
			for layer in floori((work-3.)*4.):
				var u:=layer*.25
				var v:=u+.293
				for j in 11:
					var depth:=(j-5)*(z+.28)/5.5
					var eave:=Vector3(side*(x+.31),wall_y-.065,depth)
					var ridge:=Vector3(0,peak+.11,depth)
					var start:=eave.lerp(ridge,u)+Vector3.UP*(layer*.027+rng.randf_range(-.015,.015))
					_tile(start,eave.lerp(ridge,v)+Vector3.UP*layer*.027,(z+.28)/5.5+.01,palette[rng.randi()%palette.size()])
	if work>=4.:
		_pole(Vector3(0,peak+.2,-z-.42),Vector3(0,peak+.2,z+.42),.12,TIMBER)
		if style>0:
			for side in [-1.,1.]:
				for end in [-1.,1.]:
					var eave:=Vector3(side*(x+.29),wall_y,(z+.31)*end)
					var ridge:=Vector3(0.,peak+.16,(z+.31)*end)
					_pole(eave,ridge,.095,trim if style==1 else TIMBER)
					_pole(eave+Vector3.UP*.075,ridge+Vector3.UP*.08,.042,CORD)
				if lodge or cottage:
					_box(Vector3(side*(x-.06),wall_y*.53,z+.145),Vector3(.114,wall_y,.1),trim)
			if lodge or cottage:
				var crest:=Vector3(0.,wall_y+.54,z+.17)
				_pole(crest,crest+Vector3.BACK*.095,.325,trim,4)
				_pole(crest+Vector3.BACK*.1,crest+Vector3.BACK*.14,.163,CORD,6)
			if style==2 and lodge: _turret(trim)
		if lodge:
			for i in 8: _box(Vector3(.86,2.57+i*.18,-.63),Vector3(.44,.18,.44),STONE[i%4])
			_box(Vector3(.86,3.97,-.63),Vector3(.59,.15,.59),TIMBER)
			for i in 4: _box(Vector3(-.33+i*.22,1.97,z+.17),Vector3(.22,.36,.065),trim if i%2 else trim.lightened(.25))
		if cottage:
			if era>=1:
				var flue:=Vector3(-.68,peak-.48,-.61)
				_box(flue,Vector3(.36,1.65,.39),STONE[1])
				_box(flue+Vector3.UP*.85,Vector3(.49,.17,.5),TIMBER)
				for side in [-1.,1.]:
					_pole(Vector3(0,wall_y,z+.14),Vector3(side*.53,wall_y+.59,z+.14),.066,TIMBER)
			if era>=2 and variant!=1:
				var width:=1.25 if variant==0 else .67
				_box(Vector3(0,1.91,1.49),Vector3(width*2.,.13,.67),trim)
				for side in [-1.,1.]:
					_box(Vector3(side*(width-.09),.94,1.71),Vector3(.1,1.92,.11),WOOD[1])
				for i in 7:
					_box(Vector3((i-3)*width*.282,1.8,1.79),Vector3(width*.28,.15,.095),CORD if i%2 else trim)
			if era>=2 and variant==1:
				_box(Vector3(.42,2.46,1.26),Vector3(.31,.46,.18),TIMBER)
				_box(Vector3(.42,2.46,1.36),Vector3(.22,.32,.04),Color("ffcd63"))
			if era==3:
				for side in [-1.,1.]:
					for j in 6:
						_box(Vector3(side*(x+.015),.32+.23*j,z),Vector3(.21,.21,.28),STONE[j%4])
					_box(Vector3(side*.92,.23,1.44),Vector3(.66,.32,.48),STONE[1])
			for side in [-.86,.86]:
				_box(Vector3(side,.87,z+.19),Vector3(.67,.19,.28),WOOD[0])
				for i in 5:
					_box(Vector3(side+(i-2)*.126,.99,z+.23),Vector3(.136,.15,.14),Color("589133"))
					_box(Vector3(side+(i-2)*.13,1.08+.035*(i%2),z+.27),Vector3(.093,.098,.097),Color("ffcb48") if i%2 else Color("cf4233"))
		if granary:
			for i in mini(6,ceili(town.grain/7.)):
				_sack(Vector3((.73+.36*(i%2))*(-1 if i%4<2 else 1),.03,z+.17+(i/4)*.3))
	var piles:=town.stock if shed and work>=4. else h.delivered-h.used
	var pos:=Vector3(-.66,.26,0) if shed and work>=4. else Vector3(-.77,.1,z+.19)
	for j in mini(16,ceili(piles.x*.5)):
		var a:=pos+Vector3(j%4*.243,j/4*.21,0)
		_pole(a-Vector3.BACK*.49,a+Vector3.BACK*.68,.118,WOOD[j%3])
		_pole(a+Vector3.BACK*.68,a+Vector3.BACK*.69,.084,CORD)
	for j in mini(12,piles.y):
		_rock(Vector3(.45+j%3*.26,.22+j/6*.25,.11+(j/3%2)*.36 if shed else z+.14),.16)
	return st.commit()

func plot(f:Field) -> ArrayMesh:
	rng.seed=719+f.crop
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wet:=f.stage==Field.GROWING
	var soil:=Color("603824") if wet else Color("8b5432")
	if f.stage!=Field.RAW:
		_box(Vector3(0,-.108,0),Vector3(3.87,.214,2.79),soil.darkened(.17))
	for side:float in [-1.,1.]:
		for x in [-1.92,1.92]:
			_pole(Vector3(x,-.21,side*1.38),Vector3(x,.46,side*1.38),.064,TIMBER)
		_pole(Vector3(side*1.92,.24,-1.38),Vector3(side*1.92,.24,1.38),.049,WOOD[2])
		_pole(Vector3(side*1.92,.23,1.38),Vector3(side*.88-.35,.23,1.38),.042,WOOD[2])
	_pole(Vector3(-1.92,.32,-1.38),Vector3(1.92,.32,-1.38),.05,WOOD[1])
	for row in 9:
		var x:=(row-4)*.394
		if f.stage==Field.RAW: continue
		_box(Vector3(x,.014,0.),Vector3(.307,.072,2.64),soil.lightened(.13+rng.randf()*.08))
		for col in 14:
			var z:=(col-6.5)*.18
			var p:=Vector3(x+rng.randf_range(-.081,.081),.045,z+rng.randf_range(-.04,.04))
			if f.stage==Field.SOWN: _box(p,Vector3(.06,.038,.06),CORD)
			elif f.stage==Field.FALLOW: _pole(p,p+Vector3.UP*.116,.018,STRAW[row%4],3)
	if f.stage>=Field.SOWN:
		var at:=Vector3(1.59,0,-1.11)
		_pole(at,at+Vector3.UP*1.24,.057,TIMBER)
		_pole(at+Vector3(-.37,.87,0),at+Vector3(.37,.87,0),.046,WOOD[1])
		_box(at+Vector3.UP*.77,Vector3(.38,.39,.24),Color("b74429"))
		_pole(at+Vector3.UP*.96,at+Vector3.UP*1.22,.156,CORD)
		_pole(at+Vector3.UP*1.18,at+Vector3.UP*1.24,.29,STRAW[0])
		_pole(at+Vector3.UP*1.24,at+Vector3.UP*1.36,.17,STRAW[2])
	return st.commit()

# Reuse a tuft for every planting station. Transform variation is deterministic
# so a reloaded field has the same rows, silhouettes and cut edge.
func stalks(f:Field,stand:MultiMesh):
	var stage:=floorf(f.progress()*7.)/7.
	if f.stage not in [Field.GROWING,Field.RIPE] or stage<=0.:
		stand.visible_instance_count=0
		return
	rng.seed=109+f.crop
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var p:=Vector3(-.103+i*.066,0.,-.062 if i%2==1 else .044)
		var height:=stage*rng.randf_range(.63,.91)
		var tip:=p+Vector3(rng.randf_range(-.086,.086),height,rng.randf_range(-.055,.073))
		var ripe:=smoothstep(.54,1.,stage)
		var ear:=Color("f2b332") if f.crop%2!=1 else Color("db8034")
		var green:=Color("57ad25") if f.crop%2!=1 else Color("a2bf34")
		var color:=green.lerp(ear,ripe)
		_pole(p,tip,.025,color,3)
		for dx in [-.113,.113]:
			var mid:=p.lerp(tip,.45)
			var end:=mid+Vector3(dx,.8*height,.068)
			var normal:=(end-mid).cross(Vector3.BACK).normalized()
			_face(mid,mid+Vector3.BACK*.091,end,end-Vector3.BACK*.03,normal,color.lightened(.14))
		if stage>.61:
			var top:=tip+Vector3(.047,.19,.013)
			_pole(tip,top,.058,Color("bdc849").lerp(ear,ripe).lightened(.06*i),4)
			_pole(top,top+Vector3(.048,.09,.0),.018,Color("ffe788"),3)
	stand.mesh=st.commit()
	if stand.instance_count>0: return
	stand.instance_count=9*15
	for row in 9:
		for col in 15:
			var at:=Vector3((row-4)*.394+rng.randf_range(-.035,.035),.05,(col-7)*.175+rng.randf_range(-.017,.017))
			var basis:=Basis(Vector3.UP,rng.randf_range(-.37,.37)).scaled(Vector3(1.,rng.randf_range(.87,1.18),1.))
			stand.set_instance_transform(row*15+col,Transform3D(basis,at))
