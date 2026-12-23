extends RefCounted

# Small indexed palettes, painted from back to front. Pixel coordinates start at top left.
const PALETTES := [
	["233d40","29504e","306359","417965","57926b","79a775","a6bf7b"],
	["25394b","294b56","345d66","427673","5a8c83","78a297","99b69a"],
	["33422e","3f582f","526c36","6c863e","89a34c","a4b85a","c1cb70"],
	["53432e","735931","927033","ae8b3c","c9a549","deb85c","eaca76"],
	["56382f","7b4930","975936","b7723a","c98c44","ddab62","ecc585"],
	["233f3c","2b5546","376d50","4b8554","679b5a","8aaf62","b6c77a"],
	["304351","375660","486a67","60836b","7d9c72","a0b677","c1ca8b"]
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

# A lobe has a single shadow, a broad plane of light and a broken rim.
# Neighbouring pixels share the same edge instead of independent speckles.
func _tuft(x:int,y:int,r:int,level:int,tall:=.76):
	var seed_phase:=rng.randf()*TAU
	for dy in range(-r,r+1):
		for dx in range(-r,r+1):
			var u:=float(dx)/r
			var v:=dy/(r*tall)
			var lobe:=sin(floor(dx*.48)*1.44+seed_phase)+cos(floor(dy*.54)*1.72-seed_phase)
			var d:=u*u+v*v-lobe*.152
			if d>1.: continue
			var light:=-v+u*.36+lobe*.145
			var tone:=level+int(light>.41)-int(light<-.48)
			if v>.28 and d>.73: tone-=1
			_dot(x+dx,y+dy,ink[clampi(tone,0,6)])
	for i in r/3:
		var dx:=rng.randi_range(-r+1,r-1)
		var dy:=rng.randi_range(-r/2,0)
		var c:=ink[mini(6,level+1)]
		_stroke(Vector2i(x+dx-1,y+dy),Vector2i(x+dx+1,y+dy-1),c,2)

func tree(palette:int,variant:int) -> Texture2D:
	_start(80,104,palette,154+palette*521+variant*62)
	var pine:=palette<2
	var bend:=rng.randi_range(-5,5)
	var wood:=[Color("423136"),Color("5a4035"),Color("79533d"),Color("956d4e")]
	if palette==6: wood=[Color("634e46"),Color("846959"),Color("ab967b"),Color("ceb999")]
	for i in 7:
		_stroke(Vector2i(37+i,100),Vector2i(39+bend+i/3,26),wood[i/2])
		_stroke(Vector2i(38+i,92),Vector2i(29+i*4,rng.randi_range(99,103)),wood[i/2],2)
	if pine:
		# Each whorl consists of drooping lateral branches and a shorter front fan.
		for j in 8:
			var y:=81-j*10+variant*3
			var r:=(27-j*3) if palette==0 else (23-j*2)
			var x:=40+bend*j/8
			for k in [-1,1]:
				var span:=roundi(r*rng.randf_range(.79,1.08))
				var end:=Vector2i(x+k*span,y+4)
				_stroke(Vector2i(x,y-9),end,wood[1],2)
				for i in range(4,-1,-1):
					var t:=i*.25
					var dx:=roundi(k*t*span)
					var dy:=roundi(-9+t*14)+rng.randi_range(-2,2)
					var level:=2+int(k>0)+int(j>=5)+int(i==4)-int(j==0)
					_tuft(x+dx,y+dy,maxi(4,roundi((1.-t*.36)*(r*.26+2.))),level,.93)
					if i>=2:
						var tip:=Vector2i(x+dx,y+dy)
						_stroke(tip,tip+Vector2i(k*3,rng.randi_range(4,8)),ink[level],3)
			_tuft(x+variant*3-2,y-1,maxi(4,r/3),3+int(j>=5),1.)
		_stroke(Vector2i(40+bend,14),Vector2i(40+bend,1),ink[4],2)
	else:
		var width:float=[0.,0.,1.,.85,1.04,.94,.76][palette]
		var lobes:Array[Vector3i]=[]
		for row in 4:
			var count:int=[3,4,3,2][row]
			for j in count:
				var dx:=(j-(count-1)*.5)*(17.+variant*1.6)
				var x:=40+roundi(dx*width)+rng.randi_range(-5,5)+bend*row/4
				var y:=61-row*15+rng.randi_range(-7,7)+roundi(absf(dx)*.19)
				var r:=rng.randi_range(11,15)-int(row==3)*2
				x=clampi(x,r+2,77-r)
				y=maxi(y,r+2)
				var fork:=Vector2i(39+bend/2,83-row*8)
				var elbow:=Vector2i((x+fork.x)/2,y+13)
				_stroke(fork,elbow,wood[0],4)
				_stroke(elbow,Vector2i(x,y),wood[1],3)
				_stroke(fork+Vector2i.RIGHT*2,elbow+Vector2i.RIGHT*2,wood[2],2)
				lobes.append(Vector3i(x,y,r))
		lobes.sort_custom(func(a,b):return a.y>b.y)
		for l in lobes: _tuft(l.x,l.y+3,l.z,1)
		for l in lobes:
			var tone:=clampi(roundi(3.+(43-l.y)*.051+(l.x-40)*.029),1,5)
			_tuft(l.x,l.y,l.z,tone)
			_tuft(l.x+l.z/2,l.y+3,l.z/2+1,tone)
			_tuft(l.x-l.z/3,l.y-l.z/3,l.z/2+2,mini(5,tone+1))
	canvas.generate_mipmaps()
	return ImageTexture.create_from_image(canvas)

func shrub(palette:int) -> Texture2D:
	_start(36,26,palette,142+palette)
	for j in 9:
		var dx:=rng.randi_range(-11,11)
		var y:=rng.randi_range(6,16)+absi(dx)/3
		_tuft(18+dx,y,rng.randi_range(5,8),clampi(6-y/5,1,5))
	return ImageTexture.create_from_image(canvas)

func meadow(kind:int) -> Texture2D:
	_start(24,16,2,1244+kind)
	if kind==5: # fern
		for j in 7:
			var end:=Vector2i(2+j*3,absi(j-3)*2+2)
			for step in 6:
				var pt:=Vector2i(Vector2(12,15).lerp(Vector2(end),step*.2))
				var w:=1+int(step in [2,3])
				_stroke(pt-Vector2i(w,1),pt+Vector2i(w,0),ink[2+step/2])
	elif kind==6: # cattails
		for j in 10:
			var x:=rng.randi_range(4,19)
			var end:=Vector2i(x,rng.randi_range(3,10))
			_stroke(Vector2i(12,15),end,ink[2+j%4])
			if j%3==0: _stroke(end,end-Vector2i(0,3),Color("966338"),2)
	elif kind==7: # fallen branch
		_stroke(Vector2i(1,14),Vector2i(20,10),Color("594231"),3)
		_stroke(Vector2i(2,13),Vector2i(21,9),Color("927451"),2)
		_stroke(Vector2i(10,12),Vector2i(14,7),Color("75563b"),2)
		_tuft(4,12,3,2)
	else:
		for j in 13:
			var x:=rng.randi_range(2,21)
			var y:=rng.randi_range(6,13)
			_stroke(Vector2i(x,15),Vector2i(x+rng.randi_range(-4,3),y),ink[rng.randi_range(2,5)],2)
		if kind>0:
			var petal:Color=[Color.WHITE,Color("ede4cb"),Color("eab74c"),Color("c89aca"),Color("de7951")][kind]
			for i in 4:
				var x:=rng.randi_range(2,21)
				var y:=rng.randi_range(2,9)
				_stroke(Vector2i(x,14),Vector2i(x,y),ink[3])
				_stroke(Vector2i(x-1,y),Vector2i(x+1,y),petal,2)
				_stroke(Vector2i(x,y-1),Vector2i(x,y+1),petal,2)
				_dot(x,y,Color("d29536"))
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
