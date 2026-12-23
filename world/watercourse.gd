extends RefCounted

# Each cross-section stores centre, left and right radii and surface elevation.
# Both banks, the river bed, navigation and climate use this same profile.
var samples:=PackedVector4Array()
var pools:=PackedFloat32Array()
var falls:Array[float]=[]
var lakes:Array[float]=[]
var limit:int
var origin:float
var left:float
var right:float

func _init(extent:int,lane:int,number:int,lake_count:int,phase:float,noise:FastNoiseLite,mountains:int,hills:int,varied:=false):
	limit=extent
	var pitch:=extent*.63
	origin=lane*pitch
	left=origin-pitch*.5 if lane>0 or (lane==0 and number==3) else -extent
	right=origin+pitch*.5 if lane<0 or (lane==0 and number>=2) else extent
	var angle:=phase+lane*4.38
	var shift:=0.
	if varied:
		var room:=minf(origin-left,right-origin)
		shift=maxf(0.,room-23.)*.58*sin(angle*2.31)
	var bend:=minf(extent*.095,10.)*(.76 if number>1 else 1.)
	var crest:=-INF
	var lip:=0.
	for z in range(-extent+17,-12):
		var ridge:=noise.get_noise_2d(origin*.022+20.,z*.027+17.)
		if ridge>crest:
			crest=ridge
			lip=z
	if mountains>0 and crest>.055:
		falls.append(lip)
		if mountains>=10 and hills>0 and lip<-44 and sin(angle*3.2)>.15:
			falls.append(lip+24.)
	# Widen all the way into floodplain lakes on low reaches. Keep their
	# surfaces level and clear of the bedrock steps upstream.
	for i in lake_count:
		var middle:=lerpf(3.,extent-9.,(i+.45+.13*sin(angle+i*4.))/lake_count)
		if lake_count==1: middle=lerpf(14.,extent-20.,.54+.32*cos(angle*2.81))
		lakes.append(middle)
	var length:=minf(16.,(extent-12.)*.44/maxi(1,lake_count))
	var frequency:=.076+.023*cos(angle)
	var drift:=0.
	var last_lake:=0.
	for j in range(extent*16+1):
		var z:=j*.125-extent
		var lake:=0.
		for mid in lakes:
			var offset:=absf(z-mid)/length
			lake=maxf(lake,1.-smoothstep(.13,1.,offset))
		var gorge:=0.
		var h:=0.
		for lip_z in falls:
			gorge=maxf(gorge,1.-smoothstep(1.,14.,absf(z-lip_z)))
			h+=(2.65+.9*absf(cos(lip_z)))*(1.-smoothstep(lip_z-.69,lip_z+.69,z))
		drift+=.00046*(1.-smoothstep(.0,.45,maxf(lake,last_lake)))*(1.+gorge)
		last_lake=lake
		var x:=origin+bend*(.65*sin(z*frequency+angle)+.39*sin(z*(frequency+.064)+angle*.41)+.35*noise.get_noise_2d(z*.026,angle))
		if varied:
			x+=shift+bend*(.7*sin(z*.021+angle*4.)+.45*cos(z*.034-angle))
			x=clampf(x,left+9.,right-9.)
		var r:=4.6+.85*sin(z*.149+angle)+1.12*noise.get_noise_2d(z*.065,origin+36.)-gorge*1.7
		var reach:=minf(10.,extent*.106)*lake
		var a:=maxf(2.25,r+.82*noise.get_noise_2d(z*.29,angle+2.))+reach*(1.+.35*sin(angle))
		var b:=maxf(2.25,r+.82*noise.get_noise_2d(z*.27,angle+7.))+reach*(1.-.35*sin(angle))
		samples.append(Vector4(x,minf(a,x-left-3.),minf(b,right-x-3.),h+.32-drift))
		pools.append(lake)

func section(z:float) -> Vector4:
	var t:=clampf((z+limit)*8.,0.,samples.size()-1.)
	var i:=int(t)
	if i==t: return samples[i]
	return samples[i].lerp(samples[i+1],t-i)

func pool(z:float) -> float:
	return pools[clampi(roundi((z+limit)*8.),0,pools.size()-1)]
