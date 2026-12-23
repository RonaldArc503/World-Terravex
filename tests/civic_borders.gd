extends "res://tests/border_war.gd"

const Rules=preload("res://simulation/civic_rules.gd")

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var r:=n.realms
	var s:=n.strategy
	var c:=r.court
	if not c.active: c.start(n)
	var key:=r.pair(0,1)
	var now:=sim.town.family.clock
	var land:=n.territory
	land._politics(n)
	while land.cursor<land.pending.size(): land._process(n,land.BUDGET)
	var k:=site(n)
	check(k>=0,"Franja de prueba con dos coronas")
	if k<0:
		quit(1)
		return
	var original:=land.strength(land.cell(k))
	press(n,k,original+12)
	check(not s.enemies.has(key) and land.flag(k)==1 and land.owner(k)==1,"La presión diplomática sin guerra jamás roba una zona")
	# If all remaining support is foreign, the old title must still survive.
	var adjacent:=PackedInt32Array()
	for step in land.steps:
		adjacent.append(land.field[k+step])
		land.field[k+step]=0
	var held:=land._border(n,k,land.seeds[k])
	for j in land.steps.size(): land.field[k+land.steps[j]]=adjacent[j]
	check(((held&65535)>>3)-1==1,"El vecino no recibe el título al agotarse la influencia")
	check(s.declare(n,0,1,"Frontera",0,true,false)>0,"Guerra manual")
	press(n,k,original+19)
	check(land.flag(k)==0 and land.owner(k)==1,"Durante la guerra se puede ocupar una posición extranjera")
	s.peace(n,0,1)
	check(land.flag(k)==1 and not land.incursions.has(k),"La paz termina la ocupación fronteriza")
	c.houses[0].prestige=Rules.PRESTIGE_CREATE-1
	c.houses[1].prestige=Rules.PRESTIGE_JOIN
	r._change(key,now,95,"amistad")
	check(r.ties[key].score<r.ALLY and not c.agree(n,0,1,c.MILITARY),"Ni el comercio ni una firma de la IA eluden el prestigio de creación")
	c.houses[0].prestige=Rules.PRESTIGE_CREATE
	c.houses[1].prestige=Rules.PRESTIGE_JOIN-1
	check(not c.agree(n,0,1,c.MILITARY),"El primer socio también cumple el mínimo de entrada")
	c.houses[1].prestige=Rules.PRESTIGE_JOIN
	check(c.agree(n,0,1,c.MILITARY) and s.allied(n,0,1),"Alianza autónoma justo en ambos umbrales")
	c.houses[2].prestige=Rules.PRESTIGE_JOIN-1
	check(not c.may_ally(r,2,0),"El tercero con poco prestigio no se suma")
	c.houses[2].prestige=Rules.PRESTIGE_JOIN
	check(c.may_ally(r,2,0),"Con prestigio de entrada se incorpora a una alianza ya fundada")
	c.houses[2].prestige=0
	c.houses[3].prestige=0
	check(s.alliance(n,2,3),"Paz manual permanece disponible sin prestigio")
	check(r.species(0)=="humano" and not r.civil_combat,"Compatibilidad humana sin defensa civil por defecto")
	check(r.set_species(0,"prueba") and not r.set_species(-1,"prueba"),"Especie local asignable sin agregar nuevas criaturas")
	r.civil_combat=true
	var saved:=State.capture(sim)
	var copy:=State.restore(saved)
	check(copy!=null and copy.routes.realms.civil_combat and copy.routes.realms.species(0)=="prueba" and copy.routes.realms.species(1)=="humano","Se guardan la opción y la especie de cada población")
	saved.region.realms.species[-1]="invalida"
	check(State.restore(saved)==null,"Se rechaza una especie fuera del registro")
	print("FRONTERAS CIVILES · errores ",errors)
	quit(int(errors>0))
