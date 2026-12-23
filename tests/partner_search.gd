extends SceneTree

# Compare the optimized queries with the original whole-town, ordered search.
func _initialize():
	var sim:=preload("res://tests/zar_4000.gd").make_world()
	var t:=sim.town
	var family:=t.family
	var failed:=false
	for variant in 3:
		var men:=[]
		var women:=[]
		for p in t.living:
			if p.partner>=0 or not family._available(t,p): continue
			if variant==1: p.age=18+absi(hash(p.id))%42
			if variant==2:
				p.age=25
				p.cell=Vector2i(-5,-2)
			if p.female: women.append(p)
			else: men.append(p)
		var ages:=family._candidates(men)
		var remaining:=men.duplicate()
		var elapsed:=0
		for p in women:
			if remaining.is_empty(): break
			var start:=Time.get_ticks_usec()
			var fast:=family._nearby_partner(t,p,men,ages)
			elapsed+=Time.get_ticks_usec()-start
			var expected:=family._partner(t,p,remaining)
			if expected!=fast:
				push_error("Selección de pareja distinta para "+str(p.id))
				failed=true
				break
			if fast>=0:
				t.people[fast].partner=p.id
				remaining.erase(t.people[fast])
		for p in men: p.partner=-1
		print("Búsqueda de parejas ",variant," · ",women.size()," consultas · ",elapsed," µs")
	quit(int(failed))
