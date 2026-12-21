extends "res://tests/war_save.gd"
const Town=Sim.Settlement

static func far_cell(sim:Sim,other:=false,interior:=false) -> Vector2i:
	var home:=sim.town.site.store
	var nav:=sim.nav
	var region:=nav.regions[nav.index(home)]
	for y in range(nav.area.position.y+17,nav.area.end.y-14,5):
		for x in range(nav.area.position.x+16,nav.area.end.x-15,5):
			var c:=Vector2i(x,y)
			if not nav.walkable(c) or nav.sizes[nav.regions[nav.index(c)]]<750: continue
			if (nav.regions[nav.index(c)]!=region)!=other: continue
			var margin:=sim.map.distance_to_bank(x,y)
			if margin<7. or (margin>14. and not interior) or (interior and margin<30.): continue
			var near:=false
			for t in sim.routes.towns:
				if c.distance_to(t.site.store)<42.: near=true
			if not near and nav.grade_at[nav.index(c)]<.08 and sim.host(c)==null: return c
	return Town.Site.NONE

func group(sim:Sim,place:Vector2i,n:int) -> bool:
	var r:=sim.routes
	var index:=r.towns.size()
	var count:=r.total()
	var at:=Time.get_ticks_usec()
	if place==Town.Site.NONE or not sim.place(Sim.HUMAN,place):
		check(false,"Sin aldea en "+str(place))
		return false
	var ms:=(Time.get_ticks_usec()-at)*.001
	var t:=r.towns.back() as Town
	print("Fundación ",index," en ",place," · agua ",t.site.water," · interior ",t.inland()," · ms ",ms)
	var grid:=r.territory
	check(grid.at(place)==index and t.culture.livery==grid.colors[index],"Territorio propio al fundar en pausa")
	for j in index:
		check(grid.colors[j]!=grid.colors[index],"Color propio frente al concejo "+str(j))
	check(t.number==index and t.pioneer and t.site.store==place and t.living.size()==1 and t.living[0].cell==place,"Un fundador en el punto elegido")
	check(r.realms.seats[index].capital==index and r.realms.seats[index].leader==t.living[0].id,"Concejo independiente")
	for id in n-1:
		if not sim.place(Sim.HUMAN,place): return false
	check(t.living.size()==n and r.total()==count+n and r.towns.size()==index+1,"Un humano por clic en la misma aldea")
	check(t.seeds==0 and t.stock==Vector2i.ZERO and t.grain==0 and r.balanced(),"Sin materiales ni grano regalados")
	return true

func _initialize():
	var existing:="--existing" in OS.get_cmdline_user_args()
	var sim:Sim
	if existing:
		sim=State.restore(Store._read("res://examples/batalla.sav",true).snapshot.world)
	else:
		sim=Sim.new(Sim.Basin.new(31415,{"size":192}),60,true)
	var r:=sim.routes
	if "--convoy" in OS.get_cmdline_user_args():
		while sim.tick<30000 and not (r.mode==r.FOUND and r.leg==r.OUT): sim.advance()
		if r.mode!=r.FOUND or r.leg!=r.OUT:
			check(false,"Se esperaba una expedición en curso")
			quit(1)
			return
		var colony:=r.towns[r.dest]
		if not group(sim,far_cell(sim,true,true),2):
			quit(1)
			return
		var local:=r.towns[-1]
		compare(sim,"Fundación simultánea")
		for i in 800:
			sim.advance()
			validate(sim)
		check(colony.settled() and colony.living.size()>=4 and local.living.size()==2,"La expedición llegó a su destino original")
		check(State.restore(State.capture(sim))!=null and r.balanced(),"Carga tras la expedición")
		print("EXPEDICIÓN | errores ",errors)
		quit(1 if errors else 0)
		return
	var count:=r.towns.size()
	var initial:=sim.town.living.size()
	check(sim.place(Sim.HUMAN,sim.town.site.store) and sim.town.living.size()==initial+1 and count==r.towns.size(),"Llegada local")
	if not group(sim,far_cell(sim,false,existing),8):
		quit(1)
		return
	var start:=r.towns[-1]
	check(r.road(0,start.number)>=0,"Aldeas conectadas pero independientes")
	if not existing:
		if not group(sim,far_cell(sim,true,true),6):
			quit(1)
			return
		check(r.road(0,r.towns.size()-1)<0,"Otra orilla sin camino")
		if not group(sim,far_cell(sim,false,true),1):
			quit(1)
			return
	compare(sim,"Fundación")
	var homes:={}
	for t in r.towns.slice(count):
		for p in t.living: homes[p.id]=t.number
	for step in (800 if existing else 10800):
		var moving:=r.mode==r.MOVE or r.mode==r.FOUND
		var passengers:=r.party.duplicate() if moving else []
		var destination:=r.dest
		sim.advance()
		validate(sim)
		for id in homes:
			var village:=sim.town.people[id].village
			if village==homes[id]: continue
			check(step>=8*Town.Family.YEAR and id in passengers and village==destination,"Traslado posterior en expedición de %d en paso %d"%[id,step])
			homes[id]=village
		if step==120 or step==7200: compare(sim,"Vida local "+str(step))
		if step%600==0:
			if not r.balanced() or not r.campaign.valid(r):
				check(false,"Recursos o campaña "+str(step))
				quit(1)
				return
		if step%1800==1799:
			for t in r.towns.slice(count):
				print(step+1," · ",r.Realms.place_name(t.number)," · vecinos ",t.living.size()," · edificios ",t.completed," · cultivos ",t.fields.size()," · recogido ",t.harvested," · despensa ",t.pantry," · avances ",t.tech.progress)
	if not existing:
		for t in r.towns.slice(count):
			check(t.completed>=2 and t.harvested>1,"Viviendas y cosechas de "+r.Realms.place_name(t.number))
	check(State.restore(State.capture(sim))!=null,"Partida final")
	print("PIONEROS | errores ",errors)
	quit(1 if errors else 0)
