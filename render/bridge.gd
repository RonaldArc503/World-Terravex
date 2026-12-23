extends RefCounted

const Craft=preload("res://render/hut_art.gd")
const PLANKS:=[Color("c1844c"),Color("ce9256"),Color("b47243"),Color("d79c61")]
const BEAM:=Color("77412d")
const CORD:=Color("eac37b")
const CHAR:=Color("30232a")
const SCORCHED:=Color("63362c")

# A missing cell cuts both adjoining spans. Leave loose ropes, blackened
# boards and splinters only on the surviving ends of a contiguous breach.
func _breach(wood:Craft,gaps:Dictionary,i:int,j:int,a:Vector3,b:Vector3) -> bool:
	var lost_a:=gaps.has(i)
	var lost_b:=gaps.has(j)
	if not lost_a and not lost_b: return false
	if lost_a and lost_b: return true
	var base:=b if lost_a else a
	var delta:=(a if lost_a else b)-base
	delta.y=0.
	var across:=delta.cross(Vector3.UP).normalized()
	var front:=base+delta*.09-Vector3.UP*.1
	wood._pole(front-across,front+across,.144,SCORCHED,5)
	for s in [-1.,1.]:
		var edge:Vector3=across*s*.88
		var near:=base+edge
		var tip:=near+delta*(.4 if s<0. else .29)
		wood._pole(near-Vector3.UP*.19,tip-Vector3.UP*.32,.13,CHAR,5)
		wood._pole(near-Vector3.UP*.32,near+Vector3.UP*.63,.098,SCORCHED,5)
		wood._pole(near+Vector3.UP*.53,tip+Vector3.UP*.27,.051,CHAR,4)
		wood._pole(tip+Vector3.UP*.27,tip-Vector3.UP*.14,.039,CHAR,4)
		wood._pole(tip-Vector3.UP*.1,tip-edge*(.54 if s<0. else .79)-Vector3.UP*.25,.107,CHAR,5)
	var loose:=base+delta*.19-across*.81-Vector3.UP*.22
	wood._pole(loose,loose+across*1.28+delta*.2-Vector3.UP*.62,.11,SCORCHED,5)
	# Broken grain along the ends reads at a greater distance than a decal.
	for k in 5:
		var root:=front+across*(k-2)*.33
		var length:=.26+.1*snappedf(sin((i+j)*3.+k*5.),.25)
		var tip:=root+delta*length+Vector3.UP*(.11 if k%2==0 else -.17)
		wood._pole(root,tip,.078,CHAR if k%2==0 else SCORCHED,4)
	return true

func _banner(wood:Craft,base:Vector3,cloth:Color):
	var top:=base+Vector3.UP*2.38
	wood._pole(base,top,.083,BEAM)
	wood._pole(top,top+Vector3.UP*.14,.12,Color("f7c547"))
	var a:=top-Vector3.UP*.07
	var b:=a+Vector3.RIGHT*.9-Vector3.UP*.16
	var c:=a-Vector3.UP*.67
	wood._tri(a,b,c,Vector3.BACK,cloth)
	wood._tri(a,c,b,Vector3.FORWARD,cloth)

# Pick against the same softened corners that are visible in the mesh.
# Foot traffic still checks the four-connected route one cell at a time.
static func surface_point(t,i:int) -> Vector3:
	var work=t.crossing.seaway
	if not work: return t.crossing.deck_point(t,i)
	var mid:Vector3=work.point(t,i)
	if i==0 or i==work.line.size()-1: return mid
	var left:Vector3=work.point(t,i-1)
	var right:Vector3=work.point(t,i+1)
	return mid.lerp((left+right)*.5,.46)

func build_seaway(t,towns) -> ArrayMesh:
	var work=t.crossing.seaway
	var gaps:Dictionary=t.crossing.gaps
	var wood:=Craft.new()
	wood.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length:int=work.line.size()-1
	var points:=PackedVector3Array()
	for j in length+1: points.append(surface_point(t,j))
	for side in 2:
		if side==1 and work.peer<0: continue
		var direction:=1 if side==0 else -1
		var first:=0 if side==0 else length
		var owner=t if side==0 else towns[work.peer]
		var flag:Color=owner.culture.livery
		if flag.a<.01: flag=Color("d79036")
		var lateral:=(points[first+direction]-points[first]).cross(Vector3.UP).normalized()
		if not gaps.has(first): _banner(wood,points[first]+lateral*.88,flag)
		var count:int=work.laid[side]
		for i in count:
			var index:=first+i*direction
			var a:=points[index]
			var b:=points[index+direction]
			if not gaps.is_empty() and _breach(wood,gaps,index,index+direction,a,b): continue
			var half:=(b-a).cross(Vector3.UP).normalized()
			for j in 4:
				var mid:=a.lerp(b,(j+.5)*.25)-Vector3.UP*.086
				var edge:=half*(1.02+.024*sin(index*3+j))
				wood._pole(mid-edge,mid+edge,.147,PLANKS[posmod(index*3+j*7,4)],5)
			for s in [-1.,1.]:
				var edge:Vector3=half*s*.89
				wood._pole(a+edge-Vector3.UP*.21,b+edge-Vector3.UP*.21,.143,BEAM,5)
				wood._pole(a+edge+Vector3.UP*.59,b+edge+Vector3.UP*.59,.072,CORD,4)
				if i%3==0 or i==count-1:
					var p:=a+edge
					var foot:=p
					foot.y=t.eco.map.water_at(p.x,p.z)-.4
					wood._pole(foot,p+Vector3.UP*.84,.112,BEAM)
					wood._pole(p+Vector3.UP*.76,p+Vector3.UP*.92,.135,flag)
					if i%6==0: wood._pole(foot,foot+Vector3.UP*.83,.29,Color("897867"))
		if not work.complete():
			# Exposed supports and stacked beams show the next bay.
			var i:=first+direction*count
			if gaps.has(i) or gaps.has(i+direction): continue
			var a:=points[i]
			var b:=points[i+direction]
			for s in [-1.,1.]:
				var edge:Vector3=(b-a).cross(Vector3.UP).normalized()*.68*s
				wood._pole(a+edge-Vector3.UP*.16,b+edge-Vector3.UP*.16,.108,BEAM)
				wood._pole(a+edge-Vector3.UP*.49,a+edge+Vector3.UP*.43,.12,PLANKS[side])
	return wood.st.commit()

func build(t) -> ArrayMesh:
	var wood:=Craft.new()
	wood.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span:Vector2i=t.crossing.span
	var gaps:Dictionary=t.crossing.gaps
	var z:int=t.crossing.row
	var water:float=t.eco.map.water_at(span.x,z)
	for x in range(span.x,span.y):
		var a:=surface_point(t,x-span.x)
		var b:=surface_point(t,x-span.x+1)
		if not gaps.is_empty() and _breach(wood,gaps,x-span.x,x-span.x+1,a,b): continue
		for j in 4:
			var mid:=a.lerp(b,(j+.5)*.25)
			var half:=Vector3.BACK*(1.06+.028*sin(x*3+j))
			var p:=mid-half-Vector3.UP*.083
			wood._pole(p,p+2.*half,.148,PLANKS[posmod(x*3+j*7,4)],5)
		for side in [-1.,1.]:
			var edge:Vector3=Vector3.BACK*side*.92
			wood._pole(a+edge-Vector3.UP*.18,b+edge-Vector3.UP*.18,.12,BEAM)
			wood._pole(a+edge+Vector3.UP*.72,b+edge+Vector3.UP*.72,.075,Color("b77246"))
			wood._pole(a+edge+Vector3.UP*.39,b+edge+Vector3.UP*.39,.035,CORD)
			if (x-span.x)%2==0 or x==span.y-1:
				var low:Vector3=a+edge
				low.y=minf(a.y,water)-.48
				wood._pole(low,a+edge+Vector3.UP*.9,.115,BEAM)
				wood._pole(a+edge+Vector3.UP*.62,a+edge+Vector3.UP*.76,.13,CORD)
				wood._pole(a+edge+Vector3.UP*.88,a+edge+Vector3.UP*.97,.12,Color("df9450"))
			if x==span.y-1:
				wood._pole(b+edge-Vector3.UP*.4,b+edge+Vector3.UP*.89,.11,BEAM)
				wood._pole(b+edge+Vector3.UP*.65,b+edge+Vector3.UP*.78,.12,CORD)
	return wood.st.commit()
