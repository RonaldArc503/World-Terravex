extends SceneTree
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
const Kin=Town.Family
var errors:=0

func verify(ok:bool,label:String):
	if ok: return
	if errors<8: push_error(label)
	errors+=1

func _initialize():
	var seeds:=[31415]
	var duration:=100
	for arg in OS.get_cmdline_user_args():
		if arg=="--many": seeds=[31415,31416,414,42,8765]
		if arg.begins_with("--years="): duration=int(arg.get_slice("=",1))
	for n in seeds: run(n,duration)
	print("DEMOGRAFÍA | errores ",errors)
	quit(1 if errors else 0)

func run(n:int,years:int):
	var sim:=Sim.new(Basin.new(n),60,true)
	var t:=sim.town
	var family:=t.family
	var peak:=0
	var gen:=1
	var workers:=0
	var trades:=t.trades
	var roles:={}
	var masters:={}
	var taught:={}
	var working_heirs:={}
	var previous_tools:=0
	var first:=0
	for tick in years*Kin.YEAR:
		sim.advance()
		peak=maxi(t.living.size(),peak)
		if family.births>0 and first==0: first=t.tick
		if t.tick%20: continue
		for local in sim.routes.towns:
			for resident in local.living:
				if resident.age>=18: continue
				if resident.task in [Town.MEET,Town.MIGRATE]:
					verify(resident.id in sim.routes.party and sim.routes.mode in [Sim.Routes.MOVE,Sim.Routes.FOUND],"Viaje familiar")
				verify(resident.cargo==Town.EMPTY and resident.task in [Town.IDLE,Town.ROAM,Town.REST,Town.EAT,Town.EAT_GRAIN,Town.DRINK,Town.STUDY,Town.MEET,Town.MIGRATE],"Actividad del menor")
		var count:={}
		verify(trades.tools.size()>=previous_tools and trades.tools.size()<=Town.Trades.MAX_TOOLS,"Herramientas")
		previous_tools=trades.tools.size()
		for item in trades.tools:
			verify(item.y==-1 or t.people[item.y].alive,"Titular de herramienta")
		for h in t.huts:
			if h.owner>=0: verify(t.people[h.owner].alive and h.stage==4 and h.kind in [Town.HOUSE,Town.SHELTER],"Titular de casa")
		var delivered:=0
		var stored:=t.stock+Town.Trades.TOOL_COST*t.trades.tools.size()+t.tech.materials()+t.culture.materials()+t.crossing.materials()+t.port.materials()+t.wards.materials()+t.mill.materials()+t.works.materials()
		var food:=t.grain+t.grain_meals+t.mill.flour+t.mill.bread+t.extra_seed
		var seeds:=t.seeds+t.sown
		for h in t.huts: stored+=h.delivered
		for f in t.fields: delivered+=f.harvests
		var children:=0
		var elders:=0
		var pairs:=0
		for p in t.living:
			verify(p.alive and p==t.people[p.id] and t.nav.walkable(p.cell) and t.nav.occupied[t.nav.index(p.cell)]>0,"Identidad y posición")
			match p.cargo:
				Town.GRAIN:
					food+=p.load_count
					delivered-=1
				Town.SEED: seeds+=1
				Town.WOOD: stored.x+=p.load_count
				Town.STONE: stored.y+=p.load_count
			if p.trade>=0 and p.age>=18:
				roles[p.trade]=true
				if p.skill[p.trade]>=70: masters[p.id]=true
				if p.received>0 and trades.knows(p,p.trade): working_heirs[p.id]=true
			if p.lessons>0:
				verify(p.teacher in [p.mother,p.father] and p.teacher>=0,"Docente")
				taught[p.id]=true
			if p.peer>=0:
				verify(t.people[p.peer].peer==p.id and t.people[p.peer].alive,"Clase")
			if p.partner>=0:
				var mate:=t.people[p.partner]
				verify(p.age>=18 and mate.alive and mate.partner==p.id and not family.related(t,p.id,p.partner),"Pareja")
				if p.female: pairs+=1
			if p.generation>1:
				gen=maxi(gen,p.generation)
				verify(t.people[p.mother].children.has(p.id) and t.people[p.father].children.has(p.id),"Filiación")
				if p.age>=18 and p.trips>0: workers+=1
			if p.age<18:
				children+=1
			if p.age>=60: elders+=1
			count[p.home]=count.get(p.home,0)+1
			if t.completed>=2: verify(count[p.home]<=t.huts[p.home].beds(),"Camas")
		if sim.routes.towns.size()==1:
			verify(food+delivered==t.harvested and seeds==Town.SEED_BAGS+delivered+t.extra_seed,"Grano y semillas")
			verify(stored==Vector2i(t.eco.logged,t.eco.quarried),"Materiales")
		else: verify(sim.routes.balanced(),"Conservación entre aldeas")
		if t.completed>=2: verify(family.expected(t)<=family.beds(t),"Sin plaza para nacimiento")
		verify(t.living.size()==6+family.births+family.arrivals-family.deaths+t.immigrants-t.emigrants,"Balance de población")
		verify(t.grain>=t.held_grain and t.pantry>=t.held_meals,"Comidas")
		for p in t.people:
			if not p.alive: verify(p.cargo==Town.EMPTY and p.task==Town.IDLE and p.partner<0 and p.plot<0 and p.sheltered==false,"Baja")
		if t.tick%(Kin.YEAR*10)==0:
			print("Oficios ",roles.keys()," maestros ",masters.size()," clases ",trades.lessons," alumnos ",taught.size()," útiles ",trades.tools.size()," sucesiones ",trades.successions," heredados ",trades.inherited_tools," casas ",trades.inherited_homes," retornos ",trades.returned)
			print(n," año ",family.clock/Kin.YEAR," vivos ",t.living.size()," parejas ",pairs," menores ",children," mayores ",elders," nac. ",family.births," bajas ",family.deaths," llegadas ",family.arrivals," plazas ",family.beds(t)," obras ",t.completed,"/",t.huts.size()," campos ",t.fields.size()," comida ",t.grain+t.pantry," almacén ",t.stock," gen ",gen)
	if years>=24: verify(peak>6 and t.completed>5 and t.fields.size()>3,"Expansión "+str(n))
	if years>=60: verify(gen>=3 and workers>0,"Relevo "+str(n))
	if years>=300: verify(family.deaths>0,"Mortalidad "+str(n))
	if years>=35: verify(trades.lessons>0 and roles.size()>=3,"Aprendizaje")
	if years>=300: verify(trades.inherited_tools>0 and trades.inherited_homes>0 and working_heirs.size()>0,"Herencia")
	print("Oficios ",roles.keys()," maestros ",masters.size()," lecciones ",trades.lessons," alumnos ",taught.size()," herramientas ",trades.tools.size()," sucesiones ",trades.successions," útiles heredados ",trades.inherited_tools," casas heredadas ",trades.inherited_homes," retornos ",trades.returned," herederos con su útil de oficio ",working_heirs.size())
	print("Semilla ",n," · primer nacimiento ",first*.1," s · máximo ",peak," · generación ",gen," · nacimientos ",family.births," · fallecimientos ",family.deaths)
