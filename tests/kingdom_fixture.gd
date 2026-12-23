extends SceneTree

# Generate two allied island settlements for both builds. The editor,
# recruitment, seaway, reservations and the population cap are all real.
const State=preload("res://persistence/world_state.gd")
const Bridge=preload("res://tests/bridge_fire.gd")
const OUTPUT="res://build/lab/kingdom_load/"

func _initialize():
	var pair:=Bridge.bridge()
	if not pair:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var snapshot:=var_to_bytes(State.capture(pair))
	for each:int in [500,4000]:
		var sim:=State.restore(bytes_to_var(snapshot))
		if not sim or not populate(sim,each):
			quit(1)
			return
		for i in 40: sim.advance()
		if sim.routes.census(0).total!=each or sim.routes.census(1).total!=each or not sim.routes.balanced():
			quit(1)
			return
		var file:=FileAccess.open(OUTPUT+"islas%d.bin"%each,FileAccess.WRITE)
		if not file:
			quit(1)
			return
		file.store_var(State.capture(sim))
		file.close()
		print("ISLAS ",each," + ",each," · paso ",sim.tick)
	quit()

static func populate(sim:State.Sim,each:int) -> bool:
	var net:=sim.routes
	for id in [0,1]:
		var t:=net.towns[id]
		var cells:Array[Vector2i]=[]
		var region:=t.nav.regions[t.nav.index(t.site.store)]
		for dy in range(-19,20):
			for dx in range(-19,20):
				var c:=t.site.store+Vector2i(dx,dy)
				if t.nav.walkable(c) and t.nav.regions[t.nav.index(c)]==region and not t.nav.has_deck(c):
					cells.append(c)
		if cells.is_empty(): return false
		for i in range(each-net.census(id).total):
			var p=t.family._newcomer(t,i%2==0,20+i%30,0)
			t.family.arrivals+=1
			t.nav.occupied[t.nav.index(p.cell)]-=1
			p.cell=cells[(i*107+45)%cells.size()]
			p.current=t.point(p.cell)
			p.previous=p.current
			p.remaining=i%34
			t.nav.occupied[t.nav.index(p.cell)]+=1
		t.family.house(t)
		net.changed(id)
	return true

