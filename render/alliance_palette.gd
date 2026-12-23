extends RefCounted

# The world owns the permanent colours and treaty groups. A diplomatic
# inspection may temporarily highlight one focus without changing either.
const Realms=preload("res://simulation/realms.gd")
var colors:=PackedColorArray()
var enabled:=false
const SKY:=Color("55d9ff")
const FOE:=Color("ff393a")
const CROWN:=Color("ffdf83")
var focus:=-1
var hostile:=false
var contacts:Dictionary={}
var shields:Dictionary={}

func sync(net,active:bool,selected:=-1,foes:=false) -> bool:
	var r:Realms=net.realms
	var banners=net.heraldry
	banners.sync(net)
	contacts.clear()
	shields.clear()
	for k in r.ties:
		if r.seats[k.x].capital!=k.x or r.seats[k.y].capital!=k.y: continue
		if net.strategy.enemies.has(k) or r.ties[k].score<Realms.ALLY: continue
		shields[k.x]=true
		shields[k.y]=true
	var prior:=focus
	var previous_mode:=enabled
	focus=selected if (active or foes) and selected>=0 and selected<r.seats.size() else -1
	hostile=foes
	enabled=focus>=0 or not banners.show_original
	var next:PackedColorArray=banners.colors.duplicate()
	if focus>=0:
		var root:int=r.seats[focus].capital
		for i in r.seats.size():
			var cap:int=r.seats[i].capital
			var k:=r.pair(cap,root)
			if cap==root:
				next[i]=CROWN if foes else SKY
			elif (net.strategy.enemies.has(k) if foes else (not net.strategy.enemies.has(k) and r.ties[k].score>=Realms.ALLY)):
				next[i]=FOE if foes else SKY
				contacts[cap]=true
			else: next[i]=banners.visible(cap).darkened(.39)
	var changed:bool=colors!=next or prior!=focus or previous_mode!=enabled
	colors=next
	return changed
