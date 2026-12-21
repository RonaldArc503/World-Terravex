extends SceneTree
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")
const Town=preload("res://simulation/settlement.gd")
var errors:=0

func verify(ok:bool,label:String):
	if ok: return
	if errors<5: push_error(label)
	errors+=1

func _initialize():
	var seeds:=[31415,31416,414,42,8765]
	var long_run:="--long" in OS.get_cmdline_user_args()
	if long_run or "--short" in OS.get_cmdline_user_args(): seeds.resize(1)
	if "--large" in OS.get_cmdline_user_args(): seeds=[414]
	for n in seeds:
		var options:={"size":192}
		if "--large" in OS.get_cmdline_user_args(): options={"size":240,"rivers":2,"lakes":2,"trees":90,"mountains":15}
		var sim:=Sim.new(Basin.new(n,options),60,true)
		var t:=sim.town
		var milestones:=[]
		var first:=-1
		var stages:={}
		var peak:=0
		var late_harvest:=0
		var late_meals:=0
		var ticks:=18000 if long_run else 5200
		for i in ticks:
			sim.advance()
			peak=maxi(peak,t.grain)
			if i==11999:
				late_harvest=t.harvested
				late_meals=t.grain_meals
			verify(t.living.size()==6+t.family.births+t.family.arrivals-t.family.deaths+t.immigrants-t.emigrants,"Población")
			if t.completed>milestones.size(): milestones.append(t.tick)
			if first<0 and t.grain>0: first=t.tick
			var balance:=t.stock+Town.Trades.TOOL_COST*t.trades.tools.size()+t.tech.materials()+t.culture.materials()+t.crossing.materials()+t.port.materials()+t.wards.materials()+t.mill.materials()
			var fruit:=t.pantry+t.meals-t.grain_meals-t.port.eaten
			var food:=t.grain+t.grain_meals+t.mill.flour+t.mill.bread
			var bags:=t.seeds+t.sown
			var harvests:=0
			var delivered:=0
			for h in t.huts:
				balance+=h.delivered
				verify(h.used.x<=h.delivered.x and h.used.y<=h.delivered.y,"Gasto sin materiales")
			for f in t.fields:
				harvests+=f.harvests
				stages[f.stage]=true
				if f.worker>=0: verify(t.people[f.worker].plot==f.crop,"Reserva de campo")
			delivered=harvests
			for p in t.living:
				verify(t.nav.walkable(p.cell) and t.nav.occupied[t.nav.index(p.cell)]>0,"Paso por parcela")
				match p.cargo:
					Town.WOOD: balance.x+=p.load_count
					Town.STONE: balance.y+=p.load_count
					Town.FRUIT: fruit+=p.load_count
					Town.GRAIN:
						if p.task>=Town.MEET: continue
						food+=p.load_count
						delivered-=1
					Town.SEED: bags+=p.load_count
			verify(bags==Town.SEED_BAGS+delivered+t.extra_seed and t.seeds>=0,"Balance de semillas")
			if sim.routes.towns.size()==1:
				verify(food+delivered+t.extra_seed==t.harvested and fruit==t.eco.foraged,"Balance de alimentos")
				verify(balance==Vector2i(t.eco.logged,t.eco.quarried),"Balance de materiales")
			else: verify(sim.routes.balanced(),"Balance entre aldeas")
			verify(t.pantry>=t.held_meals and t.grain>=t.held_grain and t.grain<=t.grain_capacity(),"Capacidad de granero")

			verify(t.stock.x>=0 and t.stock.y>=0 and t.stock.x<=Town.DEPOT_LIMIT.x and t.stock.y<=Town.DEPOT_LIMIT.y,"Capacidad de almacén")
			if i%500==0 and "--short" in OS.get_cmdline_user_args():
				print(i," edificios ",t.completed,"/",t.huts.size()," campos ",t.fields.size()," grano ",t.grain," stock ",t.stock," plan ",t.plan.project)
		verify(t.completed>=5 and t.lodge>=0 and t.granary>=0 and t.depot>=0,"Edificios "+str(n))
		verify(t.fields.size()>=2 and stages.size()==6 and t.grain_meals>0 and t.harvested>20,"Ciclo de cultivo "+str(n))
		verify(t.withdrawn.x>=22 and t.withdrawn.y>=6,"Uso de reservas")
		if long_run:
			verify(t.harvested>late_harvest and t.grain_meals>late_meals,"Producción detenida")
			print("30 minutos | máximo del granero ",peak,"/",t.grain_capacity()," | últimos 10 minutos de cosecha ",t.harvested-late_harvest," y raciones ",t.grain_meals-late_meals)
		var soils:=[]
		for f in t.fields:
			soils.append(roundi(f.fertility*100.))
			verify(not t.nav.expedition(t.site.store,f.gate).is_empty(),"Acceso al campo")
		for h in t.huts:
			verify((h.stage<4 or h.used==h.total()) and not t.nav.expedition(t.site.store,h.door).is_empty(),"Acceso y coste")
		verify(not t.nav.expedition(t.site.store,t.site.water).is_empty(),"Acceso al agua")
		print(n," | hitos (ticks) ",milestones," | primera entrega ",first," | suelo % ",soils," | cosechado ",t.harvested," | raciones ",t.grain_meals," | grano ",t.grain," | almacén ",t.stock," | retirado ",t.withdrawn)
	print("AGRICULTURA | errores ",errors)
	quit(1 if errors else 0)
