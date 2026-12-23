extends "res://tests/war_save.gd"
const Arch=preload("res://tests/archipelago.gd")

func islands() -> Sim:
	if "--archive" in OS.get_cmdline_user_args():
		return State.restore(FileAccess.open("res://build/lab/soberania/islands.bin",FileAccess.READ).get_var())
	var sim:=Arch.islands(28)
	for i in 28:
		if not sim.place(sim.HUMAN,Vector2i(32,0)): return null
	var n:=sim.routes
	for i in 12000:
		sim.advance()
		if n.towns.size()!=2 or n.road(0,1)>=0: return null
		if n.towns[0].port.connects(n.towns[0],n.towns[1]): return sim
	return null

func verify(sim:Sim,label:String):
	var data:=var_to_bytes(State.capture(sim))
	var copy:=State.restore(bytes_to_var(data))
	check(copy!=null and data==var_to_bytes(State.capture(copy)) and sim.routes.balanced(),"Guardado naval y recursos · "+label)

func _council(sim:Sim):
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	var t:=n.towns[0]
	r.court.houses[0].prestige=85
	r._change(r.pair(0,1),t.family.clock,-85,"Rivalidad")
	for i in 25: sim.place(sim.HUMAN,t.site.store)
	t.guard.roster(t,n,true)
	var supply:=maxi(0,n._space(t,t.GRAIN)-3)
	t.grain+=supply
	t.harvested+=supply
	check(s.can_conquer(n,0,1),"La IA puede llegar por mar a la capital rival")
	s._open_front(n,0,1,s._assess(n),"Control de la costa",0)
	check(s.at_war(0) and t.port.job==t.port.TRANSPORT,"La IA organiza la expedición sin intervención manual")
	verify(sim,"expedición autónoma")

func _initialize():
	var sim:=islands()
	if not sim:
		check(false,"Se requieren dos islas con puertos")
		quit(1)
		return
	var n:=sim.routes
	var s:=n.strategy
	var a:=n.towns[0]
	var h:=a.port
	check(n.road(0,1)<0 and s.reachable(n,0,1),"Ruta marítima sin carretera")
	_council(State.restore(State.capture(sim)))
	var id:=s.incite(n,0,1)
	check(id>0 and not s.fronts.is_empty() and h.job==h.TRANSPORT,"Movilización del transporte")
	if s.fronts.is_empty():
		quit(1)
		return
	var f:Dictionary=s.fronts[0]
	var crew:Array=f.party.duplicate()
	check(crew.size()<=a.Family.Rules.NAVAL_CAPACITY and crew[0]==a.guard.captain,"Capitán y plazas del barco")
	verify(sim,"reunión")
	var sailing:=false
	var landed:=false
	var battle:=false
	var back:=false
	for step in 2200:
		sim.advance()
		if h.underway() and not sailing and h.elapsed>15:
			sailing=true
			print("Travesía en ",sim.tick," de ",h.duration," días")
			verify(sim,"travesía")
			var partial:=State.restore(State.capture(sim))
			if partial:
				var lost:=partial.town.people[crew[-1]]
				lost.service.health=0
				partial.wild.risk._loss(partial,lost,"rayo")
				check(partial.town.port.crew.size()==crew.size()-1 and partial.town.port.underway(),"Una baja no cancela la expedición")
				verify(partial,"baja en el barco")
				partial.routes.strategy.peace(partial.routes,0,1,"Prueba de media vuelta",true)
				verify(partial,"retirada desde el agua")
		if f.get("sea",0)==s.Fleet.ASHORE and not landed:
			landed=true
			verify(sim,"desembarco")
		if f.battle_at>=0 and not battle:
			battle=true
			verify(sim,"ataque en la otra isla")
			s.peace(n,0,1,"Desmovilización naval",true)
			verify(sim,"reembarque")
		if h.phase==h.BACK and not back:
			back=true
			verify(sim,"retirada por mar")
		if s.fronts.is_empty(): break
	check(sailing and landed and battle and back,"Trayecto de ida, avance, combate y regreso")
	check(h.ready() and s.deployed.is_empty() and s.fronts.is_empty(),"Transporte y tropas liberados")
	for who in crew:
		var p:=a.people[who]
		check(not p.booked and p.village==0 and a.nav.regions[a.nav.index(p.cell)]==a.nav.regions[a.nav.index(a.site.store)],"Regreso a la aldea de origen · "+str(who))
	verify(sim,"regreso a casa")
	print("FLOTA · errores ",errors)
	quit(int(errors>0))
