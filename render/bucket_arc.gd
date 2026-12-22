extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Brigade=preload("res://simulation/brigade.gd")
const People=preload("res://render/people_art.gd")
const INK:=Color("31232a")
const BLUE:=Color("368ec9")
const FOAM:=Color("dbfdff")
const RELEASE:=6.
const HIT:=float(Brigade.THROW-Brigade.IMPACT)

const Rig=preload("res://render/bucket_rig.gd")
const SHEET=preload("res://render/bucket.png")

static func _point(frame:int,part:int,origin:Vector2,side:float,scale:float) -> Vector2:
	var pose:Array=Rig.POSES[frame]
	return origin+Vector2(pose[part]*side,pose[part+1])*scale

static func _bucket(g,p:Town.Person,at:Vector2,side:float,scale:float,age:float):
	var frame:=clampi(roundi(age*2.),0,Rig.POSES.size()-1)
	var center:=_point(frame,0,at,side,scale)
	var grip:=_point(frame,2,at,side,scale)
	var support:=_point(frame,4,at,side,scale)
	var elbow:=_point(frame,8,at,side,scale)
	var sleeve:=Color(People.COATS[p.id%6])
	var skin:=Color(People.SKIN[p.style])
	var shoulder:=at+Vector2(side,0.)*scale
	var rear:=at-Vector2(side*2.,0.)*scale
	var arm:=PackedVector2Array([shoulder,elbow,grip])
	g.draw_line(rear,support,INK,scale*3.6)
	g.draw_line(rear,support,sleeve.darkened(.3),scale*2.6)
	g.draw_rect(Rect2(support-Vector2.ONE*scale*1.7,Vector2.ONE*scale*3.4),skin.darkened(.18))
	# Mirror around the projected shoulder, including the handle and both hands.
	g.draw_set_transform(center.round(),0.,Vector2(side,1.))
	var box:=Rect2(Vector2.ONE*(-7.*scale),Vector2.ONE*(14.*scale))
	var uv:=Rect2((frame%9)*48,(frame/9)*48,48,48)
	g.draw_texture_rect_region(SHEET,box,uv)
	g.draw_set_transform(Vector2.ZERO)
	g.draw_polyline(arm,INK,scale*3.5)
	g.draw_polyline(arm,skin.darkened(.09),scale*2.1)
	g.draw_line(shoulder,elbow,sleeve,scale*2.7)
	g.draw_rect(Rect2(grip-Vector2.ONE*scale*1.32,Vector2.ONE*scale*2.64),skin)

static func _water(g,at:Vector2,side:float,goal:Vector2,age:float,scale:float):
	# Each drop leaves the lip later. Constant acceleration returns the
	# first drop to the target on the very tick that removes the fire.
	var points:=PackedVector2Array()
	for i in 24:
		var f:=float(i)/23.
		var u:=(age-RELEASE-f*4.)/(HIT-RELEASE)
		if u<0. or u>1.: continue
		var origin:=_point(roundi(2.*(RELEASE+f*4.)),6,at,side,scale)
		var pt:=origin.lerp(goal,u)
		pt.y-=4.*u*(1.-u)*(19.-5.*f)*scale
		points.append(pt.round())
		if i%4==1:
			var splash:=pt+Vector2(sin(i)*4.,cos(i)*3.+6.)*u*scale
			g.draw_rect(Rect2(splash.round(),Vector2.ONE*scale*1.3),FOAM)
	if points.size()>1:
		g.draw_polyline(points,BLUE,scale*3.4)
		g.draw_polyline(points,Color("7adff8"),scale*2.35)
		g.draw_polyline(points,FOAM,scale*.87)
	if age<HIT: return
	for i in 16:
		var f:=(age-HIT-i%4*.61)/6.
		if f<0. or f>1.: continue
		var drift:=Vector2(cos(i*2.4)*(10.+i%5*2.)*f,14.*f*f-f*(13.+i%6*3.))
		var size:=maxf(1.,(2.4-1.8*f)*scale)
		g.draw_rect(Rect2((goal+drift*scale).round(),Vector2.ONE*size),BLUE if i%3==1 else FOAM)

static func draw(g):
	if g.camera.size>45.: return
	var blend:float=(posmod(g.sim.phase-1,g.sim.GROUPS)+g.fraction)/g.sim.GROUPS
	var pixels:float=g.size.y/g.camera.size
	var camera:Camera3D=g.camera
	var up:=Vector3.UP.lerp(camera.basis.y,.63).normalized()
	for t:Town in g.sim.routes.towns:
		for id in t.buckets:
			var p:=t.people[id]
			if p.task!=Town.DOUSE or p.walking(): continue
			var age:=float(Brigade.THROW-p.remaining)+blend
			var c:=t.buckets[id]
			var target:=camera.unproject_position(t.point(c)+Vector3.UP*1.28)
			var h:float=g.camp.height_of(p)
			var at:=camera.unproject_position(p.current+up*h*.46)
			if not Rect2(Vector2.ZERO,g.size).grow(4.*pixels).has_point(at): continue
			var scale:=maxf(.56,pixels*h/32.)
			var side:=1. if target.x>=at.x else -1.
			_bucket(g,p,at,side,scale,age)
			if age>=RELEASE: _water(g,at,side,target,age,scale)
