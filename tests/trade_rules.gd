extends SceneTree

const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
const Trades=Town.Trades
var errors:=0

func check(ok:bool,label:String):
	if ok: print("OK · ",label)
	else:
		errors+=1
		push_error(label)

func _initialize():
	var sim:=Sim.new(Basin.new(31415),4,true)
	var t:=sim.town
	var book:=t.trades
	var parent:=t.people[0]
	parent.age=44
	parent.appetite=0.
	parent.thirst=0.
	var spouse:=t.people[1]
	parent.partner=spouse.id
	spouse.partner=parent.id
	parent.home=0
	spouse.home=0
	for h in t.huts: h.stage=4
	t.huts[0].owner=parent.id
	var child:=t.new_resident(0)
	child.mother=parent.id
	child.father=spouse.id
	parent.children.append(child.id)
	spouse.children.append(child.id)
	child.age=9
	book.learn(t,parent,Trades.BUILD,80)
	check(child.skill[Trades.BUILD]==0 and child.trade==-1,"El parentesco por sí solo no asigna conocimientos")
	check(book.try_lesson(t,parent),"Clase reservada entre madre e hijo")
	t._release(parent)
	check(parent.peer<0 and child.peer<0 and child.lessons==0 and child.skill[Trades.BUILD]==0,"Clase cancelada sin experiencia ni reservas")
	parent.current=t.point(t.huts[0].door)
	var fail:=false
	for i in 8:
		if not book.try_lesson(t,parent): break
		# Isolate the lesson itself from travel time in this unit test.
		parent.path.clear()
		child.path.clear()
		for j in Trades.LESSON: book.conduct(t,parent)
		if child.skill[Trades.BUILD]>parent.skill[Trades.BUILD]: fail=true
		t.family.clock+=180
	check(not fail and child.skill[Trades.BUILD]==Trades.CLASS_LIMIT and child.lessons==6 and child.teacher==parent.id,"Enseñanza gradual con límite familiar y docente real")
	check(book.bonus(child,Trades.BUILD)==0,"Ninguna ventaja laboral durante la infancia")
	child.age=18
	var before:=book.bonus(child,Trades.BUILD)
	check(before>0,"Experiencia conservada al alcanzar la mayoría de edad")
	t.depot=1
	t.stock=Trades.TOOL_COST
	spouse.task=Town.TAKE_WOOD
	spouse.source=t.depot
	spouse.reserved=1
	book.craft(t,parent)
	check(book.tools.is_empty() and t.stock==Trades.TOOL_COST,"Material reservado protegido")
	spouse.task=Town.IDLE
	spouse.source=-1
	spouse.reserved=0
	book.craft(t,parent)
	check(t.stock==Vector2i.ZERO and book.tools.size()==1,"Una herramienta fabricada con dos de madera y una de piedra")
	t.retire(parent)
	check(t.huts[0].owner==spouse.id and book.knows(child,Trades.BUILD),"Vivienda para la pareja residente y martillo para el hijo especializado")
	check(book.bonus(child,Trades.BUILD)>before and book.tools.size()==1 and parent.skill[Trades.BUILD]==80,"El martillo mejora el trabajo sin copiar la maestría")
	t.retire(spouse)
	check(t.huts[0].owner==child.id and child.received==2,"La vivienda pasa al hijo al fallecer el segundo titular")
	t.retire(child)
	check(t.huts[0].owner==-1 and book.tools[0].y==-1 and book.returned==2,"Sin herederos, la casa y el útil vuelven a la aldea")
	var worker:=t.people[3]
	worker.trade=Trades.BUILD
	book.craft(t,worker)
	check(book.tools.size()==1 and book.knows(worker,Trades.BUILD) and t.stock==Vector2i.ZERO,"Reutilización de la herramienta comunal")
	print("REGLAS DE OFICIOS | errores ",errors)
	quit(1 if errors else 0)
