extends "res://world/valley_v1.gd"

const Options=preload("res://world/world_options.gd")
const Course=preload("res://world/watercourse.gd")
const VERSION:=2
enum {PLAIN,ROLLING,HILL,MOUNTAIN}
enum {PRAIRIE,RIPARIAN,WOODS,HIGHLAND,SCRUB}
const BIOMES:=["Pradera","Ribera","Bosque","Sierra","Matorral"]
var version:int
var settings:Dictionary
var extent:=96
var stride:=193
var channels:Array[Course]=[]
var ponds:Array[Vector4]=[]
var craters:=preload("res://world/craters.gd").new()
var edits:=preload("res://world/terraform.gd").new()
const LAKE_LEVEL:=.32
var shares:=PackedFloat32Array()
var elevation:=PackedFloat32Array()
var geography:=PackedByteArray()
var moisture_map:=PackedFloat32Array()
var temperature:=PackedFloat32Array()
var fertility:=PackedFloat32Array()
var forest:=PackedFloat32Array()
var slope:=PackedFloat32Array()
var minerals:=PackedFloat32Array()
var habitat:=PackedByteArray()
var plateau:=PackedByteArray()
var margin:=PackedFloat32Array()
var meadow:=PackedFloat32Array()
var grassland:Vector2

func _init(value:int,options:Dictionary={},generator:=VERSION):
	super(value)
	version=generator
	settings=Options.normalize(options)
	if version==1: return
	phase=Options.phase_for(value)
	extent=settings.size/2
	stride=2*extent+1
	shares=Options.shares(settings,phase,.115)
	var lanes:=[0,1,-1]
	for i in settings.rivers:
		var count:int=(settings.lakes+settings.rivers-1-i)/settings.rivers
		channels.append(Course.new(extent,lanes[i],settings.rivers,count,phase,noise,settings.mountains,settings.hills,settings.has("layout")))
	if channels.is_empty():
		falls.clear()
		_inland_lakes()
	else: falls=channels[0].falls
	_layers()

# A stratified ring leaves space for independent lakes, even on the
# smallest map. Their signed shore distance also drives navigation.
func _inland_lakes():
	var rng:=RandomNumberGenerator.new()
	rng.seed=world_seed+7031
	for i in settings.lakes:
		var angle:float=phase+TAU*i/settings.lakes+rng.randf_range(-.19,.19)
		var pos:=Vector2.from_angle(angle)*extent*rng.randf_range(.39,.62)
		var radius:=minf(25.,extent*.217)*rng.randf_range(.68,1.)
		ponds.append(Vector4(pos.x,pos.y,radius,radius*rng.randf_range(.65,1.18)))

func _lake_margin(x:float,z:float) -> float:
	var nearest:=float(extent*2)
	for p in ponds:
		var dx:=(x-p.x)/p.z
		var dz:=(z-p.y)/p.w
		var d:=(sqrt(dx*dx+dz*dz)-1.)*minf(p.z,p.w)
		if d<10.:
			d+=minf(2.8,p.z*.18)*noise.get_noise_2d(x*.087,z*.087)*(1.-smoothstep(5.,10.,d))
		nearest=minf(nearest,d)
	return nearest

func index(x:int,z:int) -> int:
	return (clampi(z,-extent,extent)+extent)*stride+clampi(x,-extent,extent)+extent

func lane(x:float) -> int:
	# A free camera can sample the soundscape beyond either map edge.
	if channels.size()>1 and x>channels[0].right: return 1
	if channels.size()>2 and x<channels[0].left: return 2
	return 0

func center(z:float) -> float:
	if version>1 and channels.is_empty(): return 0.
	return super(z) if version==1 else channels[0].section(z).x

func water(z:float) -> float:
	if version>1 and channels.is_empty(): return LAKE_LEVEL
	return super(z) if version==1 else channels[0].section(z).w

func make_ocean():
	# Blank, seedable sea. Its single water plane is implicit in the save.
	edits.ocean=true
	margin.fill(-8.)
	elevation.fill(LAKE_LEVEL-5.)
	geography.fill(PLAIN)
	forest.fill(0.)
	fertility.fill(0.)
	slope.fill(0.)
	plateau.fill(0)
	moisture_map.fill(1.)
	habitat.fill(RIPARIAN)

func original_water(x:float,z:float) -> float:
	return water(z) if channels.is_empty() else channels[lane(x)].section(z).w

func water_at(x:float,z:float) -> float:
	if not edits.cells.is_empty():
		var p:Vector4=edits.cells.get(Vector2i(roundi(x),roundi(z)),edits.EMPTY)
		if p.y>edits.DRY: return p.y
	return original_water(x,z)

func radius(z:float,side:float) -> float:
	if version==1: return super(z,side)
	if channels.is_empty(): return 0.
	var profile:=channels[0].section(z)
	return profile.y if side<0. else profile.z

func shoreline(x:float,z:float,inset:=0.) -> float:
	if version>1 and channels.is_empty(): return x
	if version==1:
		var s:=signf(x-center(z))
		return shore(z,s)-inset*s
	var p:=channels[lane(x)].section(z)
	return p.x-p.y+inset if x<p.x else p.x+p.z-inset

func distance_to_bank(x:float,z:float) -> float:
	if version==1: return super(x,z)
	if not edits.cells.is_empty() and edits.cells.has(Vector2i(roundi(x),roundi(z))):
		return margin[index(roundi(x),roundi(z))]
	if not craters.flood.is_empty() and craters.flood.has(Vector2i(roundi(x),roundi(z))): return -1.
	return original_bank(x,z)

func original_bank(x:float,z:float) -> float:
	if edits.ocean: return -8.
	if channels.is_empty(): return _lake_margin(x,z)
	var p:=channels[lane(x)].section(z)
	return p.x-p.y-x if x<p.x else x-p.x-p.z

func moisture(x:float,z:float) -> float:
	if version==1: return super(x,z)
	return moisture_map[index(roundi(x),roundi(z))]

# Only the simulation samples this cache. Terrain generation and drawing
# still see live edits while a brush stroke or crater is being applied.
# Keep double precision at the four corners, including partially edited
# shores where the other corners come from the original watercourse.
var _walking_patches:Dictionary[Vector2i,PackedFloat64Array]={}
var _walking_revision:=-1
var _walking_impacts:=-1

func walking_height(x:float,z:float) -> float:
	if version==1 or edits.cells.is_empty(): return height(x,z)
	var c:=Vector2i(floori(x),floori(z))
	var h:=walking_patch(c)
	if h.is_empty(): return height(x,z)
	var dx:=x-c.x
	return lerpf(lerpf(h[0],h[1],dx),lerpf(h[2],h[3],dx),z-c.y)

func walking_patch(c:Vector2i) -> PackedFloat64Array:
	if _walking_revision!=edits.revision or _walking_impacts!=craters.centers.size():
		_walking_patches.clear()
		_walking_revision=edits.revision
		_walking_impacts=craters.centers.size()
	if not _walking_patches.has(c):
		if not (edits.cells.has(c) or edits.cells.has(c+Vector2i.RIGHT) or edits.cells.has(c+Vector2i.DOWN) or edits.cells.has(c+Vector2i.ONE)):
			return PackedFloat64Array()
		_walking_patches[c]=PackedFloat64Array([edits._top(self,c),edits._top(self,c+Vector2i.RIGHT),
			edits._top(self,c+Vector2i.DOWN),edits._top(self,c+Vector2i.ONE)])
	return _walking_patches[c]

func height(x:float,z:float) -> float:
	if version==1: return super(x,z)
	if not edits.cells.is_empty():
		var corner:=Vector2i(floori(x),floori(z))
		if edits.cells.has(corner) or edits.cells.has(corner+Vector2i.RIGHT) or edits.cells.has(corner+Vector2i.DOWN) or edits.cells.has(corner+Vector2i.ONE):
			return edits.surface(self,corner,x-corner.x,z-corner.y)
	var d:=distance_to_bank(x,z)
	if d<0.: return water_at(x,z)
	return land(x,z,d,0.)

func land(x:float,z:float,d:float,side:float) -> float:
	if not edits.cells.is_empty():
		var cell:=Vector2i(roundi(x),roundi(z))
		if edits.cells.has(cell): return edits.cells[cell].x-craters.sample(x,z)
	return base_land(x,z,d,side)-craters.sample(x,z)

func base_land(x:float,z:float,d:float,side:float) -> float:
	if version==1: return super.land(x,z,d,side)
	var u:=clampf(x+extent,0.,stride-1.001)
	var v:=clampf(z+extent,0.,stride-1.001)
	var i:=int(v)*stride+int(u)
	var nx:=u-int(u)
	var h:=lerpf(lerpf(elevation[i],elevation[i+1],nx),lerpf(elevation[i+stride],elevation[i+stride+1],nx),v-int(v))
	if d>=2.8 or channels.is_empty(): return h
	var p:=channels[lane(x)].section(z)
	var bluff:=smoothstep(.7,2.,h-p.w)
	var edge:=p.w+.105+.09*noise.get_noise_2d(x*.55,z*.55)+bluff*minf(2.25,(h-p.w)*.68)
	return lerpf(edge,h,smoothstep(0.,2.8,d))

func _layers():
	var count:=stride*stride
	for field in [geography,elevation,moisture_map,temperature,fertility,forest,slope,minerals,habitat,plateau,margin,meadow]:
		field.resize(count)
	var mask:=PackedFloat32Array()
	mask.resize(count)
	var sorted:=PackedFloat32Array()
	var base:=PackedFloat32Array()
	base.resize(count)
	var side:=-1. if settings.rivers==2 or cos(phase*4.7)<0. else 1.
	grassland=Vector2(side*(.315 if settings.rivers==3 else .505)*extent,(.075+.38*sin(phase*5.63))*extent)
	var radius_x:=extent*(.19 if settings.rivers==3 else .318)*clampf(sqrt(shares[0]/.45),.58,1.13)
	var radius_z:=extent*.34*clampf(sqrt(shares[0]/.45),.58,1.13)
	var i:=0
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var river:Course=null if channels.is_empty() else channels[lane(x)]
			var p:=river.section(z) if river else Vector4(0,0,0,LAKE_LEVEL)
			var d:=(p.x-p.y-x if x<p.x else x-p.x-p.z) if river else _lake_margin(x,z)
			margin[i]=d
			var gorge:=0.
			if river:
				for f in river.falls:
					gorge=maxf(gorge,1.-smoothstep(1.,15.,absf(z-f)))
			# Smooth out the valley floor beyond each waterfall. The steps do
			# not cross the whole map and lowland elevations are exactly level.
			base[i]=lerpf(.94,maxf(.94,p.w+.74),1.-smoothstep(3.,23.,d))
			var ridges:=noise.get_noise_2d(x*.014,z*.015)*.78+noise.get_noise_2d(x*.028+6.,z*.021+38.)*.22
			mask[i]=ridges+.32*smoothstep(12.,56.,d)-.34*(1.-smoothstep(2.,17.,d))+.67*gorge*(1.-smoothstep(1.,25.,d))
			var arc:=Vector2((x-grassland.x)/radius_x,(z-grassland.y)/radius_z).length()
			meadow[i]=1.-smoothstep(.8,1.32,arc+.14*noise.get_noise_2d(x*.045,z*.046))
			mask[i]=lerpf(mask[i],-.85,meadow[i])
			if d>=0. and absi(x)<extent-8 and absi(z)<extent-8: sorted.append(mask[i])
			i+=1
	sorted.sort()
	var a:=sorted[mini(sorted.size()-1,int(shares[0]*sorted.size()))]
	var b:=sorted[mini(sorted.size()-1,int((shares[0]+shares[1])*sorted.size()))]
	var c:=sorted[mini(sorted.size()-1,int((1.-shares[3])*sorted.size()))]
	var hi:=sorted[-1]
	i=0
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			var r:=mask[i]
			var h:=base[i]
			if r>a and settings.rolling>0:
				geography[i]=ROLLING
				h+=smoothstep(a+.025,maxf(b,a+.095),r)*(1.45+.82*noise.get_noise_2d(x*.037,z*.037))
			if r>b and settings.hills>0:
				geography[i]=HILL
				h+=smoothstep(b,maxf(c,b+.15),r)*(4.8+1.7*noise.get_noise_2d(x*.042+81.,z*.04))
			if r>c and settings.mountains>0:
				geography[i]=MOUNTAIN
				var summit:=smoothstep(c,maxf(hi-.1,c+.26),r)
				var cap:=smoothstep(-.1,.16,noise.get_noise_2d(x*.014-21.,z*.017))
				h+=summit*(13.+5.7*noise.get_noise_2d(x*.08,z*.071))
				var shelf:=smoothstep(c,c+.122,r)*cap
				h=lerpf(h,10.5,shelf)
				if shelf==1.: plateau[i]=1
			# Floodplains have gentle banks. Only high terrain exposes bedrock.
			if channels.is_empty():
				var d:=margin[i]
				elevation[i]=lerpf(LAKE_LEVEL,h,smoothstep(0.,3.,d)) if d>=0. else LAKE_LEVEL-1.85*smoothstep(0.,4.,-d)
			else:
				var channel:=channels[lane(x)].section(z)
				elevation[i]=lerpf(minf(h,maxf(.94,channel.w+1.45)),h,smoothstep(1.,10.,margin[i]))
			i+=1
	for z in range(-extent,extent+1):
		for x in range(-extent,extent+1):
			_climate(x,z,index(x,z))

func _climate(x:int,z:int,i:int):
	var h:=elevation[i]
	var grade:=maxf(absf(h-elevation[index(x+1,z)]),absf(h-elevation[index(x,z+1)]))
	grade=maxf(grade,maxf(absf(h-elevation[index(x-1,z)]),absf(h-elevation[index(x,z-1)])))
	slope[i]=grade
	var wet:=1.-smoothstep(3.,22.,margin[i])
	var rain:=clampf(.44+noise.get_noise_2d(x*.025+62.,z*.022)*.56+.34*wet-h*.009,0.,1.)
	var temp:=clampf(.62+.17*z/extent+.23*noise.get_noise_2d(x*.012,z*.016-42.)-.025*h,0.,1.)
	var soil:=clampf((.32+.44*rain+.23*wet-.25*minf(grade,1.)-.27*absf(temp-.6)+.16*noise.get_noise_2d(x*.07,z*.065))*settings.fertility*.01,0.,1.)
	var canopy:=noise.get_noise_2d(x*.031+90.,z*.034)*.84+noise.get_noise_2d(x*.115,z*.097)*.31
	canopy+=.33*(rain-.5)+.31*(soil-.52)+.085*minf(2.,geography[i])-.28*wet
	var patch:=smoothstep(-.17,.36,canopy)
	var clear:=smoothstep(-.53,-.2,noise.get_noise_2d(x*.092-14.,z*.09))
	var density:=(.009+.57*patch)*clear*(1.-smoothstep(.72,2.1,grade))
	if geography[i]==PLAIN and canopy<-.095: density=0.
	if plateau[i]: density*=.23
	forest[i]=density*(1.-meadow[i])
	temperature[i]=temp
	fertility[i]=soil
	moisture_map[i]=rain
	minerals[i]=clampf(.16+minf(.6,grade*.43)+.16*wet+.48*noise.get_noise_2d(x*.08+37.,z*.083),0.,1.)
	minerals[i]*=1.-meadow[i]
	if geography[i]==MOUNTAIN or temp<.3: habitat[i]=HIGHLAND
	elif wet>.72: habitat[i]=RIPARIAN
	elif density>.265: habitat[i]=WOODS
	elif soil<.43: habitat[i]=SCRUB
	else: habitat[i]=PRAIRIE
