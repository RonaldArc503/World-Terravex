extends "res://tests/war_save.gd"

const Town=Sim.Settlement

func column(native:bool) -> Sim:
	Town.Motion.available=native
	var sim:=Sim.new(Sim.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	while t.living.size()<Town.Page.MIN_RESIDENTS:
		t.family._newcomer(t,true,23,0)
	# Idle residents exercise the native queue while this squad advances.
	for p in t.living:
		p.remaining=500
	var path:=PackedVector2Array()
	for c in t.nav.area.size.x:
		var pos:=Vector2i(c+t.nav.area.position.x,t.site.store.y)
		if not t.nav.walkable(pos): continue
		path=t.nav.expedition(t.site.store,pos)
		if path.size()>=12: break
	if path.size()<12: return null
	path=path.slice(0,12)
	# Include a faster soldier on either side of the captain in register order.
	t.guard.captain=2
	for i in [1,2,3]:
		var p:=t.people[i]
		t.nav.occupied[t.nav.index(p.cell)]-=1
		p.cell=Vector2i(path[0])
		p.previous=t.point(p.cell)
		p.current=p.previous
		t.nav.occupied[t.nav.index(p.cell)]+=1
		p.service.unit=Town.Army.GUARD
		p.service.army=0
		p.pace=1.6 if i==2 else 1.9
		p.task=Town.MARCH
		p.path=path
		p.waypoint=1
		p.objective=Vector2i(path[-1])
		p.remaining=0
		p.booked=true
	t.prepare_state()
	return sim

func _initialize():
	var native:=Town.Motion.available and Town.Page.available
	var plain:=column(false)
	var batched:=column(native)
	if not plain or not batched:
		check(false,"Ruta de prueba")
		quit(1)
		return
	var led:=true
	var identical:=true
	var done:=false
	for step in 170:
		Town.Motion.available=false
		plain.town.advance()
		Town.Motion.available=native
		batched.town.advance()
		var head:=batched.town.people[2]
		if step==0:
			var next:=Vector2i(head.path[1])
			var expected:=head.pace*.1*Town.Family.Rules.CAPTAIN_PACE/head.cell.distance_to(next)
			if batched.nav.paved.has(next): expected*=1.25
			expected*=batched.nav.slowdown.get(next,1.)
			check(is_equal_approx(head.travel,expected),"Menor cadencia del capitán durante la marcha")
		done=true
		for i in [1,2,3]:
			var p:=batched.town.people[i]
			var q:=plain.town.people[i]
			if p.waypoint+p.travel>head.waypoint+head.travel: led=false
			if p.walking(): done=false
			if p.current!=q.current or p.cell!=q.cell or p.waypoint!=q.waypoint or p.travel!=q.travel: identical=false
		if done: break
	check(led and done,"Los soldados siguen al capitán hasta la última casilla sin adelantarlo")
	check(batched.town.people[2].pace==1.6,"La marcha conserva el rasgo de velocidad")
	check(identical and plain.nav.occupied==batched.nav.occupied,"Posiciones y ocupación idénticas en ambos recorridos")
	if native: check(batched.town.native_state_ticks>0 and plain.town.native_state_ticks==0,"Registro nativo activo solo en la segunda columna")
	print("MARCHA · errores ",errors)
	quit(int(errors>0))
