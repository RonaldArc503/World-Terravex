extends "res://tests/war_save.gd"

const Town=Sim.Settlement
const DIR:="res://build/lab/molinos/"
var folder:=""
var saved:={}
var previous:=false

func lots(sim:Sim) -> Array:
	var boxes:=[]
	for t in sim.routes.towns:
		for h in t.huts: boxes.append([Rect2i(h.origin,Town.Plan.SIZES[h.kind]),3])
		for f in t.fields: boxes.append([Rect2i(f.origin,Town.Plan.SIZES[Town.Plan.FIELD]),2])
		for c in [t.culture.fire,t.culture.statue]+t.wards.wells+t.wards.towers:
			if c!=Town.Site.NONE: boxes.append([Rect2i(c,Vector2i.ONE),3])
		if t.wards.yard!=Town.Site.NONE: boxes.append([Rect2i(t.wards.yard-Vector2i(2,1),Vector2i(5,3)),3])
		for j in t.mill.sites.size():
			boxes.append([Rect2i(t.mill.sites[j],Town.Plan.SIZES[Town.Plan.MILL+j]),4 if j==0 else 3])
		if t.crossing.span!=Vector2i.ZERO:
			var ends:=t.crossing.span
			boxes.append([Rect2i(ends.x-1,t.crossing.row,ends.y-ends.x+3,1),2])
	return boxes

func verify_lots(sim:Sim,legacy:Array):
	var boxes:=lots(sim)
	var pairs:=0
	var least:=999
	for i in boxes.size():
		var box:Rect2i=boxes[i][0]
		for j in i:
			if boxes[i] in legacy and boxes[j] in legacy: continue
			var other:Rect2i=boxes[j][0]
			var gap:=maxi(boxes[i][1],boxes[j][1])
			if gap<4: gap=mini(boxes[i][1],boxes[j][1])
			if box.grow(gap).intersects(other): check(false,"Obras demasiado próximas %s %s"%[box,other])
			if gap>=3: least=mini(least,maxi(maxi(box.position.x-other.end.x,other.position.x-box.end.x),maxi(box.position.y-other.end.y,other.position.y-box.end.y)))
			pairs+=1
	print("Solares ",boxes.size()," · pares revisados ",pairs," · menor separación entre edificios ",least," m")
	check(pairs>0 and least>=3,"Márgenes entre obras")
	for t in sim.routes.towns:
		var reached:=true
		for h in t.huts: reached=reached and not t.nav.expedition(t.site.store,h.door).is_empty()
		for f in t.fields: reached=reached and not t.nav.expedition(t.site.store,f.gate).is_empty()
		for j in t.mill.sites.size(): reached=reached and not t.nav.expedition(t.site.store,t.mill.door(j)).is_empty()
		check(reached,"Accesos desde la plaza de "+sim.routes.NAMES[t.number])

func sample(sim:Sim,name:String):
	if saved.has(name): return
	saved[name]=true
	var file:=FileAccess.open(folder+name+".bin",FileAccess.WRITE)
	file.store_buffer(var_to_bytes([0,State.capture(sim)]))
	file.close()
	compare(sim,name)

func _initialize():
	var args:=OS.get_cmdline_user_args()
	previous="--previous" in args
	var seed_id:=31415
	var size:=192
	var add:=26
	for arg in args:
		if arg.begins_with("--seed="): seed_id=int(arg.get_slice("=",1))
		if arg.begins_with("--size="): size=int(arg.get_slice("=",1))
		if arg.begins_with("--add="): add=int(arg.get_slice("=",1))
	var sim:Sim
	var original:=[]
	var key:="antes" if previous else "%d-%d-%d"%[seed_id,size,add]
	folder=DIR+key+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if previous:
		var item:=Store._read("res://examples/barrios.sav",true)
		sim=State.restore(item.snapshot.world)
		var world:=State.capture(sim)
		world.region.erase("milling")
		check(var_to_bytes(world)==var_to_bytes(item.snapshot.world),"Fase 14 · edificios y habitantes intactos")
		original=lots(sim)
	else:
		sim=Sim.new(Sim.Basin.new(seed_id,{"size":size}),60,true)
		for i in add:
			if not sim.place(Sim.HUMAN,sim.town.site.store): check(false,"Llegada")
	var t:=sim.town
	var m:=t.mill
	var start:=sim.tick
	print("Valle ",key," · residentes ",t.living.size())
	while sim.tick-start<(18000 if previous else 42000):
		sim.advance()
		validate(sim)
		if sim.tick%120==0 and (not sim.routes.balanced() or not m.valid(t,{})):
			check(false,"Validación en "+str(sim.tick))
			break
		if sim.tick%1800==0:
			print("Paso ",sim.tick," · residentes ",t.living.size()," · camas ",t.family.beds(t)," · campos ",t.fields.size()," · obras ",m.sites," · grano ",t.grain," · stock ",t.stock," · tecnología ",t.tech.progress)
		if m.worker>=0:
			var p:=t.people[m.worker]
			if not p.walking():
				if p.task==t.RAISE: sample(sim,"obra")
				if p.task==t.GRIND: sample(sim,"molienda")
				if p.task==t.BAKE: sample(sim,"horno")
		if m.held>0: sample(sim,"ración")
		if m.completed==3 and m.eaten>=2 and m.worker>=0 and t.people[m.worker].task==t.GRIND and not t.people[m.worker].walking():
			sample(sim,"molino")
		if saved.has("molino") and pending.is_empty(): break
	while not pending.is_empty():
		sim.advance()
		validate(sim)
	print("Final ",sim.tick," · residentes ",t.living.size()," · camas ",t.family.beds(t)," · campos ",t.fields.size()," · edificios ",m.completed," · molido ",m.ground," · horneado ",m.baked," · consumido ",m.eaten)
	verify_lots(sim,original)
	check(m.completed==3 and m.ground>=m.baked and m.eaten>0 and sim.routes.balanced(),"Del grano al pan y balance de recursos")
	check(saved.has("molino"),"Molino funcionando")
	if m.completed==3:
		var bad:=State.capture(sim)
		bad.region.milling.villages[0][0][4]+=1
		check(State.restore(bad)==null,"Rechaza panes sin hornear")
		bad=State.capture(sim)
		bad.region.milling.villages[0][0][0][1]=m.sites[0]
		check(State.restore(bad)==null,"Rechaza solapamiento")
	print("MOLINOS | errores ",errors)
	quit(1 if errors else 0)
