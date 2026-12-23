extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Sim=State.Sim
const LAB:="res://build/lab/archipielago/"
const PLAZA:=Vector2i(-32,0)
var failures:=0
var seen:={}
var settlers:Array[int]=[]
var crew_count:=0
var suffix:=""

func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)
	else: print("OK · ",label)

static func islands(population:int,seed_id:=54421,second:=Vector2i(32,0)) -> Sim:
	var map:=Sim.Basin.new(seed_id,{"size":144,"rivers":0,"lakes":0,"mountains":0,"hills":0,"rolling":0,"plains":100,"layout":1})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	var e:=map.edits
	for center:Vector2i in [PLAZA,second]:
		var stamp:={}
		for y in range(-24,25):
			for x in range(-24,25):
				if Vector2(x,y).length()<=24.: stamp[center+Vector2i(x,y)]=1.
		e.begin()
		e.paint(sim,e.LAND,stamp,.8)
		e.commit()
	for i in population:
		if not sim.place(sim.HUMAN,PLAZA): return null
	return sim

func checkpoint(sim:Sim,stage:String):
	if seen.has(stage): return
	seen[stage]=sim.tick
	var snapshot:=State.capture(sim)
	var file:=FileAccess.open(LAB+stage+suffix+".bin",FileAccess.WRITE)
	file.store_var(snapshot)
	file.close()
	var copy:=State.restore(snapshot)
	check(copy!=null,"Recarga "+stage+" en "+str(sim.tick))
	if copy==null: return
	var a:=sim.town.port
	var b:=copy.town.port
	check(a.job==b.job and a.phase==b.phase and a.crew==b.crew and sim.nav.occupied==copy.nav.occupied and sim.routes.total()==copy.routes.total() and copy.routes.balanced(),"Tripulación, habitantes, reservas y economía "+stage)
	if a.underway(): check(a.sample(sim.town,a.fraction()).is_equal_approx(b.sample(copy.town,b.fraction())),"Misma posición al navegar")
	for i in 4: copy.advance()

func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LAB))
	var args:=OS.get_cmdline_user_args()
	var sim:Sim
	var count:=28
	if args.size()>0: count=int(args[0])
	var resume:=args.size()>1 and args[1]!="-"
	var nearby:="cerca" in args
	if resume:
		suffix="-continuar"
		sim=State.restore(FileAccess.open(LAB+args[1]+".bin",FileAccess.READ).get_var())
	else: sim=islands(count,54421,Vector2i(24,0)) if nearby else islands(count)
	if args.size()>3: suffix="-"+args[3]
	check(sim!=null and sim.town!=null,"Fundación en océano vacío")
	if not sim:
		quit(1)
		return
	var t:=sim.town
	var net:=sim.routes
	var p:=t.port
	print("Plaza ",t.site.store," manantial ",t.site.water," personas ",net.total())
	var prior:=""
	var arrived:=-1
	var limit:=13000 if args.size()<3 else int(args[2])
	while sim.tick<limit:
		sim.advance()
		var status:="%d-%d-%d-%d"%[p.job,p.phase,net.mode,net.leg]
		if prior!=status or sim.tick%720==0:
			print("t=",sim.tick," ",status," pop ",net.total()," casas ",t.completed," parcelas ",t.fields.size()," depósitos ",t.stock," grano ",t.grain," muelle ",t.culture.dock," casco ",p.built," viajes ",p.trips," reconocimientos ",p.surveys," candidatos ",net.charter.shortlist.size()," grupo ",net.party.size())
			prior=status
		if t.culture.dock!=t.Site.NONE: checkpoint(sim,"muelle")
		if p.job==p.BUILD and p.built>=36: checkpoint(sim,"astillero")
		if p.job==p.SURVEY and p.underway() and p.fraction()>.25: checkpoint(sim,"exploracion")
		if p.job==p.COLONY and net.mode==net.FOUND:
			if net.leg==net.GATHER and net.charter.cursor>1600: checkpoint(sim,"preparativos")
			if net.leg==net.OUT:
				if settlers.is_empty():
					settlers.assign(net.party)
					crew_count=p.crew.size()
					check(crew_count==settlers.size()+1 and settlers.size()>=4,"Colonos y piloto")
					check(net.towns.size()==2 and net.towns[1].site.store.x>0 and net.road(0,1)<0,"Destino en la otra isla, sin ruta anticipada")
					if nearby: check(t.crossing.seaway!=null and t.crossing.seaway.complete(),"Ya existe un puente a la isla vacía")
					check(p.target.is_equal_approx(net.towns[1].port.berth(net.towns[1],true)),"Desembarco en la costa elegida")
				if p.fraction()>.44: checkpoint(sim,"travesia")
				var pos:=p.sample(t,p.fraction())
				if sim.map.edits.depth_at(sim.map,Vector2i(roundi(pos.x),roundi(pos.z)))<=.35:
					check(false,"El barco no debe cruzar tierra")
					break
		if p.colonies>0 and arrived<0:
			arrived=sim.tick
			var b:=net.towns[1]
			if nearby: check(net.road(0,1)>=0,"Nuevo camino al desembarcar")
			check(b.port.parent==0 and b.founded==sim.tick and b.living.size()==settlers.size(),"Población y origen de la colonia")
			for id in settlers: check(t.people[id].village==1 and t.people[id].cell==b.site.water and sim.nav.walkable(b.site.water),"Desembarco del colono "+str(id))
			check(b.seeds+b.grain==8 and b.huts[0].delivered==Vector2i(6,3),"Entrega de cereal y materiales")
			check(p.job==p.FERRY and p.crew.size()==1,"El piloto regresa solo")
			checkpoint(sim,"desembarco")
		if arrived>0 and p.job!=p.FERRY:
			checkpoint(sim,"regreso")
			if net.towns[1].completed>0 or sim.tick-arrived>900: break
		if failures>=4: break
	check(arrived>0 and p.colonies>0 and seen.has("regreso"),"Desarrollo autónomo y retorno")
	if not resume:
		for key in ["muelle","astillero","exploracion","preparativos","travesia","desembarco","regreso"]:
			check(seen.has(key),"Etapa "+key)
	if arrived>0: check(net.towns[1].completed>0,"La colonia construye una vivienda")
	check(net.balanced(),"Cuentas regionales equilibradas")
	print("ARCHIPIÉLAGO · ",seen," · errores ",failures)
	quit(int(failures>0))
