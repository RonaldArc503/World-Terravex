extends SceneTree

# Two independent copies of the same world. The control never attaches
# native state, including during restore, recruitment or a manual edit.
const State=preload("res://persistence/world_state.gd")
const Town=preload("res://simulation/settlement.gd")
const Motion=preload("res://simulation/native_motion.gd")
const FIXTURE="res://build/lab/kingdom_load/islas4000.bin"
var errors:=0
var compared:=0

func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		errors+=1

func compare(control:State.Sim,sim:State.Sim,step:int):
	check(control.tick==sim.tick and control.nav.occupied==sim.nav.occupied,"Reloj y ocupación en el paso %d"%step)
	check(sim.routes.balanced(),"Balance en el paso %d"%step)
	var pages:=[]
	for t:Town in sim.routes.towns:
		var other:Town=control.routes.towns[t.number]
		if t.living.size()!=4000 or other.living.size()!=4000:
			check(false,"Diferencia de población en el paso %d"%step)
			return
		var page:RefCounted=t.living[0].state_page
		check(page!=null and page not in pages,"Almacenamiento independiente de la aldea %d"%t.number)
		pages.append(page)
		for i in t.living.size():
			var p:=t.living[i]
			var q:=other.living[i]
			if (p.id!=q.id or p.state_slot!=i or p.state_page!=page or q.state_page!=null
				or p.service.state_slot!=i or p.service.state_page!=page):
				check(false,"Identidad o almacenamiento incorrectos en aldea %d, fila %d, paso %d"%[t.number,i,step])
				return
			if (p.current!=q.current or p.previous!=q.previous or p.travel!=q.travel
				or p.appetite!=q.appetite or p.thirst!=q.thirst or p.energy!=q.energy
				or p.remaining!=q.remaining or p.waypoint!=q.waypoint or p.task!=q.task):
				check(false,"Diferencia del habitante %d en el paso %d"%[p.id,step])
				return
			compared+=1

# Pick a walker in the middle of the register. Replacing this resident
# keeps the size unchanged but invalidates the following slot indices.
func walker(t:Town) -> Town.Person:
	for i in range(t.living.size()/2,t.living.size()-1):
		var p:=t.living[i]
		if (p.task==Town.ROAM and p.travel>0. and p.travel<.7 and p.cargo==Town.EMPTY
			and p.age>=18 and not p.booked and not p.service.unit and not p.service.alert
			and p.peer<0 and not p.due and not p.bridge_work):
			return p
	return null

func intervene(sim:State.Sim,step:int):
	var t:=sim.town
	var p:=walker(t)
	if not p:
		check(false,"Falta un trayecto activo en el paso %d"%step)
		return
	var dest:=Vector2i(p.path[p.waypoint])
	match step:
		2:
			p.appetite=.273456789
			p.thirst=.314159265
			p.energy=.612345678
			p.remaining=29
			p.travel=.125
			p.previous=t.point(p.cell)
			p.current=p.previous.lerp(t.point(dest),p.travel)
		4:
			sim.map.edits.revision+=1
			t.nav.slowdown[dest]=.52
		6,8:
			t.nav.reserve(p.cell,dest,-1)
			p.travel=0.
			p.current=t.point(p.cell)
			if step==6:
				t._release(p)
				check(t._plan(p,Town.REST,p.cell,12),"Cambiar la tarea de un caminante")
			else:
				t.retire(p)
				t.family.deaths+=1
				check(sim.place(State.Sim.HUMAN,t.site.store),"Reponer la plaza liberada")
				check(not p.alive and t.living.back().id!=p.id,"Conservar la identidad histórica")

func block_start(sim:State.Sim,control:State.Sim,shutter:bool) -> Vector2i:
	for p in sim.town.living:
		if not p.future or p.travel!=0. or p.task!=Town.ROAM or p.age<18: continue
		if p.booked or p.service.unit or p.service.alert or p.peer>=0: continue
		var dest:=p.edge_end
		if sim.nav.barred.has(p.cell) or sim.nav.barred.has(dest) or sim.nav.obstacles.has(dest): continue
		for world in [sim,control]:
			if shutter: world.nav.barred[dest]=true
			else: world.nav.obstacles[dest]=true
		return dest
	check(false,"Falta un primer paso para comprobar el bloqueo")
	return Vector2i(-1,-1)

func _initialize():
	var f:=FileAccess.open(FIXTURE,FileAccess.READ)
	if not f or not Motion.available:
		push_error("Se requieren AmberMotion y el escenario de tests/kingdom_fixture.gd")
		quit(2)
		return
	var saved:=var_to_bytes(f.get_var())
	f.close()
	Motion.available=false
	var control:=State.restore(bytes_to_var(saved))
	Motion.available=true
	var sim:=State.restore(bytes_to_var(saved))
	if not control or not sim or sim.routes.towns.size()!=2:
		push_error("Escenario incorrecto")
		quit(2)
		return
	for step in 16:
		var previous_page:=sim.town.state
		# The local speed override is only a one-turn intervention. It is
		# normally derived from terrain and is not part of the save file.
		var speeds:Dictionary[Vector2i,float]={}
		if step==4: speeds=control.nav.slowdown.duplicate()
		var blocked:=Vector2i(-1,-1)
		if step in [12,14]: blocked=block_start(sim,control,step==12)
		if step in [2,4,6,8]:
			Motion.available=false
			intervene(control,step)
			Motion.available=true
			intervene(sim,step)
			check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(control)),"Escrituras antes del paso %d"%step)
		Motion.available=false
		control.advance()
		Motion.available=true
		sim.advance()
		compare(control,sim,step)
		if step==8: check(sim.town.state==previous_page,"Compactar sin descartar la página")
		if errors: break
		if step==4:
			control.nav.slowdown=speeds
			sim.nav.slowdown=speeds.duplicate()
		if step in [12,14]:
			for world in [sim,control]:
				if step==12: world.nav.barred.erase(blocked)
				else: world.nav.obstacles.erase(blocked)
		if step==9:
			saved=var_to_bytes(State.capture(sim))
			check(saved==var_to_bytes(State.capture(control)),"Guardado tras la sustitución")
			var restored:=State.restore(bytes_to_var(saved))
			if not restored:
				check(false,"Restaurar tras la sustitución")
				break
			check(saved==var_to_bytes(State.capture(restored)),"Recuperación exacta del estado")
			sim=restored
	check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(control)),"Continuidad tras recargar")
	check(sim.town.native_arrivals>0 and sim.town.native_departures>0,"Llegadas y preparación de las siguientes casillas en C++")
	for enabled in [false,true]:
		Motion.available=enabled
		for t in sim.routes.towns:
			t.prepare_state()
			check((t.state!=null)==enabled,"Activación de las columnas")
		check(var_to_bytes(State.capture(sim))==var_to_bytes(State.capture(control)),"Cambio de almacenamiento sin pérdida")
	print("ESTADO · ",compared," comparaciones · errores ",errors)
	quit(int(errors>0))
