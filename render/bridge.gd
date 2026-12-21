extends RefCounted

const Craft=preload("res://render/hut_art.gd")
const PLANKS:=[Color("c1844c"),Color("ce9256"),Color("b47243"),Color("d79c61")]
const BEAM:=Color("77412d")
const CORD:=Color("eac37b")

func build(t) -> ArrayMesh:
	var wood:=Craft.new()
	wood.st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span:Vector2i=t.crossing.span
	var z:int=t.crossing.row
	var water:float=t.eco.map.water_at(span.x,z)
	for x in range(span.x,span.y):
		var a:Vector3=t.point(Vector2i(x,z))
		var b:Vector3=t.point(Vector2i(x+1,z))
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
