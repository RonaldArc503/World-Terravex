extends RefCounted
# Integer ranges are shared by the menu, command line, generator and saved maps.
const FIELDS:={
	"size":["Lado (m)",144,384,48,384],
	"rivers":["Ríos",1,3,1,1],
	"lakes":["Lagos",0,3,1,1],
	"fauna":["Animales",12,120,12,60],
	"plains":["Llanuras",10,100,5,45],
	"rolling":["Ondulaciones",0,80,5,25],
	"hills":["Colinas",0,80,5,20],
	"mountains":["Montañas",0,60,5,10],
	"trees":["Bosque",30,150,10,100],
	"resources":["Recursos",50,180,10,100],
	"fertility":["Fertilidad",50,150,10,100]
}
const REGIONS:=["plains","rolling","hills","mountains"]
static func normalize(options:Dictionary) -> Dictionary:
	var result:={}
	for key in FIELDS:
		var spec:Array=FIELDS[key]
		var v:=clampi(int(options.get(key,spec[4])),spec[1],spec[2])
		if key=="size": v=roundi(v/48.)*48
		result[key]=v
	return result

# A golden-angle offset separates neighbours while retaining a slow drift
# over the longer seed cycle. The preview and generator must use the same phase.
static func phase_for(value:int) -> float:
	return posmod(value,1009)*.013+fposmod(posmod(value,103)*2.39996323,TAU)

static func shares(config:Dictionary,phase:float,variation:float) -> PackedFloat32Array:
	var weights:=PackedFloat32Array()
	var total:=0.
	for i in 4:
		var weight:=float(config[REGIONS[i]])*(1.+variation*sin(phase*3.74+i*1.7))
		total+=weight
		weights.append(weight)
	for i in 4: weights[i]/=total
	return weights
