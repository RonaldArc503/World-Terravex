extends RefCounted

# Short, locally synthesised samples. No output bus, volume or RNG of
# the simulation is changed by the listener.
enum {DRAW, LOOSE, WHIZZ, CLANG, WOOD, THUD, SWISH, MAIL, STEP, CRY, BREACH, FIRE}
const LENGTH:=[.39,.15,.21,.29,.18,.14,.2,.15,.105,.26,.52,.32]
const LEVEL:=[-21.,-14.,-23.,-18.,-13.,-14.,-20.,-24.,-23.,-21.,-17.,-26.]
const RATE:=22050
const VOICES:=8
static var sounds:Array[AudioStreamWAV]=[]
var pool:Array[AudioStreamPlayer]=[]
var next:=PackedInt64Array()
var emitted:=0
var disabled:=false
var mix_bus:=&"Master"

func connect_mix(channel:StringName):
	mix_bus=channel
	for voice in pool: voice.bus=channel

func sample(k:int) -> AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=815+k
	var clip:=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	var data:=PackedByteArray()
	var n:=roundi(LENGTH[k]*RATE)
	data.resize(n*2)
	var low:=0.
	var high:=0.
	for i in n:
		var u:=float(i)/n
		var t:=TAU*i/RATE
		var noise:=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.18)
		high=lerpf(high,noise,.63)
		var v:=0.
		var fade:=exp(-6.*u)
		match k:
			DRAW: v=(.24*sin(t*(138.+115.*u))+.42*(high-low))*sin(PI*u)*(.62+.38*sin(t*29.))
			LOOSE: v=(sin(t*(415.-190.*u))*.6+.4*high)*fade
			WHIZZ: v=(low+.17*sin(t*(1590.-700.*u)))*sin(PI*u)
			CLANG: v=(.45*sin(t*1324.)+.24*sin(t*2382.)+.17*sin(t*3180.)+.28*high)*exp(-4.*u)
			WOOD: v=(.65*sin(t*216.)+.38*sin(t*451.)+low)*fade
			THUD: v=(.85*sin(t*(142.-94.*u))+high*.33)*fade
			SWISH: v=(low*1.38+high*.22)*sin(PI*u)
			MAIL: v=(sin(t*2150.)+sin(t*3300.))*.24*fade+noise*.35*exp(-22.*absf(u-.34))
			STEP: v=(.54*sin(t*89.)+low*1.6)*fade
			BREACH: v=(.55*sin(t*(93.-51.*u))+low*1.65)*exp(-5.*u)+.48*high*exp(-30.*absf(u-.31))
			FIRE: v=low*.62+noise*(.72 if absf(noise)>.98 else .08)
			CRY:
				var f:=t*(177.-64.*u)
				v=(.36*sin(f)+.28*sin(f*2.)+.21*sin(f*4.)+.32*low)*sin(PI*pow(u,.58))
		data.encode_s16(i*2,roundi(clampf(v,-1.,1.)*minf(1.,i/28.)*(1.-smoothstep(.94,1.,u))*30000.))
	clip.data=data
	return clip

func build(parent:Node):
	if not pool.is_empty(): return
	if sounds.is_empty():
		for k in LENGTH.size(): sounds.append(sample(k))
	next.resize(LENGTH.size())
	for i in VOICES:
		var player:=AudioStreamPlayer.new()
		player.bus=mix_bus
		parent.add_child(player)
		pool.append(player)

func cue(k:int,id:int):
	if disabled or (k==FIRE and mix_bus!=&"Master"): return
	if pool.is_empty(): return
	var now:=Time.get_ticks_msec()
	if next[k]>now: return
	for voice in pool:
		if voice.playing: continue
		voice.stream=sounds[k]
		voice.volume_db=LEVEL[k]
		voice.pitch_scale=.91+.035*(id%6)
		voice.play()
		next[k]=now+(290 if k==CRY else 95)
		emitted+=1
		break
