extends RefCounted

# Small indexed palettes, painted from back to front. Pixel coordinates start at top left.
const PALETTES := [
	["182c35","193d3d","21564b","2d7360","38896a","65aa66","a6c86c"],
	["172b38","203b49","25525d","306875","458382","70a293","98c596"],
	["22342f","26472d","355d2c","4b7929","6d982e","9eb936","d0d953"],
	["3f3326","684522","966321","be881b","dfa719","f5cb36","ffef88"],
	["4c292a","7f3825","ad4820","d56318","ee8a24","ffb63e","ffdc71"],
	["15383b","155143","19684a","248541","44a64b","81c351","ccdf63"],
	["24324a","31425c","3f5961","557572","78946e","aec364","d5de79"]
]
var rng:=RandomNumberGenerator.new()
var canvas:Image
var ink:Array[Color]=[]

func _start(w:int,h:int,palette:int,value:int):
	canvas=Image.create(w,h,false,Image.FORMAT_RGBA8)
	rng.seed=value
	ink.clear()
	for c in PALETTES[palette]:
		ink.append(Color(c))

func _dot(x:int,y:int,c:Color):
	if x>=0 and x<canvas.get_width() and y>=0 and y<canvas.get_height():
		canvas.set_pixel(x,y,c)

func _stroke(a:Vector2i,b:Vector2i,c:Color,thick:=1):
	var length:=maxi(1,maxi(absi(a.x-b.x),absi(a.y-b.y)))
	for j in length+1:
		var p:=Vector2i(Vector2(a).lerp(Vector2(b),float(j)/length).round())
		for k in thick:
			_dot(p.x+k,p.y,c)

func _tuft(x:int,y:int,r:int,level:int,tall:=.79):
	# Clusters of paired leaves break up both the outline and internal colour bands.
	for dy in range(-r,r+1):
		for dx in range(-r,r+1):
			var dist:=sqrt(dx*dx+dy*dy/(tall*tall))/r
			if dist>rng.randf_range(.84,1.09):
				continue
			var lum:=(-dy+dx*.44)/r + rng.randf_range(-.33,.31)
			var tone:=clampi(level+roundi(lum*1.46)-int(dist>.86),0,6)
			_dot(x+dx,y+dy,ink[tone])
	for i in r*2:
		var dx:=rng.randi_range(-r,r)
		var dy:=rng.randi_range(-r,0)
		if dx*dx+dy*dy>r*r: continue
		var tone:=clampi(level+rng.randi_range(0,2),0,6)
		_dot(x+dx,y+dy,ink[tone])
		_dot(x+dx+1,y+dy,ink[tone])
		if rng.randf()>.55: _dot(x+dx+1,y+dy-1,ink[mini(6,tone+1)])

func tree(palette:int,variant:int) -> Texture2D:
	_start(80,104,palette,154+palette*521+variant*62)
	var pine:=palette<2
	var bend:=rng.randi_range(-5,5)
	var wood:=[Color("312630"),Color("513631"),Color("75452d"),Color("996638"),Color("bb9055")]
	for i in 8:
		var x:=i+36
		_stroke(Vector2i(x,100),Vector2i(39+bend+i/3,31),wood[i/2])
		_stroke(Vector2i(40,91),Vector2i(rng.randi_range(30,49),rng.randi_range(99,103)),wood[i%4],2)
	if pine:
		for j in 10:
			var y:=84-j*8
			var r:=roundi(27-j*2.4)
			var x:=40+bend*j/10
			for k in 16:
				var length:=rng.randf_range(.36,1.)
				var dx:=roundi(r*length)*(-1 if k%2==0 else 1)
				var dy:=roundi((.16+length*.4)*r)+rng.randi_range(-4,1)
				var tone:=clampi(roundi(1.5+float(dx)/r)+rng.randi_range(-1,1),1,4)
				_stroke(Vector2i(x,y-10),Vector2i(x+dx,y+dy),ink[1],2)
				for part in 5:
					var t:=part*.23
					_tuft(x+roundi(dx*t),y-8+roundi((dy+8)*t),maxi(3,roundi((1.0-t*.52)*r*.34)),tone+int(part==4),.94)
		_stroke(Vector2i(40+bend,13),Vector2i(40+bend,2),ink[3],2)
	else:
		for j in 11:
			var end:=Vector2i(40+rng.randi_range(-27,27),rng.randi_range(35,63))
			for k in 4:
				_stroke(Vector2i(38+k,90-j),end+Vector2i(k,0),wood[k])
		var lobes:Array[Vector3i]=[]
		for j in 25:
			var a:=j*2.4
			var dist:=sqrt(j/25.)*26.
			var pos:=Vector3i(40+roundi(cos(a)*dist),42+roundi(sin(a)*dist*1.09),rng.randi_range(10,15))
			lobes.append(pos)
			_tuft(pos.x,pos.y,pos.z,1)
		lobes.sort_custom(func(a,b):return a.y>b.y)
		for p in lobes:
			var base:=clampi(roundi(3.0+(43-p.y)*.061+(p.x-40)*.033),1,5)
			_tuft(p.x,p.y,p.z,base)
			for i in 14:
				var dx:=rng.randi_range(-p.z+2,p.z-2)
				var dy:=rng.randi_range(-p.z+2,p.z-2)
				if dx*dx+dy*dy>p.z*p.z: continue
				_tuft(p.x+dx,p.y+dy,rng.randi_range(3,6),clampi(base+roundi(-dy*.14)+rng.randi_range(-1,0),1,5))
	return ImageTexture.create_from_image(canvas)

func shrub(palette:int) -> Texture2D:
	_start(36,26,palette,142+palette)
	for j in 18:
		var dx:=rng.randi_range(-12,12)
		var y:=rng.randi_range(6,19)+absi(dx)/4
		_tuft(18+dx,y,rng.randi_range(4,7),clampi(5-y/5,1,5))
	return ImageTexture.create_from_image(canvas)

func meadow(kind:int) -> Texture2D:
	_start(24,16,2,1244+kind)
	for j in 27:
		var x:=rng.randi_range(1,22)
		var y:=rng.randi_range(5,14)
		_stroke(Vector2i(x,15),Vector2i(x+rng.randi_range(-3,3),y),ink[rng.randi_range(2,6)])
	if kind>0:
		var petal:Color=[Color.WHITE,Color("fffce4"),Color("ffbe21"),Color("cd9fff"),Color("ff6946")][kind]
		for i in 5:
			var x:=rng.randi_range(2,21)
			var y:=rng.randi_range(2,10)
			_stroke(Vector2i(x,14),Vector2i(x,y),ink[3])
			_dot(x-1,y,petal)
			_dot(x+1,y,petal)
			_dot(x,y-1,petal)
			_dot(x,y+1,petal)
			_dot(x,y,Color("e17c21"))
	return ImageTexture.create_from_image(canvas)

func sprout() -> Texture2D:
	_start(13,16,2,0)
	_stroke(Vector2i(2,14),Vector2i(10,14),Color("523128"))
	_stroke(Vector2i(4,13),Vector2i(8,13),Color("ba733d"))
	_stroke(Vector2i(6,12),Vector2i(6,7),ink[3],2)
	_stroke(Vector2i(6,9),Vector2i(1,5),ink[4],2)
	_stroke(Vector2i(6,8),Vector2i(10,3),ink[5],3)
	_stroke(Vector2i(6,7),Vector2i(10,2),ink[6],2)
	return ImageTexture.create_from_image(canvas)

func animal(rabbit:bool) -> Texture2D:
	_start(32,24,0,0)
	var fur:=Color("e67326") if not rabbit else Color("d9bca0")
	var shade:=Color("a54422") if not rabbit else Color("967174")
	var dark:=Color("362633")
	var white:=Color("ffedc5")
	if not rabbit:
		for i in 12:
			var y:=10+roundi(i*.5)
			_stroke(Vector2i(i,y-3),Vector2i(i,y+2),white if i<4 else fur)
	else:
		_stroke(Vector2i(8,13),Vector2i(8,16),white,4)
	for x in [11,20]:
		_stroke(Vector2i(x,18),Vector2i(x,23),dark,3)
	for x in range(10,25):
		var d:=roundi(pow((x-17)*.19,2))
		_stroke(Vector2i(x,10+d),Vector2i(x,20-d),shade)
		_stroke(Vector2i(x,10+d),Vector2i(x,17-d),fur)
	for x in [19,25]:
		_stroke(Vector2i(x,9),Vector2i(x-2,1 if rabbit else 4),dark,3)
		_stroke(Vector2i(x+1,9),Vector2i(x,2 if rabbit else 5),fur,2)
	for y in range(8,17):
		_stroke(Vector2i(19,y),Vector2i(28,y),white if y>13 else fur)
	_stroke(Vector2i(26,10),Vector2i(26,12),dark,2)
	_stroke(Vector2i(29,13),Vector2i(29,14),dark,2)
	return ImageTexture.create_from_image(canvas)

# Small silhouettes share the legacy fox/rabbit atlas proportions.
func wild(kind:int) -> Texture2D:
	if kind<2: return animal(kind==1)
	_start(32,24,0,0)
	var fur:=Color(["ae652f","747c8d","774634","ccaf86"][kind-2])
	var sun:=Color(["eda44e","b0b4bb","a26a46","f6dbac"][kind-2])
	var shade:=Color(["794431","4b4a60","4a3030","82645a"][kind-2])
	var dark:=Color("2c2331")
	var white:=Color("fff0c8")
	var low:=kind==4
	var long_neck:=kind in [2,5]
	var y:=12 if long_neck else 14
	# Hooves, shadowed rear legs, back, flank and sunlit ridge.
	for x in [9,20,6,17]:
		_stroke(Vector2i(x,y+2),Vector2i(x-1,21),shade if x%2 else fur,2)
		_stroke(Vector2i(x-1,22),Vector2i(x,22),dark)
	if kind==3:
		_stroke(Vector2i(8,13),Vector2i(2,19),shade,3)
		_stroke(Vector2i(7,12),Vector2i(1,17),fur,2)
	else: _stroke(Vector2i(5,y-1),Vector2i(3,y-4),shade if low else white,2)
	for x in range(4,23):
		var d:=roundi(pow((x-13)*.169,2))
		var up:=y+d-(6 if low else 4)
		_stroke(Vector2i(x,up),Vector2i(x,y+5-d),shade)
		_stroke(Vector2i(x,up+1),Vector2i(x,y+3-d),fur)
		_stroke(Vector2i(x,up+1),Vector2i(x,up+2),sun)
	if kind==2:
		for x in [7,10,14,17]:
			_dot(x,10+x%3,white)
	if low:
		for x in range(9,22,2): _stroke(Vector2i(x,9),Vector2i(x-2,6),shade,2)
	var head:=7 if long_neck else 12
	_stroke(Vector2i(18,y),Vector2i(22,head),fur,5)
	_stroke(Vector2i(21,y+1),Vector2i(24,head+2),sun,2)
	for x in [21,25]:
		_stroke(Vector2i(x,head),Vector2i(x-2,head-4),dark,3)
		_stroke(Vector2i(x,head),Vector2i(x-1,head-3),sun,2)
		if long_neck:
			var horn:=white if kind==2 else shade
			_stroke(Vector2i(x+1,head-2),Vector2i(x-3,1),horn,1)
			if kind==2: _stroke(Vector2i(x,4),Vector2i(x+1,1),horn)
	for i in range(19,28):
		_stroke(Vector2i(i,head-1),Vector2i(i,head+5),shade)
		_stroke(Vector2i(i,head-1),Vector2i(i,head+3),fur)
		_dot(i,head-1,sun)
	_stroke(Vector2i(26,head+3),Vector2i(30,head+4),sun if low else white,3)
	_stroke(Vector2i(25,head+1),Vector2i(25,head+2),dark,2)
	_dot(25,head+1,white)
	_stroke(Vector2i(30,head+2),Vector2i(30,head+3),dark,2)
	if low: _stroke(Vector2i(28,head+5),Vector2i(29,head+2),white)
	if kind==5: _stroke(Vector2i(25,head+5),Vector2i(25,head+8),shade,2)
	return ImageTexture.create_from_image(canvas)
