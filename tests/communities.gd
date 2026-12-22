extends SceneTree

const Sim=preload("res://simulation/walkers.gd")
const Town=Sim.Settlement
const Network=Sim.Routes
var errors:=0

func verify(ok:bool,label:String):
	if ok: return
	if errors<5: push_error(label)
	errors+=1

func _initialize():
	var seeds:=[31415]
	var years:=110
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="): seeds=[int(arg.get_slice("=",1))]
		if arg=="--many": seeds=[31415,31416,414,42,8765]
		if arg.begins_with("--years="): years=int(arg.get_slice("=",1))
	for n in seeds: run(n,years)
	print("COMUNIDADES | errores ",errors)
	quit(1 if errors else 0)

func run(n:int,years:int):
	var config:Dictionary={}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="): config.size=int(arg.get_slice("=",1))
	var sim:=Sim.new(Sim.Basin.new(n,config),60,true)
	print("Mapa ",sim.map.settings.size," m")
	var r:=sim.routes
	var worst:=0
	var at:=0
	for k in years*360:
		var now:=Time.get_ticks_usec()
		sim.advance()
		var cost:=Time.get_ticks_usec()-now
		if cost>worst:
			worst=cost
			at=sim.tick
		if r.news_at==sim.tick and (r.swaps<3 or r.mode!=Network.IDLE or "muda" in r.notices[-1] or "funda" in r.notices[-1]):
			print(n," paso ",sim.tick," ",r.notices[-1])
		if sim.tick%20==0:
			verify(r.campaign.valid(r),"Campaña "+str(sim.tick))
			var occupied:={}
			for village in r.towns:
				verify(village.wards.valid(village,r,occupied),"Barrios "+str(sim.tick))
				verify(village.mill.valid(village,occupied),"Molienda "+str(sim.tick))
				verify(village.works.valid(village,r,occupied),"Fortificación "+str(sim.tick))
			verify(r.fishery.valid(r),"Navegación "+str(sim.tick))
			for i in r.realms.seats.size():
				verify(r.towns[i].culture.valid(r.towns[i],r),"Cultura "+str(sim.tick))
				verify(r.towns[i].tech.valid(r.towns[i],r),"Tecnología "+str(sim.tick))
				var seat:Dictionary=r.realms.seats[i]
				verify(r.realms.seats[seat.capital].capital==seat.capital,"Capital")
				if seat.leader>=0:
					var leader:=sim.town.people[seat.leader]
					verify(leader.alive and leader.village==i and (leader.age>=18 or (r.realms.court.active and r.realms.court.houses[i].regent>=0)),"Gobernante")
			var land:=r.territory
			for id in land.sizes.size():
				verify(land.crowns[id]==r.realms.seats[id].capital,"Corona territorial")
				var village:=r.towns[id]
				if not village.living.is_empty():
					verify(land.at(village.site.store)==id,"Plaza de %d en %d"%[id,sim.tick])
			verify(r.balanced(),"Balance en "+str(sim.tick))
			var heads:=0
			for t in r.towns:
				var size:=6 if t.number==0 else 0
				size+=t.family.births-t.family.deaths+t.family.arrivals+t.immigrants-t.emigrants
				verify(size==t.living.size(),"Población local")
				verify(t.grain>=t.held_grain and t.grain+t.imports[Town.GRAIN]<=t.grain_capacity() and t.pantry>=t.held_meals,"Comida")
				verify(t.stock.x>=0 and t.stock.y>=0 and t.stock.x+t.imports[Town.WOOD]<=32 and t.stock.y+t.imports[Town.STONE]<=18,"Materiales en %d · aldea %d · stock %s · importación %s"%[sim.tick,t.number,t.stock,t.imports])
				if t.completed>=2: verify(t.family.expected(t)<=t.family.beds(t),"Vivienda")
				for p in t.living:
					heads+=1
					verify(p.village==t.number and p.alive and t.people[p.id]==p and t.nav.walkable(p.cell),"Residencia")
					if p.partner>=0: verify(t.people[p.partner].village==t.number,"Pareja separada")
					if p.age<18 and p.mother>=0:
						for id in [p.mother,p.father]:
							verify(not t.people[id].alive or t.people[id].village==t.number,"Menor separado")
				for h in t.huts:
					if h.owner>=0: verify(t.people[h.owner].village==t.number and t.people[h.owner].alive,"Propiedad")
			for p in sim.town.people:
				if p.alive: heads-=1
			verify(heads==0,"Residentes")
		if sim.tick%3600==0:
			for village in r.towns:
				if village.number==0 or village.granary>=0 or village.founded==0: continue
				print("Colonia ",village.number," · búsqueda ",village.plan.project," radio ",village.plan.radius," · cosecha ",village.harvested," · obras ",village.huts.map(func(h): return [h.kind,h.stage,h.delivered]))
			var info:=[]
			for t in r.towns:
				info.append([t.living.size(),t.completed,t.fields.size(),t.grain,t.pantry,t.stock])
			print(n," año ",sim.tick/360," aldeas [pob., edificios, campos, grano, fruta, materiales] ",info," trueques ",r.swaps," colonos ",r.settlers," mudanzas ",r.migrants," estado ",r.mode,"/",r.leg)
	verify(r.towns.size()>=2 and r.settlers>=4,"Fundación "+str(n))
	verify(r.swaps>0,"Trueque "+str(n))
	verify(r.migrants>0,"Mudanza "+str(n))
	for t in r.towns:
		verify(t.living.size()>0 and t.completed>=2 and t.harvested>0,"Actividad "+str(n)+" "+str(t.number))
	for path in r.roads:
		for i in range(1,path.size()):
			verify(sim.nav.edge_clear(Vector2i(path[i-1]),Vector2i(path[i])),"Ruta cortada")
	for t in r.towns:
		print(n," industria ",t.number," obras ",t.mill.completed," molido ",t.mill.ground," panes ",t.mill.baked," consumidos ",t.mill.eaten)
		print(n," barrio ",t.number," camas ",t.family.beds(t)," pozos ",t.wards.wells.size()," patio ",t.wards.yard," torres ",t.wards.towers.size()," armas ",t.tech.forged," pérdidas ",t.tech.broken," salvas ",t.wards.volleys," prácticas ",t.wards.drills)
		print(n," puerto ",t.number," barco ",t.port.built," exploración ",t.port.reach," capturas ",t.port.caught," consumo ",t.port.eaten," trueques fluviales ",t.port.sales," colonias ",t.port.colonies," origen ",t.port.parent)
		print(n," aldea ",t.number," cultura ",t.culture.nombre()," · ",t.culture.creencia()," · ",t.culture.rites," ritos · ",t.culture.STYLES[t.culture.style]," · fogata ",t.culture.fire," · muelle ",t.culture.dock," · estatua ",t.culture.statue," · puente ",t.crossing.span)
		print(n," aldea ",t.number," avances ",t.tech.progress," fabricación ",t.tech.made," pérdidas ",t.tech.lost," bajas ",t.tech.fallen.size())
	for t in r.towns:
		var w:=t.works
		print(n," aldea ",t.number," · tramos ",w.sections.size()," · puertas ",w.gates.size()," · asedios ",w.sieges," · brechas ",w.breaches," · reparaciones ",w.repairs)
	print(n," · Territorio por aldea (m²) ",r.territory.sizes," · total ",r.territory.occupied.size()," · celdas actualizadas ",r.territory.updates)
	print(n," caminos ",r.links.size()," · adoquines ",sim.nav.paved.size())
	print(n," guerras ",r.campaign.wars," conquistas ",r.campaign.conquests," independencias ",r.campaign.revolts)
	print(n," gobiernos ",r.realms.seats," relaciones ",r.realms.ties)
	for line in r.realms.history: print(line)
	print(n," pico (µs) ",worst," en ",at," intercambios ",r.swaps," entregas ",r.exchanged," visitas ",r.uses)
