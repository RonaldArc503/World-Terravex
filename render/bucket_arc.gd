extends RefCounted

const Town=preload("res://simulation/settlement.gd")
const Brigade=preload("res://simulation/brigade.gd")
const BLUE:=Color("3189be")
const WATER:=Color("65cef0")
const FOAM:=Color("dbfdff")
const HIT:=float(Brigade.THROW-Brigade.IMPACT)

const Rig=preload("res://render/bucket_rig.gd")
const RELEASE:=Rig.RELEASE
const SHEET=preload("res://render/bucket.png")

static func _point(frame:int,part:int,origin:Vector2,side:float,scale:float) -> Vector2:
	var pose:Array=Rig.POSES[frame]
	return origin+Vector2(pose[part]*side,pose[part+1])*scale

static func _bucket(g,at:Vector2,side:float,scale:float,age:float):
	var frame:=clampi(roundi(age*2.),0,Rig.POSES.size()-1)
	var center:=_point(frame,0,at,side,scale)
	g.draw_set_transform(center.round(),0.,Vector2(side,1.))
	var box:=Rect2(Vector2.ONE*(-.5*Rig.TILE*scale),Vector2.ONE*(Rig.TILE*scale))
	var uv:=Rect2((frame%9)*Rig.TILE,(frame/9)*Rig.TILE,Rig.TILE,Rig.TILE)
	g.draw_texture_rect_region(SHEET,box,uv)
	g.draw_set_transform(Vector2.ZERO)

static func _drop(g,pt:Vector2,r:float):
	# Stepped edges keep the splash legible at the sprite's pixel scale.
	var px:=maxf(1.,roundf(r*.55))
	var corner:=(pt-Vector2.ONE*r).round()
	var w:=maxf(2.,roundf(2.*r))
	g.draw_rect(Rect2(corner+Vector2(0,px),Vector2(w,maxf(1.,w-px*2.))),BLUE)
	g.draw_rect(Rect2(corner+Vector2(px,0),Vector2(maxf(1.,w-px*2.),w)),WATER)
	g.draw_rect(Rect2(corner+Vector2(px,0),Vector2(px,px)),FOAM)

const LIFT:=[6.,6.4,5.5,8.,3.5,7.]
const RADII:=[2.3,2.1,1.5,.8,.9,.6]
const SPLASH:=4.

static func _water(g,at:Vector2,side:float,goal:Vector2,age:float,scale:float):
	if age<HIT:
		# One short toss. The water detaches from the rim in a tenth of
		# a second and breaks up on the way down to the base of the fire.
		for i in range(5,-1,-1):
			var delay:=i*.2
			var u:=(age-RELEASE-delay)/(HIT-RELEASE)
			if u<0.: continue
			var lip:=_point(roundi(2.*(RELEASE+delay)),2,at,side,scale)
			var pt:=lip.lerp(goal,u)
			pt.y-=4.*u*(1.-u)*scale*LIFT[i]
			var radius:float=RADII[i]
			_drop(g,pt,scale*radius)
		return
	var f:=(age-HIT)/SPLASH
	if f>=1.: return
	for i in 7:
		var drift:=Vector2((i-3)*3.8*f,12.*f*f-(11.+i%3*4.)*f)
		_drop(g,goal+drift*scale,(1.55-f)*scale)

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
			var target:=camera.unproject_position(t.point(c)+Vector3.UP*.58)
			var h:float=g.camp.height_of(p)
			# Match the rendered position even when neighbours share a tile.
			var feet:Vector3
			if g.camp.crowd.centers.has(id):
				feet=g.camp.crowd.centers[id]-Vector3.UP*h*.52
			elif g.camp.figures.has(id) and g.camp.figures[id].visible:
				feet=g.camp.figures[id].position
			else: continue
			var at:=camera.unproject_position(feet+up*h*.46)
			if not Rect2(Vector2.ZERO,g.size).grow(4.*pixels).has_point(at): continue
			var scale:=maxf(.56,pixels*h/32.)
			var side:=1. if target.x>=at.x else -1.
			_bucket(g,at,side,scale,age)
			if age>=RELEASE: _water(g,at,side,target,age,scale)
