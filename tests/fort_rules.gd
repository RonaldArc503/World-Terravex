extends "res://tests/war_save.gd"

const Town=Sim.Settlement
const Works=preload("res://simulation/fortifications.gd")

func test_damage(gate:Dictionary,path:PackedVector2Array):
	var probe:=Works.new()
	probe.gates.append(gate.duplicate())
	probe.close_road(path,100)
	check(probe.alarm==0,"La puerta intacta intercepta el camino")
	probe.impact(false,79,100)
	check(not probe.gates[0].damaged,"Asalto débil repelido sin daños")
	probe.impact(false,80,100)
	check(probe.gates[0].damaged and probe.breaches==0,"Daños sin conquista al alcanzar el 80 %")
	probe.alarm=-1
	probe.closed_at=-1
	probe.close_road(path,200)
	check(probe.alarm==-1 and probe.sieges==1,"Un acceso dañado no intercepta la siguiente columna")

func _initialize():
	var save:=Store._read("res://examples/asedio.sav",true)
	var data:Dictionary=save.snapshot.world
	var sim:=State.restore(data)
	if not sim:
		check(false,"Falta la partida de asedio")
		quit(1)
		return
	var r:=sim.routes
	var target:=r.towns[r.dest]
	var w:=target.works
	var gate:=w.gates[w.alarm]
	var edge:=r.road(r.origin,r.dest)
	var approach:=r.roads[edge].duplicate()
	if r.dest>r.origin: approach.reverse()
	test_damage(gate,approach)
	var attack:=r.war_path()
	var n:=sim.nav
	check(r.campaign.battle_at>=0 and r.leg==r.OUT and n.barred.size()==3,"Puerta cerrada al recuperar la partida")
	check(attack.size()<r.roads[edge].size() and not attack.has(Vector2(gate.cell)),"La columna se detiene fuera")
	check(w.strength(0)==0 and w.strength(3)>w.strength(1),"El refuerzo necesita defensores")
	var p:=Town.Person.new()
	p.age=24
	p.pace=1.
	p.task=Town.ROAM
	p.cell=gate.cell+gate.face
	p.path=PackedVector2Array([Vector2(p.cell),Vector2(gate.cell)])
	target._move(p)
	check(p.travel==0.,"Un civil espera sin atravesar el rastrillo")
	var measured:=false
	for key in n.paved:
		if n.barred.has(key) or not n.walkable(key+Vector2i.LEFT): continue
		p.cell=key+Vector2i.LEFT
		p.path=PackedVector2Array([Vector2(p.cell),Vector2(key)])
		target._move(p)
		var built:=p.travel
		n.reserve(p.cell,key,-1)
		n.paved.erase(key)
		p.travel=0.
		target._move(p)
		n.reserve(p.cell,key,-1)
		n.paved[key]=true
		check(is_equal_approx(built,p.travel*1.25) and built>0.,"Avance en la misma celda con firme y sin él")
		measured=true
		break
	check(measured,"Camino pavimentado")
	var dry:=true
	for c in n.paved:
		if n.bank[n.index(c)]==0: dry=false
	check(dry,"El pavimento respeta el agua y los tableros de los puentes")
	var bad:=data.duplicate(true)
	bad.region.walls.villages[r.dest][1][w.alarm].left=1000000
	check(State.restore(bad)==null,"Rechaza longitud de muro inválida")
	bad=data.duplicate(true)
	var parts:Array=bad.region.walls.villages[r.dest][0]
	parts.append(parts[0])
	check(State.restore(bad)==null,"Rechaza un tramo por duplicado")
	bad=data.duplicate(true)
	bad.region.walls.villages[r.dest][1][w.alarm].cell=target.site.water
	check(State.restore(bad)==null,"Rechaza una puerta desplazada al agua")
	bad=data.duplicate(true)
	bad.region.walls.villages[r.dest][1][w.alarm].level=1
	check(State.restore(bad)==null,"Rechaza la desaparición de materiales")
	bad=save.snapshot.view.duplicate(true)
	bad.gate=999
	check(not State.valid_view(bad,sim),"Rechaza una cámara con puerta inexistente")
	for i in r.campaign.BATTLE:
		sim.advance()
		if r.leg==r.BACK: break
	var reverse:=attack.duplicate()
	reverse.reverse()
	check(r.leg==r.BACK and n.barred.is_empty(),"La retirada permite reanudar el paso")
	for id in r.party:
		check(target.people[id].path==reverse,"El soldado %d desanda el camino sin pasar por la plaza enemiga"%id)
	check(r.balanced() and State.restore(State.capture(sim))!=null,"Balance tras el combate")
	print("REGLAS DE DEFENSA | errores ",errors)
	quit(1 if errors else 0)
