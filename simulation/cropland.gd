extends RefCounted

const Eco=preload("res://simulation/ecosystem.gd")
const Plan=preload("res://world/expansion.gd")
const CROPS:=["Trigo","Cebada"]
const STAGES:=["Por arar","Preparado","Sin riego","Creciendo","Maduro","En reposo"]
enum {RAW,TILLED,SOWN,GROWING,RIPE,FALLOW}
var origin:Vector2i
var gate:Vector2i
var base:Vector3
var crop:=0
var fertility:=0.
var moisture:=0.
var stage:=RAW
var elapsed:=0
var duration:=0
var output:=0
var worker:=-1
var harvests:=0

func establish(eco:Eco,anchor:Vector2i,id:int):
	origin=anchor
	gate=Plan.door(anchor,Plan.FIELD)
	crop=id
	var size:Vector2i=Plan.SIZES[Plan.FIELD]
	var h:=-INF
	for z in size.y:
		for x in size.x:
			var c:=anchor+Vector2i(x,z)
			var j:=eco.map.index(c.x,c.y)
			fertility+=eco.map.fertility[j]
			moisture+=eco.map.moisture_map[j]
			h=maxf(h,eco.trails.heights[eco.trails.index(c)])
	base=Vector3(anchor.x+1.5,h+.055,anchor.y+1.)
	fertility/=size.x*size.y
	moisture/=size.x*size.y
	duration=roundi((395. if crop%2==1 else 480.)*(1.35-.52*fertility-.25*moisture))
	output=roundi(3.+fertility*6.+moisture*2.)-(1 if crop%2==1 else 0)

func title() -> String:
	return CROPS[crop%2]

func progress() -> float:
	if stage==GROWING: return float(elapsed)/duration
	if stage==RIPE: return 1.
	if stage==FALLOW: return elapsed/180.
	return 0.

func advance():
	if stage==GROWING:
		elapsed+=1
		if elapsed>=duration: stage=RIPE
	elif stage==FALLOW:
		elapsed+=1
		if elapsed>=180:
			stage=RAW
			elapsed=0
