extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Rig=preload("res://render/rig.gd")
const COATS:=["c94731","196a86","e79821","497e4a","854778","9e5336"]
const HAIR:=["42272a","272231","7d3924","372425","432c21","613727"]
const SKIN:=["eca36b","b57651","f2b07b","d78c5d","aa6348","e5a364"]
const INK:=Color("2b2026")
const ROPE:=Color("ffdc96")
var colors:=PackedColorArray()
var cache:Dictionary[int,Texture2D]={}
var img:Image

func reflag(next:PackedColorArray):
	# Army occupies the upper bits of _frame's key. Normal portraits can
	# keep their textures even when a large alliance changes its banner.
	for key:int in cache.keys():
		var army:=(key>>49)-1
		if army>=0 and (army>=next.size() or army>=colors.size() or next[army]!=colors[army]): cache.erase(key)
	colors=next.duplicate()

func _box(x:int,y:int,w:int,h:int,c:Color):
	img.fill_rect(Rect2i(x,y,w,h),c)

func _stroke(x:int,y:int,dx:int,dy:int,c:Color,w:=2):
	var steps:=maxi(maxi(absi(dx),absi(dy)),1)
	for i in steps+1:
		_box(x+roundi(float(dx*i)/steps),y+roundi(float(dy*i)/steps),w,w,c)

func portrait(p:Town.Person) -> Texture2D:
	return _frame(p,Town.IDLE,0,0,p.service.unit!=0)

func combat(p:Town.Person,frame:int,action:int) -> Texture2D:
	return _frame(p,Town.MEET,Town.EMPTY,frame,p.service.unit!=0,0,action)

static func walk_frame(tick:int,id:int,speed2:float) -> int:
	return ((tick+2*id)/(1 if speed2>.052 else 2))%4

func sprite(p:Town.Person,tick:int,guard:=false,tier:=0,era:=0) -> Texture2D:
	# A path is intent. Movement requires a change of ground position.
	var delta:=p.current-p.previous
	var speed2:=delta.x*delta.x+delta.z*delta.z
	var moving:=speed2>.000025 and p.task!=Town.SAIL
	var pose:=Town.ROAM if moving else p.task
	if p.task==Town.DOUSE and not p.walking(): pose=Town.DOUSE
	if not moving and (p.walking() or pose in [Town.ROAM,Town.MARCH,Town.WITHDRAW,Town.MEET,Town.TRAIN]): pose=Town.IDLE
	if pose in [Town.SHIPWRIGHT,Town.RAISE,Town.ENGINEER]: pose=Town.BUILD
	var frame:=walk_frame(tick,p.id,speed2)
	if pose==Town.REST: pose=Town.IDLE
	if pose==Town.FETCH: pose=Town.FILL
	if pose==Town.IDLE: frame=0
	if pose==Town.DOUSE:
		# Plant the front foot as the bucket tips, then ease back.
		frame=1 if p.remaining>=15 and p.remaining<=17 else (2 if p.remaining>=8 and p.remaining<=14 else 0)
	var carried:=Town.PAIL if p.task==Town.DOUSE and p.walking() else p.cargo
	return _frame(p,pose,0 if pose==Town.SAIL else carried,frame,p.service.unit!=0 or guard or p.task in [Town.MARCH,Town.WITHDRAW,Town.TRAIN],tier,-1,era)

func _frame(p:Town.Person,pose:int,cargo:int,frame:int,military:=false,tier:=0,action:=-1,era:=0) -> Texture2D:
	var id:=p.style
	var phase:=0 if p.age<3 else (1 if p.age<13 else (2 if p.age<18 else (4 if p.age>=60 else 3)))
	var tunic:=p.id%6
	var job:=p.trade if phase>=3 else -1
	var sample:=frame
	var rig:Array=Rig.CLIPS[action][sample] if action>=0 else []
	if action>=0: frame=0 if sample<2 else (1 if sample<5 else (2 if sample<7 else 3))
	var key:=(((phase*6+tunic)*6+id)*7+job+1)*1536+pose*40+cargo*4+frame
	key+=tier<<22
	if not military and phase>0: key+=era<<32
	if military: key+=((1+p.gear)<<25)+((p.service.army+1)<<49)
	if action>=0: key+=((action+1+p.service.tool*16)<<35)+(sample<<45)
	if cache.has(key): return cache[key]
	var edge:Color=[Color("928277"),Color("b4bcc1"),Color("e1aa67"),Color("e1efff")][tier]
	img=Image.create(32,32,false,Image.FORMAT_RGBA8)
	var cloth:=Color(COATS[tunic])
	var hair:=Color(HAIR[id]) if phase!=4 else Color("c5bfae")
	var skin:=Color(SKIN[id])
	var stride:int=[-2,0,2,0][frame] if pose==Town.ROAM else 0
	var y:=1 if stride!=0 else 0
	if pose==Town.DOUSE and frame==1: y=1
	if action>=0: y=int(sample in [3,5,6])
	if pose in [Town.MINE,Town.BUILD,Town.PICK,Town.CHOP,Town.DRINK,Town.PLOW,Town.REAP,Town.WATER,Town.SOW,Town.FILL] and frame>=2: y+=2
	# Boots, legs and tunic.
	for side:int in [-1,1]:
		var x:=14+side*2
		var foot:=x+side*stride
		if pose==Town.DOUSE and frame==2: foot+=side
		if action==8 and sample>0: foot+=side*int([-2,0,2,0][(sample-1)%4])
		elif action>=0: foot=14+roundi(rig[8 if side>0 else 10])
		_stroke(x,23+y,foot-x,5-y,INK,4)
		_box(foot+1,26,2,3,Color("986345"))
		_box(foot,29,5,2,INK)
		_box(foot+1,29,3,1,Color("875233"))
	_box(10,14+y,12,11,INK)
	_box(11,15+y,10,9,cloth)
	_box(11,16+y,3,8,cloth.darkened(.23))
	_box(11,21+y,10,2,Color("472826"))
	_box(17,21+y,2,2,ROPE)
	_stroke(19,15+y,-6,5,Color("794029"))
	_stroke(20,15+y,-6,5,ROPE,1)
	# Keep the sleeve and hand inside the sprite, just under the pail.
	if pose!=Town.DOUSE:
		_box(9,16+y,4,6,cloth.darkened(.18))
		_box(9,21+y,3,3,skin.darkened(.15))
	# Hairline, ears, face, brows and scarf. Separate silhouettes for each adult.
	_box(9,5+y,14,10,INK)
	_box(11,3+y,10,13,INK)
	_box(10,5+y,12,9,hair)
	_box(13,8+y,9,7,skin)
	_box(12,10+y,2,3,skin.darkened(.12))
	_box(14,14+y,7,1,skin.darkened(.23))
	_box(16,10+y,2,2,INK)
	_box(21,10+y,1,2,INK)
	_box(15,12+y,2,1,Color("cb704e"))
	_box(10,5+y,12,3,hair)
	_box(11,4+y,9,2,hair.lightened(.12))
	_box(11,7+y,4,3,hair)
	_box(16,7+y,3,2,hair)
	_box(13,15+y,8,2,cloth.lightened(.42))
	if id in [0,2,4]:
		_box(7,6+y,4,10,hair)
		_box(8,6+y,1,7,hair.lightened(.19))
		_box(7,9+y,4,2,cloth.lightened(.5))
		if id!=2:
			_box(9,1+y,6,4,hair)
			_box(9,4+y,6,1,ROPE)
	elif id!=1 and phase>=3:
		_box(14,13+y,8,3,hair)
		_box(18,13+y,3,1,skin)
	if id==1 or id==2:
		_box(9,6+y,14,1,ROPE)
		_box(8,6+y,3,2,cloth)
	if era>0 and phase>0 and not military:
		# Keep profession, age, hair and skin visible above each period's clothing.
		var sash:=cloth.lightened(.38)
		if era==1:
			_box(9,15+y,5,4,Color("854731"))
			_box(10,15+y,5,2,Color("d8b37d"))
			_box(12,17+y,2,2,ROPE)
			_box(11,23+y,9,2,Color("a86c40"))
		else:
			_box(8,15+y,5,10,cloth.darkened(.37))
			_box(9,17+y,1,7,sash)
			_box(11,23+y,10,2,sash)
			_box(13,15+y,8,2,Color("f7e2ba"))
			_box(14,17+y,2,2,ROPE)
			if era==3:
				_box(7,16+y,4,11,cloth.darkened(.46))
				_box(7,25+y,4,1,ROPE)
				_box(9,2+y,12,3,INK)
				_box(10,2+y,11,2,cloth)
				_box(8,5+y,15,1,ROPE)
				_box(9,3+y,2,2,ROPE)
				_box(17,17+y,1,4,ROPE)
				_box(11,23+y,10,1,ROPE)
	# Distinguish specialists even between jobs, while preserving the personal palette.
	match -1 if military else job:
		Town.Trades.FARM:
			_box(9,2+y,14,4,INK)
			_box(10,3+y,12,3,Color("e6b54a"))
			_box(6,6+y,20,2,ROPE)
			_box(10,5+y,12,1,Color("a76135"))
		Town.Trades.BUILD:
			_box(12,17+y,8,7,Color("805031"))
			_box(13,20+y,6,2,ROPE)
			_box(8,4+y,15,2,Color("d84932"))
			_box(6,6+y,4,3,Color("a43427"))
		Town.Trades.STONE:
			_box(9,3+y,14,4,INK)
			_box(10,3+y,12,3,Color("738389"))
			_box(8,6+y,17,1,Color("adb5ac"))
			_box(17,3+y,4,4,ROPE)
		Town.Trades.WOOD:
			_box(8,3+y,14,4,Color("813c28"))
			_box(10,2+y,10,3,Color("b75730"))
			_box(9,6+y,14,2,Color("e19b56"))
		Town.Trades.FRUIT:
			_box(8,5+y,14,2,Color("679333"))
			_box(9,3+y,4,3,Color("e85452"))
			_box(10,4+y,2,2,ROPE)
		Town.Trades.HAUL:
			_box(6,15+y,5,9,INK)
			_box(7,16+y,4,7,Color("b37943"))
			_box(6,17+y,5,2,ROPE)
	var hand_x:=22 if military else 19-stride
	var hand_y:=21+y
	if pose in [Town.PLOW,Town.REAP,Town.SOW,Town.WATER]:
		_box(9,3+y,14,4,INK)
		_box(10,3+y,12,3,Color("dfac49"))
		_box(6,6+y,20,2,ROPE)
		_box(11,5+y,11,1,Color("964836"))
	if pose in [Town.BAKE,Town.GRIND]:
		var linen:=Color("fbebcc")
		_box(8,3+y,16,4,INK)
		_box(9,3+y,14,4,linen)
		_box(10,1+y,12,3,linen)
		_box(9,6+y,14,1,Color("bd8861"))
		_box(11,17+y,10,9,linen)
		_box(11,22+y,10,1,Color("b07342"))
		hand_x=18+frame
		hand_y=17+y+frame%2
		if pose==Town.GRIND:
			_box(18,18+y,9,8,INK)
			_box(19,18+y,7,7,Color("c49b63"))
			_box(20,14+y,5,4,linen)
			_box(20,17+y,5,1,INK)
			_box(20,20+y,5,3,linen)
		else:
			_box(hand_x-1,hand_y+1,11,2,INK)
			_box(hand_x,hand_y-2,9,3,Color("c4782f"))
			_box(hand_x+1,hand_y-3,7,2,Color("efae51"))
			for i in 3: _box(hand_x+2+i*2,hand_y-3,1,2,linen)
	elif pose in [Town.TEACH,Town.STUDY]:
		hand_y=17+y+(frame%2)
		_box(16,hand_y,13,8,INK)
		_box(17,hand_y+1,11,6,Color("ffedb1"))
		_box(22,hand_y+1,1,6,Color("b69362"))
		for line in 2:
			_box(18,hand_y+2+line*2,3,1,Color("975333"))
			_box(24,hand_y+2+line*2,3,1,Color("975333"))
		hand_y+=5
	elif pose in [Town.PLOW,Town.REAP]:
		hand_x=20
		hand_y=16+y+frame
		var dx:int=[5,8,8,6][frame]
		var dy:int=[-5,1,7,7][frame]
		_stroke(hand_x-3,hand_y-3,dx+3,dy+3,INK,2)
		_stroke(hand_x-3,hand_y-3,dx+3,dy+3,ROPE,1)
		_box(hand_x+dx-2,hand_y+dy,5,3,edge)
		if pose==Town.REAP:
			_box(hand_x+dx+1,hand_y+dy-3,2,4,edge)
			if tier>=2: _box(hand_x+dx-1,hand_y+dy-4,4,2,edge.lightened(.25))
		elif tier>=2: _box(hand_x+dx-2,hand_y+dy+2,5,1,ROPE)
	elif pose==Town.SOW:
		hand_x=20+frame*2
		hand_y=17+y
		_box(13,20+y,7,6,Color("ac6731"))
		_box(24+frame,19+frame*2,2,2,ROPE)
		_box(28,23+frame,1,2,ROPE)
	elif cargo==Town.PAIL or pose==Town.FILL:
		_box(16,17+y,11,9,INK)
		_box(17,18+y,9,7,Color("96603d"))
		_box(17,18+y,9,2,Color("99dfe4"))
		_box(17,23+y,9,1,ROPE)
		if pose==Town.WATER:
			_stroke(25,18+y,4,5+frame,Color("69bace"),2)
			_box(29,25+frame,2,2,Color("c0f7ff"))
	elif cargo in [Town.GRAIN,Town.SEED]:
		_box(14,16+y,13,11,INK)
		_box(15,17+y,11,9,Color("dca452"))
		_box(17,15+y,7,3,ROPE)
		_box(16,19+y,10,2,Color("895037"))
		if cargo==Town.GRAIN:
			for i in 4:
				_stroke(18+i*2,17+y,i-1,-5-i%2,Color("ffd261"),2)
		hand_y-=2
	elif cargo==Town.WOOD:
		for i in 2:
			_box(4,17+y+i*4,24,5,INK)
			_box(5,18+y+i*4,22,3,Color("a05e32"))
			_box(5,18+y+i*4,20,1,Color("cc8542"))
			_box(25,18+y+i*4,3,3,ROPE)
		_box(10,17+y,2,9,ROPE)
		_box(22,17+y,2,9,ROPE)
		hand_y-=2
	elif cargo!=Town.EMPTY:
		_box(15,18+y,12,8,INK)
		_box(16,18+y,10,7,Color("b56735"))
		for i in 3: _box(16,19+y+i*2,10,1,ROPE)
		for i in 3:
			var x:=16+i*3
			var color:=Color("d83f27") if cargo==Town.FRUIT else Color("898383")
			_box(x,16+y-i%2,4,4,color)
			_box(x,16+y-i%2,3,1,color.lightened(.5))
		hand_y-=1
	elif pose in [Town.CHOP,Town.MINE,Town.BUILD,Town.CRAFT]:
		hand_x=21
		hand_y=14+y+frame*2
		var dx:int=[-2,4,7,6][frame]
		var dy:int=[-9,-7,-1,3][frame]
		_stroke(hand_x,hand_y,dx,dy,Color("774021"),3)
		_stroke(hand_x,hand_y,dx,dy,ROPE,1)
		_box(hand_x+dx-2,hand_y+dy-1,5,4,INK)
		_box(hand_x+dx-1,hand_y+dy,4,2,edge)
		if pose==Town.MINE:
			_box(hand_x+dx,hand_y+dy-2,1,7,edge)
			if tier>=2:
				_box(hand_x+dx-1,hand_y+dy-3,2,2,edge)
				_box(hand_x+dx-1,hand_y+dy+4,2,2,edge)
		elif tier>=2 and pose==Town.CHOP:
			_box(hand_x+dx,hand_y+dy-2,3,6,edge)
			_box(hand_x+dx+2,hand_y+dy-2,1,6,Color("fff7e9"))
		elif tier>=2: _box(hand_x+dx-2,hand_y+dy-2,5,2,edge)
		if tier==3: _box(hand_x+dx-1,hand_y+dy,2,2,ROPE)
	elif pose in [Town.PICK,Town.DRINK,Town.EAT,Town.EAT_GRAIN]:
		hand_x=21+frame
		hand_y=13+y+frame
		_box(hand_x,hand_y-2,4,4,ROPE if pose==Town.EAT_GRAIN else (Color("d84727") if pose!=Town.DRINK else Color("68bace")))
	if pose==Town.DOUSE:
		var lift:=2 if frame==2 else 0
		_box(14,18+y,5,5-lift,INK)
		_box(15,18+y,4,4-lift,cloth.lightened(.12))
		_box(17,20+y-lift,5,4,INK)
		_box(18,20+y-lift,4,3,skin)
	else:
		_stroke(13,17+y,hand_x-13,hand_y-17,skin.darkened(.26),3)
		_box(13,17+y,4,4,cloth.lightened(.12))
		_box(hand_x,hand_y,3,3,skin)
	if military:
		var heraldry:Color=[Color("cc8039"),Color("378a7c"),Color("bc5441"),Color("8760ab")][p.service.army%4]
		if p.service.army>=0 and p.service.army<colors.size(): heraldry=colors[p.service.army]
		_box(9,7+y,14,2,heraldry)
		_box(9,15+y,12,2,heraldry)
		if p.gear&4:
			# Hood, leather quiver, curved bow, string and nocked arrow.
			_box(8,3+y,15,5,Color("24392c"))
			_box(10,2+y,10,4,Color("658655"))
			_box(9,6+y,14,2,Color("86aa60"))
			_box(5,14+y,4,11,Color("75432f"))
			for i in 2:
				_box(4+3*i,9+y,1,9,ROPE)
				_box(4+3*i,9+y,2,3,Color("f8f3d8"))
			var pull:int=[23,21,18,15,12,24,22,23,23,23][sample] if action==3 else 23
			if action==3:
				var wrist:=pull if sample<5 else int([11,12,14,17,20][sample-5])
				_stroke(15,18+y,wrist-20,2,skin.darkened(.25),3)
				_stroke(wrist-5,20+y,5,-3,skin,3)
				_stroke(17,17+y,10,0,skin.darkened(.16),2)
			_stroke(23,6+y,pull-23,11,Color("fae9be"),1)
			_stroke(pull,17+y,23-pull,11,Color("fae9be"),1)
			for sign_y in [-1,1]:
				_stroke(28,17+y,-1,7*sign_y,INK,3)
				_stroke(27,17+y+7*sign_y,-4,4*sign_y,INK,3)
				_stroke(29,17+y,-1,7*sign_y,ROPE,1)
				_stroke(28,17+y+7*sign_y,-4,4*sign_y,ROPE,1)
			if action==3 and sample<5:
				_box(pull,17+y,32-pull,1,Color("ffe8ba"))
				_box(29,16+y,2,3,Color("e1f5ff"))
		if p.gear&16 and not p.gear&12:
			_shield(18 if action==6 else 4,15+y,heraldry)
		if p.gear&1:
			if action in [0,1,2]:
				var lift:int=[3,1,17,10][frame]
				_stroke(18,25+y,11,lift-23,INK,3)
				_stroke(18,25+y,11,lift-23,Color("e6aa68"),1)
				_stroke(27,lift+y+4,3,-4,Color("efeccb"),2)
				_box(26,lift+y+3,4,2,Color("a8c1c8"))
			else:
				_box(26,4+y,2,25,INK)
				_box(26,5+y,1,22,Color("b6814f"))
				_stroke(26,2+y,0,5,Color("eef1cb"),2)
				_box(24,6+y,6,2,Color("9abec3"))
		if p.gear&2:
			_box(9,4+y,14,4,INK)
			_box(10,5+y,12,2,Color("c38448"))
			_box(13,3+y,6,3,Color("efc88b"))
			_box(10,16+y,12,11,INK)
			for band in 3:
				_box(11,17+y+3*band,10,2,Color("c68248"))
				_box(12,17+y+3*band,2,2,Color("ffd59b"))
			_box(16,16+y,3,10,heraldry)
		if p.gear&8:
			_box(8,4+y,16,6,INK)
			_box(9,3+y,14,5,Color("97b6c5"))
			_box(12,2+y,9,3,Color("f4ffff"))
			_box(9,8+y,15,2,Color("455e72"))
			_box(15,7+y,3,6,Color("cae0e5"))
			_box(15,y,5,3,heraldry)
			_box(9,16+y,12,9,Color("718fa1"))
			_box(10,17+y,10,2,Color("d9eef1"))
			_box(14,16+y,3,10,heraldry)
			_shield(16 if action==6 else 4,15+y,heraldry)
			var grip:=Vector2i(23,20+y)
			var tip:=Vector2i(26,6+y)
			var elbow:=Vector2i(19,22+y)
			if action>=0:
				grip=Vector2i(16+roundi(rig[4]*.64),30-roundi(rig[5]))
				elbow=Vector2i(16+roundi(rig[2]*.64),30-roundi(rig[3]))
				tip=Vector2i(16+roundi(rig[6]*.64),30-roundi(rig[7]))
			var shoulder:=Vector2i(16,17+y)
			for bone in [[shoulder,elbow],[elbow,grip]]:
				var joint:Vector2i=bone[0]
				var d:Vector2i=bone[1]-joint
				_stroke(joint.x-1,joint.y-1,d.x,d.y,INK,4)
				_stroke(joint.x,joint.y,d.x,d.y,Color("97b6c5"),2)
			var blade:=tip-grip
			var crossbar:=Vector2i((Vector2(-blade.y,blade.x).normalized()*3.).round())
			_stroke(grip.x-1,grip.y-1,blade.x,blade.y,INK,3)
			_stroke(grip.x,grip.y,blade.x,blade.y,Color("a3c8d8"),2)
			_stroke(grip.x,grip.y,blade.x,blade.y,Color("f1fdff"),1)
			_stroke(grip.x-crossbar.x,grip.y-crossbar.y,2*crossbar.x,2*crossbar.y,ROPE,2)
			_box(grip.x-1,grip.y,3,3,Color("80472e"))
		if action>=0 and p.gear&13==0: _tool(7,frame,y,skin)
	elif action>=0: _tool(p.service.tool,frame,y,skin)
	if phase==0:
		# Wrapped infant resting in a woven cradle.
		img.fill_rect(Rect2i(0,16,32,16),Color.TRANSPARENT)
		_box(9,16,15,10,INK)
		_box(10,16,13,9,cloth.lightened(.51))
		_stroke(10,16,11,6,ROPE,2)
		_box(5,22,23,6,INK)
		_box(6,23,21,4,Color("ae6835"))
		for k in 5: _box(7+4*k,23,2,4,ROPE)
		_box(8,28,17,2,INK)
	elif phase==1:
		_box(11,18+y,3,3,cloth.lightened(.37))
	elif phase==4 and not p.female:
		_box(14,14+y,7,3,hair)
		_box(16,17+y,4,2,hair.lightened(.18))
	var tex:=ImageTexture.create_from_image(img)
	cache[key]=tex
	return tex

func _shield(x:int,y:int,heraldry:Color):
	_box(x,y,10,10,INK)
	_box(x+1,y+1,8,8,heraldry)
	_box(x+4,y+1,2,9,ROPE)
	_box(x+1,y+4,8,2,ROPE)

func _tool(tool:int,frame:int,y:int,skin:Color):
	if tool==0: return
	var x:int=[23,14,28,25][frame]
	var h:int=[10,4,18,13][frame]+y
	if tool==8:
		_stroke(14,17+y,x-14,h-17-y,skin,3)
		if frame<2: _box(x-1,h,4,3,Color("93959b"))
		return
	_stroke(18,22+y,x-18,h-22-y,INK,3)
	_stroke(19,22+y,x-18,h-22-y,Color("ca8b4a"),1)
	var iron:=Color("d6e6df")
	match tool:
		1,5:
			_stroke(x-3,h,5,-2,iron,2)
			_box(x+2,h,2,4,iron)
		2: _box(x-3,h-1,7,4,iron)
		3:
			_box(x-1,h,5,3,iron)
			_box(x+2,h-2,2,7,iron)
		4:
			_stroke(x-4,h+1,5,-2,iron,2)
			_stroke(x+1,h-1,2,3,iron,1)
		6:
			_box(x-2,h-2,5,5,iron)
			_box(x-1,h-3,3,2,iron)
