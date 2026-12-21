extends RefCounted

# X crosses the valley, Z follows the flow. Heights in world metres.
const LIMIT := 96.0
const STEP := 0.375
var world_seed: int
var phase: float
var noise := FastNoiseLite.new()
var falls: Array[float]

func _init(value: int):
	world_seed = value
	phase = float(value % 1009) * 0.013
	noise.seed = value
	noise.frequency = 1.0
	noise.fractal_octaves = 3
	falls = [-66.0 + 4.0*sin(phase), -35.0 + 5.0*cos(phase), -5.0 + 1.6*sin(phase), 25.0 + 6.0*sin(phase), 58.0 + 4.0*cos(phase)]

func center(z: float) -> float:
	return 5.0*sin(z*0.123 + 0.4*sin(phase)) + 1.8*sin(z*0.271 + phase) + 4.0*sin(z*0.063+phase)

func radius(z: float, side: float) -> float:
	return 4.55 + 1.04*sin(z*0.24+phase) + 0.68*sin(z*0.48+side*1.8) + 0.68*noise.get_noise_2d(side*31.0,z*0.5)

func water(z: float) -> float:
	var h := 5.0 - z*0.035
	for f in falls:
		h -= 2.5*smoothstep(f-0.66, f+0.66, z)
	return h

func shore(z: float, side: float) -> float:
	return center(z) + side*radius(z,side)

func distance_to_bank(x: float,z: float) -> float:
	var off := x-center(z)
	return absf(off)-radius(z,signf(off))

func rim(z: float,side: float) -> float:
	var a := 0.52 + 0.32*sin(z*0.29+side*1.71) + 0.42*noise.get_noise_2d(z*0.158,side*5.0)
	return 0.22 + 3.05*smoothstep(0.03,1.02,a)

func land(x: float,z: float,d: float,side: float) -> float:
	var fade := smoothstep(0.0,9.0,d)
	var bluff := rim(z,side)
	var n := noise.get_noise_2d(x*0.065,z*0.065)
	var hill := (1.8 + 3.5*n) + smoothstep(11.0,48.0,d)*(6.0 + 7.0*sin(x*0.16+z*0.07+phase)+n*6.0)
	var rise := lerpf(bluff,hill,fade) + 0.24*noise.get_noise_2d(x*0.39,z*0.39)
	var base := water(z)
	if d > 0.0:
		base = lerpf(base,(water(z-4.0)+water(z+4.0))*0.5,fade)
	return base + maxf(0.12,rise)

func height(x: float,z: float) -> float:
	var s := signf(x-center(z))
	var d := (x-shore(z,s))*s
	if d < 0:
		return water(z)
	return land(x,z,d,s)

func moisture(x: float,z: float) -> float:
	return clampf(0.5+0.37*sin(x*0.14-z*0.115+phase)+0.4*noise.get_noise_2d(x*0.19,z*0.19),0.0,1.0)
