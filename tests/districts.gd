extends "res://tests/war_save.gd"
const DIR:="res://build/lab/barrios/"
var saved:={}
var personal:=false

func sample(sim:Sim,label:String,t:Sim.Settlement):
	if saved.has(label): return
	saved[label]=true
	var data:=State.capture(sim)
	var bytes:=var_to_bytes(data)
	if not personal:
		var file:=FileAccess.open(DIR+label+".bin",FileAccess.WRITE)
		file.store_buffer(var_to_bytes([t.number,data]))
		file.close()
	print("Muestra ",label," · paso ",sim.tick," · aldea ",t.number)
	var copy:=State.restore(bytes_to_var(bytes))
	check(copy!=null and var_to_bytes(State.capture(copy))==bytes,"Restauración exacta de "+label)
	if not copy: return
	for k in 160: copy.advance()
	pending[label]=[sim.tick+160,var_to_bytes(State.capture(copy))]

func density(t:Sim.Settlement) -> Vector2i:
	var counts:={}
	var center:=0
	var peak:=0
	for p in t.living:
		if p.cell.distance_to(t.site.store)<6.: center+=1
		if p.sheltered or p.task==t.SAIL: continue
		counts[p.cell]=counts.get(p.cell,0)+1
		peak=maxi(peak,counts[p.cell])
	return Vector2i(center,peak)

func report(t:Sim.Settlement):
	print(t.tick," · población ",t.living.size()," camas ",t.family.beds(t)," casas ",t.huts.size()-5," campos ",t.fields.size()," centro y pico ",density(t)," pozos ",t.wards.wells.size()," patio ",t.wards.yard," torres ",t.wards.towers.size()," arcos/espadas ",t.tech.forged," prácticas ",t.wards.drills," almacén ",t.stock)

func practice():
	var src:Array=bytes_to_var(FileAccess.get_file_as_bytes(DIR+"patio.bin"))
	var sim:=State.restore(src[1])
	var t:=sim.town
	report(t)
	check(not t.tech.bows.is_empty() and not t.tech.swords.is_empty(),"Maniobras conjuntas")
	var corrupted:Dictionary=State.capture(sim)
	corrupted=bytes_to_var(var_to_bytes(corrupted))
	var items:Array=corrupted.region.districts.villages[t.number]
	items[1][2].append(t.tech.bows[0])
	check(State.restore(corrupted)==null,"Se rechaza el mismo arco dos veces")
	corrupted=bytes_to_var(var_to_bytes(State.capture(sim)))
	var wells:Array=corrupted.region.districts.villages[t.number][0][0]
	wells[0]=t.wards.yard
	check(State.restore(corrupted)==null,"Se rechaza un pozo sobre el patio")
	var start:=t.wards.drills
	for i in 2400:
		sim.advance()
		if t.wards.towers.size()>=2: break
	check(t.wards.drills>start and t.wards.towers.size()>=2 and sim.routes.balanced(),"Fin de los ejercicios y construcción de dos torres")
	report(t)
	print("PATIO | errores ",errors)
	quit(1 if errors else 0)

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var args:=OS.get_cmdline_user_args()
	if "--practice" in args:
		practice()
		return
	personal="--local" in args
	var battle:="--battle" in args
	var item:=Store._read(DIR+"local0.sav" if personal else "res://examples/navegacion.sav",true)
	var sim:=State.restore(item.snapshot.world)
	if not sim:
		check(false,"Cargar")
		quit(1)
		return
	var original:=State.capture(sim)
	original.region.erase("districts")
	original.region.erase("milling")
	check(var_to_bytes(original)==var_to_bytes(item.snapshot.world),"Fase 13 · identidades, caminos y recursos")
	var t:=sim.town
	var initial_fields:=t.fields.size()
	var r:=sim.routes
	report(t)
	if not battle:
		var amount:=88-t.living.size()
		for i in amount:
			if not sim.place(Sim.HUMAN,t.site.store):
				check(false,"Incorporar vecinos")
				break
		report(t)
	var start:=sim.tick
	var avg:=0
	var peak:=0
	var samples:=0
	var limit:=360*95 if battle else 18000
	while sim.tick<start+limit or not pending.is_empty():
		sim.advance()
		var elapsed:=sim.tick-start
		for label in pending.keys():
			if sim.tick!=pending[label][0]: continue
			check(var_to_bytes(State.capture(sim))==pending[label][1],label+" · 160 pasos idénticos")
			pending.erase(label)
		if elapsed%30==0:
			var ok:=r.balanced() and r.campaign.valid(r)
			for village in r.towns: ok=ok and village.tech.valid(village,r) and village.wards.valid(village,r,{})
			if not ok:
				check(false,"Inventarios y plazas en "+str(sim.tick))
				for village in r.towns: print("Tec ",village.tech.valid(village,r)," obras ",village.wards.valid(village,r,{})," balance ",r.balanced())
				break
			if elapsed>=1200:
				var m:=density(t)
				avg+=m.x
				peak+=m.y
				samples+=1
		if elapsed%900==0: report(t)
		if not battle:
			if not t.wards.wells.is_empty(): sample(sim,"pozo",t)
			if t.wards.drills>0 and t.wards.practice>=2 and t.tech.total(2)>0 and t.tech.total(3)>0:
				var ready:=0
				for p in t.living:
					if p.task==t.TRAIN and not p.walking() and p.gear&12: ready+=1
				if ready>=2: sample(sim,"patio",t)
			if not t.wards.towers.is_empty() and elapsed>1200: sample(sim,"torre",t)
			if elapsed>1600 and t.family.beds(t)>=t.family.expected(t) and t.fields.size()>initial_fields and t.fields.size()>=ceili(t.living.size()/3.) and t.wards.wells.size()>=3: sample(sim,"barrios",t)
			if saved.has("barrios") and saved.has("patio") and saved.has("torre") and pending.is_empty() and elapsed>=3600: break
		elif r.mode==r.WAR:
			var a:=r.towns[r.origin]
			if a.wards.yard!=a.Site.NONE and r.leg==r.GATHER: sample(sim,"convocatoria",a)
			if r.leg==r.OUT and not a.tech.bows.is_empty() and not a.tech.swords.is_empty():
				if r.campaign.battle_at<0: sample(sim,"marcha",a)
				elif t.tick-r.campaign.battle_at==52: sample(sim,"batalla",a)
			if r.leg==r.BACK and saved.has("batalla"):
				sample(sim,"regreso",a)
				if pending.is_empty(): break
		if battle and saved.has("regreso") and pending.is_empty(): break
	report(t)
	if not battle:
		print("Media en radio de 6 m ",float(avg)/maxi(samples,1)," · media del máximo por casilla ",float(peak)/maxi(samples,1))
		print("Agua · bebidas ",t.wards.draws," cubos ",t.wards.irrigated)
		check(samples>0 and avg<float(t.living.size()*samples)*.34,"Distribución alrededor del núcleo")
		check(t.family.beds(t)>=t.family.expected(t) and t.fields.size()>initial_fields and t.fields.size()>=ceili(t.living.size()/3.),"Vivienda y campos suficientes")
		check(t.wards.draws>0 and t.wards.irrigated>0 and t.wards.wells.size()>=3,"Agua de varios pozos")
		check(t.wards.drills>0 and t.tech.total(2)>0 and t.tech.total(3)>0 and not t.wards.towers.is_empty(),"Entrenamiento y producción de armas")
	else:
		for village in r.towns: print("Aldea ",village.number," · salvas ",village.wards.volleys," pérdidas ",village.tech.broken)
		check(saved.has("batalla") and saved.has("regreso"),"Arqueros y caballeros en batalla")
	check(r.balanced(),"Balance final")
	print("DISTRITOS | errores ",errors)
	quit(1 if errors else 0)
