extends "res://render/watch_art.gd"

# Local X runs along the curtain wall. Positive Z faces the incoming road.
const ASHLAR:=[Color("8d8078"),Color("b4a392"),Color("d0bc9f"),Color("b9ac9e"),Color("aa9889"),Color("cbb89e")]
const MORTAR:=Color("695e58")
const CAP:=Color("e2cba6")
const METAL:=Color("364048")
const BRASS:=Color("efaf48")

func _masonry(pos:Vector3,width:float,depth:float,rows:int,seed_id:int):
	_box(pos+Vector3.UP*rows*.145,Vector3(width-.08,rows*.29,depth-.06),MORTAR)
	for j in rows:
		var n:=2 if j%2 else 1
		if width>1.4: n+=1
		var step:=width/n
		for i in n:
			var col:Color=ASHLAR[posmod(seed_id+13*i+j*7+int(j>3),6)]
			var q:=pos+Vector3((i+.5)*step-width*.5,j*.29+.145,0.)
			_box(q,Vector3(step-.022,.268,depth+.032*sin(j*1.43+i+seed_id)),col)

func _standard(x:float,y:float,z:float,tint:Color):
	var s:=signf(z)
	_box(Vector3(x,y+.05,z),Vector3(.72,.085,.084),BRASS)
	for j in 7:
		var u:=absf(j-3.)/3.
		_box(Vector3(x+(j-3)*.078,y-.4+.12*u,z),Vector3(.08,.88-.24*u,.07),tint.lightened(.05*(j%2)))
		_box(Vector3(x+(j-3)*.078,y-.32,z+s*.046),Vector3(.078,.39-.33*u,.04),Color("ffdb86"))

func _tower(x:float,y:float,stone:bool,tint:Color,far:bool):
	var foot:=Vector3(x,y-.46,0.)
	var h:=4.35 if stone else 3.72
	if far:
		_box(foot+Vector3.UP*h*.5,Vector3(1.48,h,1.5),ASHLAR[4] if stone else WOOD[0])
		_box(Vector3(x,y+h-.36,0),Vector3(1.84,.46,1.85),tint)
		return
	if stone: _masonry(foot,1.53,1.78,15,int(x))
	else:
		_box(foot+Vector3.UP*1.85,Vector3(1.31,3.7,1.41),DARK)
		for j in 6:
			_box(foot+Vector3((j-2.5)*.235,1.85,0),Vector3(.218,3.7,1.5),WOOD[j%4])
	for sign_x in [-1.,1.]:
		for sign_z in [-1.,1.]:
			_box(foot+Vector3(sign_x*.683,h*.5,sign_z*.79),Vector3(.25,h,.28),ASHLAR[2] if stone else WOOD[0])
	for sign_z in [-1.,1.]:
		_box(foot+Vector3(0,1.74,sign_z*.91),Vector3(.16,.64,.08),Color("282328"))
		_box(foot+Vector3(0,2.12,sign_z*.93),Vector3(.53,.14,.18),CAP if stone else WOOD[2])
		_standard(x,y+h-.53,sign_z*.97,tint)
	var rim:=y+h-.46
	_box(Vector3(x,rim-.05,0),Vector3(1.93,.23,2.04),CAP if stone else WOOD[1])
	_box(Vector3(x,rim+.12,0),Vector3(1.75,.16,1.91),MORTAR if stone else WOOD[0])
	for a in [-1.,0.,1.]:
		for b in [-1.,0.,1.]:
			if a==0. and b==0.: continue
			if stone:
				_box(Vector3(x+a*.679,rim+.41,b*.74),Vector3(.48,.51,.52),ASHLAR[1])
				_box(Vector3(x+a*.679,rim+.69,b*.74),Vector3(.52,.1,.59),CAP)
			else:
				_box(Vector3(x+a*.67,rim+.47,b*.69),Vector3(.12,.92,.12),WOOD[1])
	if not stone:
		for i in 7:
			_box(Vector3(x,rim+.93+i*.124,0),Vector3(2.18-.285*i,.17,2.24-.29*i),SLATE[1+i%3])
	if x<0: _banner(Vector3(x,rim+(0. if stone else 1.62),0),tint)

func _section(x:int,y:float,stone:bool,far:bool):
	if far:
		_box(Vector3(x,y+.86,0),Vector3(1.02,2.6,.72),ASHLAR[1] if stone else WOOD[0])
	elif stone:
		_masonry(Vector3(x,y-.64,0),1.,.83,10,x)
		_box(Vector3(x,y+2.28,0.),Vector3(1.,.17,1.02),CAP)
		_box(Vector3(x,y+2.61,0.),Vector3(.61,.54,.86),ASHLAR[posmod(x,6)])
		_box(Vector3(x,y+2.92,0.),Vector3(.68,.13,.97),CAP)
		_box(Vector3(x,y+1.79,-.75),Vector3(1.,.14,.76),WOOD[posmod(x,4)])
		if x%2==0: _pole(Vector3(x,y+.65,-.34),Vector3(x,y+1.8,-1.),.088,DARK,4)
	else:
		for j in 4:
			var p:=Vector3(x+(j-1.5)*.25,y-.46,0)
			var h:=2.56+sin(float(j+5*x)*2.37)*.13
			_pole(p,p+Vector3.UP*h,.163,WOOD[posmod(3*x+j,4)],5)
			for k in 3:
				_pole(p+Vector3.UP*(h+k*.093),p+Vector3.UP*(h+k*.093+.094),.135-k*.043,Color("e2b273"),5)
		for height in [.46,1.63]:
			_box(Vector3(x,y+height,.145),Vector3(1.,.15,.139),DARK)
			_box(Vector3(x,y+height,.224),Vector3(.086,.086,.04),IRON)

# Reuse the timber posts, stone courses and distant silhouettes on both axes.
# Bake turns into the same surface as the wing, without a node per metre.
var turn:=Transform3D.IDENTITY
var bending:=false

func _tri(a:Vector3,b:Vector3,c:Vector3,normal:Vector3,tint:Color):
	if bending: super._tri(turn*a,turn*b,turn*c,turn.basis*normal,tint)
	else: super._tri(a,b,c,normal,tint)

func _lintel(at:Vector3,width:float,stone:bool):
	_box(at+Vector3.UP*2.24,Vector3(width,.38,.84),MORTAR if stone else DARK)
	_box(at+Vector3.UP*2.47,Vector3(width,.12,.94),CAP if stone else WOOD[2])
	for j in roundi(width):
		_box(at+Vector3(j+.5-width*.5,2.68,0),Vector3(.55,.36,.72),ASHLAR[1] if stone else WOOD[1])

func _link(t:Town,g:Dictionary,far:bool,height:float):
	var axis:=t.works.side(g)
	var stone:bool=g.level==2
	var points:=PackedVector3Array()
	for c in g.link:
		var d:=Vector2(c-g.cell)
		points.append(Vector3(d.dot(Vector2(axis)),t.point(c).y-height,d.dot(Vector2(g.face))))
	for i in range(1,points.size()-1):
		var at:=points[i]
		var before:Vector3=(at-points[i-1])*Vector3(1,0,1)
		var after:Vector3=(points[i+1]-at)*Vector3(1,0,1)
		var corner:=before!=after
		var along:=after if not corner else before
		var basis:=Basis(along,Vector3.UP,along.cross(Vector3.UP))
		turn=Transform3D(basis,at-along*i)
		bending=true
		if g.link[i] in g.over:
			_lintel(Vector3(i,0.,0.),1.04,stone)
		elif g.level==0:
			_box(Vector3(i,.29,0),Vector3(.21,1.46,.21),WOOD[0])
			_box(Vector3(i,.65,0),Vector3(1.02,.115,1.02 if corner else .11),WOOD[2])
		elif corner:
			_box(Vector3(i,1.,0),Vector3(1.06,3.06,1.06),ASHLAR[4] if stone else WOOD[0])
			_box(Vector3(i,2.58,0),Vector3(1.18,.18,1.18),CAP if stone else WOOD[2])
		else:
			_section(i,0.,stone,far)
		bending=false
	# Square corner posts close the half-cell where a thin palisade turns.
	for i in [0,points.size()-1]:
		var j:int=1 if i==0 else i-1
		if i!=0 and g.level==0: continue
		if i==0 and points[i].z==points[j].z: continue
		var p:Vector3=points[i]
		var h:=2.47 if stone else (2.13 if g.level else .72)
		_box(p+Vector3.UP*(h-.47)*.5,Vector3(1.01,h+.47,1.01),ASHLAR[3] if stone else WOOD[1])
		_box(p+Vector3.UP*h,Vector3(1.07,.14,1.07),CAP if stone else WOOD[2])

func build_wall(t:Town,g:Dictionary,far:bool,portal:=true) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint:Color=Color(t.culture.livery.darkened(.18),.5)
	var stone:bool=g.level==2
	var axis:=t.works.side(g)
	var height:=t.point(g.cell).y
	for i in range(-g.left,g.right+1):
		if absi(i)<2: continue
		var y:=t.point(g.cell+axis*i).y-height
		if g.level==0:
			_box(Vector3(i,y+.29,0),Vector3(.21,1.46,.21),WOOD[0])
			_box(Vector3(i,y+.65,0),Vector3(1.,.115,.11),WOOD[2])
		elif absi(i)==2 and portal: _tower(i,y*.45,stone,tint,far)
		elif g.damaged and i==(3 if g.right>=3 else -3):
			_box(Vector3(i,y+.3,0),Vector3(1.,1.35,.88),MORTAR)
			for j in 6: _rock(Vector3(i+sin(j*2.)*.48,y,.47+j*.14),.24)
		else: _section(i,y,stone,far)
	if g.has("link"): _link(t,g,far,height)
	if g.level==0:
		for j in 4: _box(Vector3(.8,.12+j*.21,.7),Vector3(1.26,.197,.24),WOOD[j])
		return st.commit()
	if not portal:
		_lintel(Vector3.ZERO,3.1,stone)
		for x in [-1.46,1.46]:
			_box(Vector3(x,1.,0.),Vector3(.19,2.4,.81),ASHLAR[3] if stone else TIMBER)
		return st.commit()
	_box(Vector3(0,2.75,0),Vector3(3.12,1.02,1.32),MORTAR if stone else DARK)
	if far: return st.commit()
	if stone:
		_masonry(Vector3(0,2.25,0),3.08,1.39,4,9)
		for i in range(-1,2):
			_box(Vector3(i,3.56,0),Vector3(.58,.47,1.34),ASHLAR[2])
			_box(Vector3(i,3.81,0),Vector3(.65,.12,1.43),CAP)
	else:
		for i in 12: _box(Vector3((i-5.5)*.226,2.76,0),Vector3(.208,1.,1.39),WOOD[i%4])
		for i in 5: _box(Vector3(0,3.26+i*.135,0),Vector3(3.22,.15,1.98-i*.36),SLATE[i%3+1])
	for s in [-1.,1.]:
		_box(Vector3(0,2.27,s*.74),Vector3(3.06,.18,.14),TIMBER)
		for x in [-1.,1.]:
			_pole(Vector3(x*1.29,1.69,s*.7),Vector3(x*.69,2.27,s*.7),.116,CAP if stone else WOOD[2],4)
			_box(Vector3(x*1.22,1.11,s*.48),Vector3(.16,2.41,.22),DARK)
		_standard(0.,3.19,s*.8,tint)
	return st.commit()

func grille(far:bool) -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-5,6):
		_box(Vector3(i*.218,1.21,0),Vector3(.108,2.29,.11),METAL)
		if not far:
			_box(Vector3(i*.218,.04,0),Vector3(.06,.21,.066),IRON)
	for y in [.36,1.12,1.94]:
		_box(Vector3(0,y,0),Vector3(2.49,.14,.148),DARK)
		if not far:
			for j in range(-2,3):
				_box(Vector3(j*.436,y,0),Vector3(.076,.082,.18),BRASS)
	return st.commit()
