extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const Motion=preload("res://simulation/native_motion.gd")
var errors:=0

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1

func _initialize():
	if not ClassDB.class_exists(&"AmberMotion"):
		push_error("Se requiere AmberMotion para esta prueba")
		quit(2)
		return
	var f:=FileAccess.open("res://build/lab/kingdom_load/islas4000.bin",FileAccess.READ)
	if not f:
		push_error("Genera el escenario con tests/kingdom_fixture.gd")
		quit(2)
		return
	var data:Dictionary=f.get_var()
	f.close()
	var baseline:=State.restore(bytes_to_var(var_to_bytes(data)))
	var sim:=State.restore(data)
	var selected:=-1
	var changed:=0
	for i in 14:
		if i==3 or i==6 or i==9:
			selected=-1
			for p:Town.Person in sim.town.living:
				if p.future and p.travel>0. and p.travel<.7:
					selected=p.id
					break
			if selected<0:
				check(false,"Falta un trayecto en curso")
				break
			var dest:=sim.town.people[selected].edge_end
			for world in [sim,baseline]:
				var person:Town.Person=world.town.people[selected]
				match i:
					3: world.nav.slowdown[dest]=.51
					6: world.nav.paved[dest]=true
					9:
						person.energy=.57
						world.map.edits.revision+=1
			changed+=1
		Motion.available=false
		baseline.advance()
		Motion.available=true
		sim.advance()
		check(baseline.nav.occupied==sim.nav.occupied,"Ocupación del paso %d"%i)
		for t in sim.routes.towns:
			var other:Town=baseline.routes.towns[t.number]
			if t.living.size()!=other.living.size():
				check(false,"Diferencia de población")
				break
			for p:Town.Person in t.living:
				var q:=other.people[p.id]
				if p.travel!=q.travel or p.current!=q.current or p.previous!=q.previous or p.energy!=q.energy or p.appetite!=q.appetite or p.thirst!=q.thirst or p.waypoint!=q.waypoint:
					check(false,"Desfase de %s en paso %d"%[p.id,i])
					break
		if errors: break
	check(changed==3 and sim.town.native_parallel>0 and baseline.town.native_batches==0,"Lotes y rama de referencia")
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(baseline)),"Estado final de las dos ramas")
	print("MOVIMIENTO · cambios ",changed," · lotes paralelos ",sim.town.native_parallel," · errores ",errors)
	quit(int(errors>0))
