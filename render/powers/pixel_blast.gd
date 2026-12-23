extends RefCounted

const Powers=preload("res://simulation/cataclysms.gd")
enum {CLOUD, RAY, GLINT, DUST}
const LIMIT:=224
const ANGLE:=2.399963
var sprites:MultiMesh
var count:=0
var clock:=0.

func _sprite(kind:int,at:Vector3,width:float,height:float,heat:float,seed_id:float,angle:=0.):
	if minf(width,height)<.033 or count>=LIMIT: return
	var size:=Vector3(width,height,maxf(width,height))
	sprites.set_instance_transform(count,Transform3D(Basis.from_scale(size),at))
	sprites.set_instance_custom_data(count,Color(kind,heat,seed_id,angle if kind==RAY else clock))
	count+=1

func _cloud(at:Vector3,r:float,heat:float,id:int,aspect:=1.):
	_sprite(CLOUD,at,r,r*aspect,heat,id*.713)

func _radial(angle:float) -> Vector3:
	return Vector3(cos(angle),0.,sin(angle))

func draw(seq:Dictionary,view:Basis,t:float,r:float,low:bool):
	sprites=seq.fog
	count=0
	var zar:bool=seq.kind==Powers.TSAR
	# Advance the outlines on twos. Position and scale still follow the
	# continuous simulation clock, including the first frame after a load.
	var u:=Powers.blast_time(seq.kind,t) if zar else t*1.34
	clock=floorf(u*15.)*.043
	# The distant front can cross several towns while the crown stays
	# readable above the impact at the usual city zoom.
	var span:=minf(r,46.)*(.306*lerpf(1.12,1.50,smoothstep(.03,.86,u)) if zar else .417)
	var front:=Powers.front(seq.kind,t,int(r))
	var phase:=float(posmod(seq.event.seed,997))*.0063
	var wave:MultiMesh=seq.rings
	wave.visible_instance_count=0
	if front<1. and front>0.:
		var radius:=r*front
		wave.set_instance_transform(0,Transform3D(Basis.from_scale(Vector3(radius,1.,radius)),Vector3.UP*.47))
		wave.set_instance_custom_data(0,Color(front,0.,float(r>Powers.LEGACY_TSAR_RADIUS),0.))
		wave.visible_instance_count=1
	var dust_time:=t*1.72/Powers.TSAR_WAVE_TIME if zar and r>Powers.LEGACY_TSAR_RADIUS else u
	_dust(seq,r,front,dust_time,phase,low)
	if zar:
		_flash(view,span*.8,u,phase,low)
		_zar(wave,view,span,u,phase,low)
	else:
		_flash(view,span,u,phase,low)
		_column(span,u,phase,low)
	_sparks(span,u,phase,low)
	sprites.visible_instance_count=count
	sprites=null

# A wide rolling cap, narrow rising stem and ground skirt. Project the depth
# of the cap into a shallow ellipse so the stem reads from the high camera.
func _zar(wave:MultiMesh,view:Basis,span:float,t:float,phase:float,low:bool):
	var ahead:=Vector3(view.z.x,0.,view.z.z).normalized()
	var spread:=1.-exp(-4.6*t)
	var lift:=smoothstep(.17,1.94,t)
	var drift:=smoothstep(2.12,5.95,t)
	var centre:=Vector3.UP*span*(.26+.39*spread+.52*lift+.049*t)+Vector3(.033,0.,-.008)*span*t*t
	var white:=1.-smoothstep(.14,.79,t)
	var heat:=1.-smoothstep(.75,2.85,t)
	var head:=span*spread
	var halo:=smoothstep(.18,.47,t)*(1.-smoothstep(.73,1.47,t))
	if halo>.02:
		var radius:=span*(.64+smoothstep(.1,1.48,t))
		var pose:=Basis(view.x,Vector3.UP,ahead)*Basis.from_scale(Vector3(radius,1.,radius*.39))
		var at:=centre+Vector3.UP*span*(.34+.12*t)
		wave.set_instance_transform(1,Transform3D(pose,at))
		wave.set_instance_custom_data(1,Color(0.,halo,0.,0.))
		wave.visible_instance_count=2
	# An incandescent dome pushes through the skirt at contact, before
	# the outer lobes roll over and expose their darker undersides.
	var core:=head*(1.-smoothstep(1.91,4.8,t))
	_cloud(centre,core*.91,heat*.81+white*.27-.63*drift,91,.73-.29*lift)
	_cloud(Vector3.UP*span*.32,head*.64*(1.-smoothstep(.34,1.22,t)),.83+white*.26,92,.73)
	for i in (15 if low else 26):
		var f:=fposmod(.371*i+.13,1.)
		var a:=phase+i*ANGLE+.081*t
		var roll:=i*2.27+t*1.72
		var width:=.54+.078*cos(roll)+.17*lift+drift*(f-.25)*.54
		var dir:=view.x*cos(a)+ahead*sin(a)*(.39+.21*drift)
		var pos:=centre+dir*head*width+Vector3.UP*head*(.104*sin(roll)+.11*(f-.5)+drift*.47*cos(i*3.3))
		pos+=Vector3(.034,0.,-.011)*span*t*t*(f-.5)
		var size:=head*(.31+.152*f)*(1.-smoothstep(2.2+f,4.66+f*2.42,t))
		var fire:=heat*(.626+.141*cos(roll))+.181*white-.087*sin(a)-.74*smoothstep(2.68,5.9+f,t)
		_cloud(pos,size,fire,16+i,.95-.25*lift)
	# Vertical billows narrow in the middle and flare at both ends.
	for i in (8 if low else 14):
		var f:=float(i)/(7. if low else 13.)
		var width:=.139+.41*pow(absf(f-.47),2.)+.025*sin(i*2.4+t*2.1)
		var at:=centre*f+_radial(i*ANGLE+t)*head*(.047+drift*.27)
		var size:=head*width*(1.-smoothstep(2.03+.83*f,3.45+f*1.79,t))
		_cloud(at,size,heat*.66+.13*sin(i*4.+t*3.)+.17*(1.-f)-.76*smoothstep(2.6,4.75,t),51+i,1.59)
	if t>3.56: return
	var foot:=head*(1.-smoothstep(.96,2.53,t))
	_cloud(Vector3.UP*span*.08,foot*.62,.68*heat-.51*smoothstep(.58,1.97,t),93,.33)
	for i in (14 if low else 23):
		var f:=fposmod(i*.691+.3,1.)
		var a:=i*ANGLE+phase
		var at:=(view.x*cos(a)+ahead*sin(a)*.28)*head*(.32+.51*f+.17*t)
		at.y=span*(.028+.051*f+.03*t)
		var size:=head*(.22+.2*f)*(1.-smoothstep(.72+f*.58,2.18+1.36*f,t))
		_cloud(at,size,.53*heat+.14*cos(i*21.+t*2.)-.57*smoothstep(.42,2.61,t),75+i,.45+.13*f)

# Kick up short-lived clumps of earth just behind the moving front.
func _dust(seq:Dictionary,radius:float,edge:float,t:float,phase:float,low:bool):
	if t>2.6: return
	var wide:=radius>Powers.LEGACY_TSAR_RADIUS
	var particles:=(30 if low else 54) if wide else (20 if low else 34)
	var scale:=minf(radius,54.)
	for i in particles:
		var f:=fposmod(i*.347,.97)
		var size:=smoothstep(.06,.31,edge)*(1.-smoothstep(.74+f*.47,1.56+f,t))
		var a:=phase+floorf(i*.5)*ANGLE+.108*(i%2)
		var at:=_radial(a)*radius*edge*(.795+f*.093)+Vector3.UP*scale*(.01+t*.021*f)
		var w:=size*scale*(.026+f*.068)*(.73+.22*sin(i*1.7))
		if wide:
			var p:Vector3=seq.root.position+at
			if maxf(absf(p.x),absf(p.z))+w>seq.extent: continue
		_sprite(DUST,at,w,w*(.42+.2*f),-.58*(1.-size),i*.33)

# Project the slashes into the camera plane from their actual paths.
func _flash(view:Basis,span:float,t:float,phase:float,low:bool):
	if t>1.05: return
	for i in (9 if low else 14):
		var f:=fposmod(i*.376+.17,1.)
		var u:=clampf((t-.11*f)/(.44+.28*f),0.,1.)
		if u<=0. or u>=1.: continue
		var dir:=(_radial(i*ANGLE+phase)+Vector3.UP*(.12+f*f*1.54)).normalized()
		var distance:=span*(.16+(1.-pow(1.-u,3.))*(.81+f*.72))
		var length:=span*(.43+.53*f)*(1.-u*u)
		var axis:=Vector2(dir.dot(view.x),dir.dot(view.y))
		_sprite(RAY,dir*distance+Vector3.UP*span*.22,length*(.094+.08*f),length*axis.length(),1.-u*.84,i,axis.angle()-PI*.5)
	if t<.21:
		var light:=span*(.37+sin(PI*t/.21)*.44)*(1.-smoothstep(.11,.21,t))
		_sprite(GLINT,Vector3.UP*span*.35+view.z*span*.7,light,light*.91,1.5,0.)

# A hot core rises through a low skirt, rolls over at the crown, then
# breaks up into individually drifting clusters of charcoal and ash.
func _column(span:float,t:float,phase:float,low:bool):
	var spread:=1.-exp(-t*5.7)
	var lift:=1.-exp(-t*1.21)
	var rise:=.18+lift*1.03+.061*t
	var drift:=Vector3(.03,0.,-.005)*t*t
	var hot:=1.-smoothstep(.29,2.34,t)
	var drift_age:=smoothstep(1.43,4.8,t)
	var crown:=(Vector3.UP*rise+drift)*span
	var core:=span*spread*(1.-smoothstep(1.18,3.34,t))
	var centre_size:=span*spread*(1.-smoothstep(2.65,5.9,t))
	_cloud(crown,centre_size*.83,.02+.86*hot-.52*drift_age,11,.92)
	_cloud(Vector3.UP*span*(.21+.39*lift),core*.68,.2+.73*hot,83,1.17)
	for i in (11 if low else 17):
		var f:=fposmod(.317*i+.16,1.)
		var roll:=i*ANGLE+.96*t
		var dir:=_radial(i*ANGLE+phase+.084*t)
		var height:=.22*sin(roll)+.26*(f-.5)-drift_age*(.27+.48*cos(i*11.))
		var width:=.52+.1*cos(roll)+.041*t+drift_age*.42*sin(i*13.5)
		var at:=crown+span*(dir*width*spread+Vector3.UP*height*lift+drift*(f-.45))
		var size:=span*spread*(.33+.26*f)*(1.-smoothstep(1.77+.7*f,4.45+2.58*f,t))
		var heat:=.65*hot-.16*height+.115*cos(roll)-.18*smoothstep(1.45,3.1,t)
		heat-=.68*smoothstep(2.38+f,5.15+f*1.89,t)
		_cloud(at,size*(1.+.36*drift_age),heat,16+i,.81+.25*f-.24*drift_age)
	# Rising bubbles form a broken stem, with glowing seams underneath.
	for i in (6 if low else 10):
		var f:=fposmod(.729*i,1.)
		var height:=f*(rise-.16)+.11
		var dir:=_radial(i*ANGLE+phase+.42*t)
		var at:=span*(Vector3.UP*height+dir*(.15+.13*sin(i*31.+t))*spread+drift*f)
		var size:=span*spread*(.21+.11*f)*(1.-smoothstep(1.8+.41*f,3.68+f*2.19,t))
		_cloud(at,size,.76*hot+.045+.12*sin(t*3.+i)-.68*smoothstep(1.77,4.7,t),51+i,1.51)
	if t>3.27: return
	for i in (9 if low else 15):
		var f:=fposmod(i*.691+.3,1.)
		var at:=_radial(i*ANGLE+phase)*span*spread*(.53+.31*f+.053*t)
		at.y=span*(.096+.185*f+.167*t)
		var size:=span*spread*(.23+.17*f)*(1.-smoothstep(.61+f*.55,1.65+1.32*f,t))
		_cloud(at,size,.48*hot-.12+.18*cos(i*21.+t*2.)-.43*smoothstep(.8,2.8,t),75+i,.73+.32*f)

func _sparks(span:float,t:float,phase:float,low:bool):
	for i in (24 if low else 49):
		var f:=fposmod(i*.718+.38,1.)
		var v:=t-f*f*.39
		var y:=v*(1.21+f*2.4)-1.86*v*v
		if y<=0.: continue
		var at:=_radial(phase+ANGLE*i)*span*v*(.87+f*.88)+Vector3.UP*span*y
		var size:=span*(.018+.038*f)*(1.-.24*v)
		_sprite(GLINT,at,size,size*1.21,.94-v*.39,i)
	if t<.47 or t>5.7: return
	for i in (18 if low else 32):
		var f:=fposmod(i*.63,1.)
		var v:=fposmod(i*.487+t*(.32+.12*f),1.)
		var at:=_radial(phase+ANGLE*i+.07*t)*span*(.17+.92*f+.12*v)
		at.y=span*(.15+v*1.9)
		var size:=span*.037*sin(PI*v)*(1.-smoothstep(2.,5.7,t))
		_sprite(GLINT,at,size,size*(1.3+f),.42+.47*f,i)
