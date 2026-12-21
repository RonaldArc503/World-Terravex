extends "res://tests/war_save.gd"

const Shoals=preload("res://simulation/fishery.gd")
const Port=preload("res://simulation/harbor.gd")

func fixture(label:String) -> Array:
	return bytes_to_var(FileAccess.get_file_as_bytes("res://build/lab/fluvial/"+label+".bin"))

func check_course(label:String):
	var item:=fixture(label)
	var sim:=State.restore(item[1])
	if not sim:
		check(false,"Restaurar "+label)
		return
	var t:=sim.routes.towns[item[0]]
	var h:=t.port
	var map:=t.eco.map
	var bounds:=h.limits(t)
	var ok:=h.underway()
	for j in 201:
		var pos:=h.sample(t,j/200.)
		var s:Vector4=h.course(t).section(pos.z)
		ok=ok and map.lane(pos.x)==h.lane(t) and map.distance_to_bank(pos.x,pos.z)<0.
		ok=ok and is_equal_approx(pos.y,s.w) and pos.z>=bounds.x-.001 and pos.z<=bounds.y+.001
		for fall:float in h.course(t).falls:
			ok=ok and absf(pos.z-fall)>=2.999
	check(ok,label+" · 201 posiciones sobre el agua, sin atravesar saltos")
	if label!="colonos": return
	var r:=sim.routes
	var crew:=h.crew.duplicate()
	var pilot:=crew[-1]
	var party:=r.party.duplicate()
	var colony:=r.towns[r.dest]
	var supplies:=Vector2i.ZERO
	var grain:=0
	for id in party:
		var p:=t.people[id]
		match p.cargo:
			t.WOOD: supplies.x+=p.load_count
			t.STONE: supplies.y+=p.load_count
			t.GRAIN: grain+=p.load_count
	check(crew.size()==party.size()+1 and pilot not in party and supplies==Vector2i(6,3) and grain==8,"Pasajeros, piloto y provisiones a bordo")
	for i in h.duration+1:
		if h.job==h.FERRY: break
		sim.advance()
	ok=h.job==h.FERRY and h.crew==PackedInt32Array([pilot]) and colony.port.parent==t.number
	ok=ok and colony.huts[0].delivered==supplies and colony.grain+colony.seeds==grain and r.balanced()
	for id in party:
		var p:=t.people[id]
		ok=ok and p.village==colony.number and p in colony.living and p not in t.living and p.load_count==0
	check(ok,"Desembarco único de personas y recursos")
	for i in h.duration+1:
		if h.job!=h.FERRY: break
		sim.advance()
	check(h.ready() and not t.people[pilot].booked and t.people[pilot] in t.living and r.balanced(),"El piloto vuelve con el barco a su puerto")

func check_reserve():
	# Isolate the provisioning rule from a running world and its stock ledger.
	var t:=State.restore(fixture("pesca")[1]).town
	t.living.resize(20)
	t.pantry=0
	t.port.fish=0
	t.held_meals=0
	t.port.held=0
	check(Routes.founding_grain(t)==18,"Ocho de grano para la expedición y diez raciones para el pueblo")
	t.pantry=5
	t.port.fish=7
	t.held_meals=3
	t.port.held=2
	check(Routes.founding_grain(t)==11,"Solo cuentan la fruta y la pesca sin reservar")
	t.held_meals=0
	t.port.held=0
	check(Routes.founding_grain(t)==8,"La comida fresca nunca sustituye al cereal de siembra")

func check_exchange():
	var item:=fixture("comercio")
	var sim:=State.restore(item[1])
	var r:=sim.routes
	var a:=r.towns[r.origin]
	var b:=r.towns[r.dest]
	var h:=a.port
	var trader:=a.people[r.party[0]]
	var give:=r.give
	var take:=r.take
	var deliveries:=r.exchanged.duplicate()
	var sales:=h.sales
	var before:=r.swaps
	var ok:=Vector2i(trader.cargo,trader.load_count)==give and trader.booked
	check(ok and a.imports[take.x]==take.y and b.imports[give.x]==give.y and r.balanced(),"Mercader embarcado y espacio reservado en ambos puertos")
	for j in h.duration+1:
		if h.phase!=h.OUT: break
		sim.advance()
	deliveries[give.x]+=give.y
	ok=h.phase==h.BACK and Vector2i(trader.cargo,trader.load_count)==take
	ok=ok and b.imports[give.x]==0 and a.imports[take.x]==take.y and r.swaps==before
	check(ok and deliveries==r.exchanged and r.balanced(),"Entrega en el segundo puerto y pago a bordo")
	for j in h.duration+1:
		if h.phase!=h.BACK: break
		sim.advance()
	deliveries[take.x]+=take.y
	ok=h.ready() and h.sales==sales+1 and r.swaps==before+1
	ok=ok and trader.cargo==a.EMPTY and not trader.booked and a.imports[take.x]==0
	check(ok and deliveries==r.exchanged and r.balanced(),"Un solo trueque tras descargar el pago")
	print(r.notices[-1])

func check_catch():
	var item:=fixture("pesca")
	var sim:=State.restore(item[1])
	var r:=sim.routes
	var t:=r.towns[item[0]]
	var h:=t.port
	var balance:=h.fish+h.eaten
	var caught:=h.caught
	for j in 48: sim.advance()
	var load:=h.catch_size
	check(load>0 and h.caught==caught+load and h.fish+h.eaten==balance and r.balanced(),"Captura fuera de la despensa durante la vuelta")
	for j in h.duration: sim.advance()
	check(h.ready() and h.catch_size==0 and h.fish+h.eaten==balance+load and r.balanced(),"Descarga de pescado al llegar al muelle")

func reject(label:String,field:StringName,value:Variant):
	var item:=fixture(label)
	var row:Array=item[1].region.river.ports[item[0]]
	row[Port.FIELDS.find(field)]=value
	check(State.restore(item[1])==null,"Rechazo de "+str(field)+" inválido durante "+label)

func check_evacuated_shipyard():
	var item:=fixture("astillero")
	var sim:=State.restore(item[1])
	var t:=sim.routes.towns[item[0]]
	var h:=t.port
	var work:=h.built
	var worker:=t.people[h.crew[0]]
	h.evacuate(t)
	check(not worker.booked and h.crew.is_empty() and work==h.built and sim.routes.balanced(),"Alarma en el astillero sin perder el casco pagado")
	var copy:=State.restore(State.capture(sim))
	check(copy!=null,"Astillero evacuado al cargar")
	if not copy: return
	var home:=copy.routes.towns[item[0]]
	var port:=home.port
	for tick in 1600:
		copy.advance()
		if port.built==port.LABOR: break
	check(port.built==port.LABOR and copy.routes.balanced(),"El astillero termina el mismo casco al volver")

func _initialize():
	var fish:=Shoals.new()
	var key:=Vector2i(0,-3)
	for i in 4: fish.harvest(key,3)
	check(fish.harvest(key,3)==0,"Dos puertos no pueden agotar dos veces el mismo banco")
	fish.renew()
	check(fish.harvest(key,3)==2,"Solo dos peces disponibles después de un año")
	for i in 8: fish.renew()
	check(fish.stocks.is_empty() and fish.recruited==14,"La repoblación se detiene al llenar el banco")
	for label in ["exploracion","pesca","captura","comercio","pago","colonos","desembarco","192_31416_colonos"]:
		check_course(label)
	check_evacuated_shipyard()
	check_reserve()
	check_exchange()
	check_catch()
	reject("captura",&"catch_size",4)
	reject("comercio",&"crew",PackedInt32Array([-1]))
	reject("colonos",&"target",Vector2(INF,0))
	reject("preparativos",&"duration",-1)
	reject("pesca",&"held",999)
	reject("ribera",&"parent",-1)
	var item:=fixture("captura")
	item[1].region.river.fishery[1]+=1
	check(State.restore(item[1])==null,"Rechazo de capturas duplicadas")
	print("REGLAS FLUVIALES | errores ",errors)
	quit(1 if errors else 0)
