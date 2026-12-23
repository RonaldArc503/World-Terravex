extends RefCounted

enum {FARM, BUILD, WOOD, STONE, FRUIT, HAUL}
const NAMES:=["Agricultura","Construcción","Tala","Minería","Recolección","Transporte"]
const TOOLS:=["Hoz","Martillo","Hacha","Pico","Canasto","Carretilla"]
const TOOL_COST:=Vector2i(2,1)
const LESSON:=24
const MAX_TOOLS:=24
const START:=12
const MASTER:=70
const CLASS_LIMIT:=36

# The slot is a permanent item ID. A transfer changes only the owner's index.
# An owner of -1 denotes the public store, never the deceased's inventory.
var tools:Array[Vector2i]=[]
# A tool keeps its original workshop and slot even when its owner moves away.
var workshops:Array=[]
func _init():
	workshops.append(tools)

var crafter:=-1
var lessons:=0
var successions:=0
var inherited_tools:=0
var inherited_homes:=0
var returned:=0
var last_event:=""
var last_tick:=-100

func report(town,message:String):
	last_event=message
	last_tick=town.tick
	town._event(message)

static func title(p) -> String:
	if p.service.unit: return preload("res://simulation/garrison.gd").UNITS[p.service.unit]
	if p.trade<0: return "En formación" if p.age>=8 else "Infancia"
	return NAMES[p.trade]

static func rank_name(p) -> String:
	if p.service.unit: return preload("res://simulation/garrison.gd").RANKS[p.service.rank]
	if p.age<8: return "Infancia"
	if p.trade<0 or p.age<18: return "Aprendiz"
	if p.skill[p.trade]>=MASTER: return "Maestra" if p.female else "Maestro"
	return "Especialista"

func knows(p,kind:int) -> bool:
	for catalog in workshops:
		if catalog.has(Vector2i(kind,p.id)): return true
	return false

func possessions(p) -> PackedStringArray:
	var names:=PackedStringArray()
	for catalog in workshops:
		for item in catalog:
			if item.y==p.id: names.append(TOOLS[item.x])
	return names

func learn(town,p,kind:int,gain:int,teacher:=-1):
	if p.service.unit: return
	var before:int=p.skill[kind]
	p.skill[kind]=mini(100,before+gain)
	if teacher>=0:
		p.teacher=teacher
		p.lessons+=1
		lessons+=1
		p.next_lesson=town.family.clock+180
	var prev:int=p.trade
	# A practiced adult may take an unstaffed role without leaving another
	# essential job vacant. Masters retain their primary specialization.
	var vacancy:=false
	if prev>=0 and prev!=kind and teacher<0 and p.skill[kind]>=18 and p.skill[prev]<MASTER:
		var backup:=false
		var covered:=false
		for worker in town.living:
			if worker.service.unit or worker.age<18 or worker.id==p.id: continue
			if worker.trade==kind: covered=true
			if worker.trade==prev: backup=true
		vacancy=backup and not covered
	if p.skill[kind]>=START and (prev<0 or vacancy or p.skill[kind]>=p.skill[prev]+24):
		p.trade=kind
	if prev!=p.trade:
		report(town,"%s · %s · %s"%[p.first_name,rank_name(p),title(p)])
	elif p.trade==kind and before<MASTER and p.skill[kind]>=MASTER:
		report(town,"%s domina %s"%[p.first_name,NAMES[kind].to_lower()])

# Award practice only for completed work. No points for travelling, a failed
# claim, or a load which is still on its way to the destination.
func finish(town,p):
	match p.task:
		town.PICK:
			if p.cargo==town.FRUIT: learn(town,p,FRUIT,6)
		town.CHOP:
			if p.cargo==town.WOOD: learn(town,p,WOOD,6)
		town.MINE:
			if p.cargo==town.STONE: learn(town,p,STONE,6)
		town.BUILD,town.ENGINEER: learn(town,p,BUILD,8)
		town.PLOW,town.SOW,town.WATER,town.REAP: learn(town,p,FARM,5)
		town.DELIVER: learn(town,p,HAUL,2)
		town.TAKE_WOOD,town.TAKE_STONE: learn(town,p,HAUL,3)

func specialty(town,job:int) -> int:
	match job:
		town.PICK: return FRUIT
		town.CHOP: return WOOD
		town.MINE: return STONE
		town.BUILD,town.CRAFT,town.ENGINEER: return BUILD
		town.PLOW,town.GET_SEED,town.SOW,town.FILL,town.WATER,town.REAP: return FARM
		town.DELIVER,town.TAKE_WOOD,town.TAKE_STONE: return HAUL
	return -1

func bonus(p,kind:int) -> int:
	if kind<0 or p.age<18: return 0
	var result:=0
	if p.skill[kind]>=START: result=10+int(p.skill[kind]/10)
	if p.trade==kind: result+=8
	if knows(p,kind): result+=12
	return result

func work_units(town,p) -> int:
	var kind:=specialty(town,p.task)
	var rate:int=bonus(p,kind)+town.tech.bonus(kind)
	# Refined edges and reinforced handles only benefit an owned tool.
	if kind>=0 and town.tech.era()>=2 and knows(p,kind): rate+=5*(town.tech.era()-1)
	# One extra unit whenever this tick crosses another 100% boundary.
	return 2 if rate>0 and p.remaining>1 and (town.tick*rate)%100<rate else 1

func _free(town) -> Vector2i:
	var free:Vector2i=town.stock
	for p in town._logistics():
		if p.source!=town.depot: continue
		if p.task==town.TAKE_WOOD: free.x-=p.reserved
		if p.task==town.TAKE_STONE: free.y-=p.reserved
	return free

func try_craft(town,p) -> bool:
	if p.trade<0 or town.lodge<0 or crafter>=0 or knows(p,p.trade): return false
	var public_id:=tools.find(Vector2i(p.trade,-1))
	if public_id<0:
		if tools.size()>=MAX_TOOLS: return false
		var free:=_free(town)
		if free.x<10 or free.y<5: return false
	if not town._plan(p,town.CRAFT,town.huts[town.depot].door,32): return false
	crafter=p.id
	return true

func craft(town,p):
	var public_id:=tools.find(Vector2i(p.trade,-1))
	if public_id>=0:
		tools[public_id]=Vector2i(p.trade,p.id)
		report(town,p.first_name+" recibió "+TOOLS[p.trade].to_lower()+" del almacén")
		return
	var free:=_free(town)
	if free.x<TOOL_COST.x or free.y<TOOL_COST.y or tools.size()>=MAX_TOOLS: return
	town.stock-=TOOL_COST
	tools.append(Vector2i(p.trade,p.id))
	report(town,p.first_name+" fabricó su "+TOOLS[p.trade].to_lower())

# Both participants walk to the child's home. A lesson takes place only when
# both arrive. A failed route releases both without transferring skill.
func try_lesson(town,tutor) -> bool:
	if tutor.trade<0 or tutor.children.is_empty() or tutor.thirst>.48 or tutor.appetite>.44: return false
	for id in tutor.children:
		var kid=town.people[id]
		if kid.service.alert or kid.booked or kid.village!=town.number or not kid.alive or kid.age<8 or kid.age>=18 or kid.next_lesson>town.family.clock: continue
		if kid.task not in [town.ROAM,town.IDLE] or kid.travel>0. or kid.appetite>.48 or kid.thirst>.54: continue
		var kind:int=tutor.trade
		if kid.skill[kind]>=mini(CLASS_LIMIT,tutor.skill[kind]): continue
		var gate:Vector2i=town.huts[kid.home].door
		var spot:=gate
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			if town.nav.walkable(gate+offset) and town.nav.edge_clear(gate,gate+offset):
				spot=gate+offset
				break
		if not town._plan(tutor,town.TEACH,gate,LESSON): return false
		if not town._plan(kid,town.STUDY,spot,LESSON):
			town._release(tutor)
			return false
		tutor.peer=id
		kid.peer=tutor.id
		return true
	return false

func conduct(town,p):
	if p.task==town.STUDY: return
	var kid=town.people[p.peer]
	if kid.walking(): return
	p.direction=Vector2(kid.cell-p.cell)
	kid.direction=-p.direction
	p.remaining-=1
	kid.remaining=p.remaining
	if p.remaining>0: return
	var kind:int=p.trade
	var gain:=mini(6,mini(CLASS_LIMIT,p.skill[kind])-kid.skill[kind])
	if gain>0:
		learn(town,kid,kind,gain,p.id)
		report(town,"%s enseñó %s a %s"%[p.first_name,NAMES[kind].to_lower(),kid.first_name])
	town._release(p)

func titles(town,id:int) -> Array[int]:
	var result:Array[int]=[]
	for i in town.huts.size():
		if town.huts[i].owner==id: result.append(i)
	return result

func grant(town,i:int):
	var hut=town.huts[i]
	if hut.kind not in [town.HOUSE,town.SHELTER] or hut.stage!=4 or hut.owner>=0: return
	var best:=-INF
	for p in town.living:
		if p.age<18: continue
		var score:float=10. if p.home==i else 0.
		score+=p.children.size()*2.+(1. if p.partner>=0 else 0.)
		score-=titles(town,p.id).size()*16.
		if p.partner>=0: score-=titles(town,p.partner).size()*6.
		if score>best:
			hut.owner=p.id
			best=score

func _heirs(town,p) -> Array[int]:
	var result:Array[int]=[]
	if p.partner>=0 and town.people[p.partner].alive: result.append(p.partner)
	var pending:Array[int]=p.children.duplicate()
	var seen:={}
	while not pending.is_empty():
		var id:int=pending.pop_front()
		if seen.has(id): continue
		seen[id]=true
		var child=town.people[id]
		if child.alive: result.append(id)
		else: pending.append_array(child.children)
	if result.is_empty():
		for id in [p.mother,p.father]:
			if id>=0 and town.people[id].alive: result.append(id)
	return result

func _successor(town,heirs:Array[int],home:int,kind:int) -> int:
	var best:=-INF
	var chosen:=-1
	for id in heirs:
		var p=town.people[id]
		var score:=0.
		if home>=0:
			if p.village!=town.number: continue
			if p.home==home: score+=20.
			if p.age>=18: score+=5.
			score-=titles(town,id).size()*7.
		else:
			if p.trade==kind: score+=20.
			if knows(p,kind): score-=40.
			score+=p.skill[kind]*.1
			score-=possessions(p).size()*3.
		if score>best:
			best=score
			chosen=id
	return chosen

func _transfer(town,p,id:int,label:String):
	var receiver:="la aldea"
	if id>=0:
		var heir=town.people[id]
		receiver=heir.first_name
		heir.received+=1
		heir.bequest=label+" de "+p.first_name
	else: returned+=1
	report(town,"%s · %s → %s"%[label,p.first_name,receiver])

func settle(town,p):
	var heirs:=_heirs(town,p)
	var changed:=false
	for home in titles(town,p.id):
		var id:=_successor(town,heirs,home,-1)
		town.huts[home].owner=id
		if id>=0: inherited_homes+=1
		_transfer(town,p,id,town.huts[home].title(home))
		changed=true
	for catalog in workshops:
		for i in catalog.size():
			if catalog[i].y!=p.id: continue
			var kind:int=catalog[i].x
			var id:=_successor(town,heirs,-1,kind)
			catalog[i]=Vector2i(kind,id)
			if id>=0: inherited_tools+=1
			_transfer(town,p,id,TOOLS[kind])
			changed=true
	if changed: successions+=1
