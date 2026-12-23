extends "res://tests/terrain_response.gd"

# Reuse a real voyage from tests/archipelago.gd.
const LAB:="res://build/lab/archipielago/"

func load_trip(label:String) -> Sim:
	var f:=FileAccess.open(LAB+label+".bin",FileAccess.READ)
	return State.restore(f.get_var()) if f else null

func _initialize():
	var sample:=load_trip("travesia")
	if sample==null:
		check(false,"Primero ejecuta tests/archipelago.gd")
		quit(1)
		return
	var state:=State.capture(sample)
	var r:=sample.routes
	var total:=r.total()
	var t:=sample.town
	var p:=t.port
	var cargo:=t.stock
	var grain:=t.grain
	var original:=p.passage(t,p.target)
	var landing:=Vector2i(p.target)
	var mid:=Vector2i(original[original.size()*2/3])
	paint(sample,Rect2i(mid,Vector2i.ONE),sample.map.edits.LAND)
	check(p.underway() and not p.passage(t,p.target).has(Vector2(mid)),"Se desvía para rodear el obstáculo")
	check(r.balanced() and State.restore(State.capture(sample))!=null,"Recarga del desvío")
	for i in 700:
		if p.colonies>0: break
		sample.advance()
	check(p.colonies==1 and r.realms.seats[1].capital==0,"Juramento a la capital tras el desvío")
	# Block every orientation of the landing before any settlers can arrive.
	var stopped:=State.restore(state)
	r=stopped.routes
	t=stopped.town
	var tap:=r.towns[1].site.water
	paint(stopped,Rect2i(tap-Vector2i.ONE*3,Vector2i(7,7)),stopped.map.edits.LAND)
	check(r.mode==r.IDLE and r.towns.size()==1 and t.port.crew.is_empty(),"Liberación de la isla y la tripulación")
	check(t.grain==grain+r.KIT[0].y and t.stock==cargo+Vector2i(r.KIT[1].y,r.KIT[2].y),"Devolución de la carga")
	check(r.balanced() and r.total()==total and not t.living.any(func(person):return person.booked),"Recuento tras la cancelación")
	roundtrip(stopped,"Cancelación")
	var survey:=load_trip("preparativos")
	if survey:
		var invalid:=State.capture(survey)
		invalid.region.charter[4].append(landing)
		check(State.restore(invalid)==null,"Lista de desembarcos defectuosa")
		for i in 2000:
			if survey.town.port.colonies>0: break
			survey.advance()
		check(survey.town.port.colonies==1 and survey.routes.balanced(),"Continúa la expedición desde la preparación")
	print("EDICIÓN EN TRAVESÍA · errores ",failures)
	quit(int(failures>0))
