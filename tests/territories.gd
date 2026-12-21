extends "res://tests/war_save.gd"

const Land=preload("res://world/territory.gd")
const Town=Sim.Settlement

func settle_wave(r:Routes):
	var land:=r.territory
	while land.cursor<land.pending.size(): land._process(r,land.BUDGET)

func cycle(r:Routes,i:int):
	var grid:=r.territory
	grid._inspect(r,i,false)
	settle_wave(r)

func changes(sim:Sim):
	var r:=sim.routes
	var grid:=r.territory
	var n:=sim.nav
	var t:=r.towns[0]
	var original:=grid.field.duplicate()
	var home:=t.site.store
	var bank:=n.bank[n.index(home)]
	var site:=Town.Site.NONE
	for y in range(-9,10):
		for x in range(-18,-11):
			var c:=home+Vector2i(x,y)
			if not n.walkable(c) or n.bank[n.index(c)]!=bank: continue
			if n.regions[n.index(c)]==n.regions[n.index(home)] and grid.at(c)<0:
				site=c
				break
		if site!=Town.Site.NONE: break
	check(site!=Town.Site.NONE,"Solar de prueba al oeste")
	if site==Town.Site.NONE: return
	var p:=t.living[0]
	var before:=p.cell
	p.cell=site
	cycle(r,0)
	check(grid.field==original,"Un viajero no anexiona su recorrido")
	p.cell=before
	t.quarries[site]=Vector2i(1,t.tick)
	cycle(r,0)
	check(grid.field==original,"Una extracción de piedra no cambia el dominio")
	t.quarries[site]=Vector2i(3,t.tick)
	cycle(r,0)
	check(grid.at(site)==0,"Trabajo minero sostenido")
	t.quarries.clear()
	for j in 3: cycle(r,0)
	check(grid.field==original,"La cantera sin actividad vuelve al estado inicial")
	var h:=Town.Hut.new()
	h.kind=Town.HOUSE
	h.stage=4
	h.door=site
	t.huts.append(h)
	for j in 8: cycle(r,0)
	var east:=0
	var west:=0
	for k:int in grid.occupied:
		if original[k]!=0: continue
		if grid.cell(k).x>home.x: east+=1
		else: west+=1
	print("Nueva casa · este +",east," m² · oeste +",west," m²")
	check(west>10 and east==0 and grid.at(site)==0,"Expansión dirigida por una vivienda")
	var developed:=grid.sizes[0]
	t.huts.pop_back()
	cycle(r,0)
	var reduced:=grid.sizes[0]
	for j in 14: cycle(r,0)
	print("Retirada · ",developed," → ",reduced," → ",grid.sizes[0]," m²")
	check(reduced>grid.sizes[0] and grid.field==original,"Pérdida gradual y restitución del terreno")
	t.living.clear()
	for j in 28: cycle(r,0)
	check(grid.occupied.is_empty(),"Abandono completo y neutralidad")

func borders(sim:Sim):
	var r:=sim.routes
	var grid:=r.territory
	var n:=sim.nav
	var valid:=true
	var districts:={}
	var cross:=false
	for k:int in grid.occupied:
		if n.bank[k]==0 or n.costs[k]<=0.: valid=false
		var id:=grid.owner(k)
		var t:=r.towns[id]
		if n.bank[k]!=n.bank[n.index(t.site.store)]: cross=true
		districts[grid.zone(grid.cell(k))]=true
	check(valid,"Sin celdas en el agua ni sobre cumbres inaccesibles")
	check(districts.size()==6,"Seis niveles de ocupación")
	print("Posesiones en otra orilla ",cross," · celdas de contacto ",grid.edges.size())
	var r0:=r.realms
	var status:=var_to_bytes(r0.capture())
	var disputed:=0
	for k:int in grid.edges:
		if grid.contested(k,r): disputed+=1
	print("Fronteras en disputa ",disputed," m²")
	check(disputed>0 and var_to_bytes(r0.capture())==status,"La disputa refleja las relaciones sin alterarlas")
	var old:=grid.field.duplicate()
	var shade:=r.towns[1].culture.livery
	r.campaign._conquer(r0,0,1,r.towns[0].tick)
	grid._politics(r)
	check(grid.crowns[1]==0 and r.towns[1].culture.livery==r.towns[0].culture.livery and grid.field==old,"Conquista sin borrar el municipio")
	r.campaign._breakaway(r0,1,r.towns[0].tick)
	grid._politics(r)
	check(grid.crowns[1]==1 and r.towns[1].culture.livery==shade and grid.field==old,"Recuperación del color al independizarse")

func _initialize():
	var sample:=Store._read("res://examples/territorios.sav",true)
	var data:Dictionary=sample.snapshot.world
	var sim:=State.restore(data)
	check(sim!=null and State.valid_view(sample.snapshot.view,sim),"Cargar el ejemplo territorial")
	if not sim:
		quit(1)
		return
	var grid:=sim.routes.territory
	check(grid.sizes.size()==4 and grid.occupied.size()>3000,"Cuatro administraciones")
	compare(sim,"Cuatro aldeas")
	var interrupted:=false
	for j in 1700:
		sim.advance()
		validate(sim)
		if not interrupted and grid.cursor<grid.pending.size() and j<1000:
			compare(sim,"Propagación pendiente")
			interrupted=true
	check(interrupted and pending.is_empty(),"Continuidad de la frontera en movimiento")
	borders(sim)
	var wrong:=data.duplicate(true)
	wrong.region.territory.field[0]=65544
	check(State.restore(wrong)==null,"Rechazar una reclamación en terreno inaccesible")
	wrong=data.duplicate(true)
	wrong.region.territory.queue=PackedInt32Array([-1])
	check(State.restore(wrong)==null,"Rechazar un índice de actualización inválido")
	var bad_view:Dictionary=sample.snapshot.view.duplicate(true)
	bad_view.lines=9
	check(not State.valid_view(bad_view,sim),"Validar las preferencias de fronteras")
	changes(Sim.new(Sim.Basin.new(31415,{"size":192}),60,true))
	print("TERRITORIOS | errores ",errors)
	quit(1 if errors else 0)
