extends RefCounted

const Coast=preload("res://simulation/coast.gd")

# Shared 16 m fishing grounds. Only depleted shoals need storage.
const CAPACITY:=12
const FIELDS:=[&"stocks",&"recruited"]
var stocks:Dictionary[Vector2i,int]={}
var recruited:=0

func harvest(key:Vector2i,amount:int) -> int:
	var available:int=stocks.get(key,CAPACITY)
	var count:=mini(available,amount)
	stocks[key]=available-count
	return count

func renew():
	for key in stocks.keys():
		var fry:=mini(2,CAPACITY-stocks[key])
		stocks[key]+=fry
		recruited+=fry
		if stocks[key]==CAPACITY: stocks.erase(key)

func balanced(towns:Array) -> bool:
	var total:=recruited
	for key in stocks: total+=CAPACITY-stocks[key]
	for t in towns:
		if t.port.caught!=t.port.fish+t.port.catch_size+t.port.eaten: return false
		total-=t.port.caught
	return total==0

func valid(net) -> bool:
	var map=net.towns[0].eco.map
	if recruited<0: return false
	for k in stocks:
		if k.y<floori(-map.extent/16.) or k.y>=ceili(map.extent/16.): return false
		if Coast.is_sea(map):
			if k.x<floori(-map.extent/16.) or k.x>=ceili(map.extent/16.): return false
		elif k.x<0 or k.x>=map.channels.size(): return false
		if stocks[k]<0 or stocks[k]>=CAPACITY: return false
	var trades:=0
	for t in net.towns:
		if not t.port.valid(t,net): return false
		trades+=t.port.sales
		var count:=0
		for other in net.towns:
			if other.port.parent==t.number:
				if not t.port.known(t,other.site.water) or other.founded==0: return false
				count+=1
		if count!=t.port.colonies: return false
	return trades<=net.swaps and balanced(net.towns)
