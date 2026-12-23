extends "res://tests/strategic_war.gd"

const Colonists=preload("res://tests/pioneers.gd")

func _treat(n,a:int,b:int,score:int):
	var k:Vector2i=n.realms.pair(a,b)
	n.realms._change(k,n.towns[0].family.clock,score-n.realms.ties[k].score,"negociación",true)

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var s:=n.strategy
	var r:=n.realms
	for i in 2:
		var c:=Colonists.far_cell(sim,false,true)
		if c==Town.Site.NONE: c=Colonists.far_cell(sim,true,true)
		check(c!=Town.Site.NONE and sim.place(Sim.HUMAN,c),"Consejo adicional "+str(i))
	if r.seats.size()<6:
		quit(1)
		return
	var date:=sim.town.family.clock
	_treat(n,0,2,46)
	_treat(n,2,3,46)
	_treat(n,0,3,46)
	# These synthetic encounters prescribe participants. Prestige and opinion
	# gate autonomous declarations, never an explicit intervention.
	var w:int=s.incite(n,1,0)
	s._council(n,s._assess(n))
	check(s.wars[w].pairs.size()==3 and s.members(s.wars[w]).size()==4,"Tres aliados intervienen contra un invasor")
	check(s.declare(n,2,3,"Inválida")==0 and s.relation(n,3,2)=="Alianza","Los aliados conservan su bandera y no se atacan")
	s.peace(n,1,3,"Retirada parcial",true)
	check(s.wars[w].pairs.size()==2 and s.relation(n,1,3)=="Tregua","Paz individual sin cerrar otros frentes")
	s.peace(n,1,0,"Paz manual",true)
	s.settle(n,w)
	check(not s.wars and s.archive.size()==1,"Paz colectiva")
	for k in r.ties: _treat(n,k.x,k.y,0)
	# Advance the diplomatic clock in this controlled fixture only.
	for t in n.towns: t.family.clock=date+4*s.YEAR
	check(s.relation(n,1,3)=="Tratado de paz","Protección bilateral tras el alto el fuego")
	for t in n.towns: t.family.clock=date
	s.treaties.clear()
	w=s.declare(n,0,1,"Frontera",0,true,false)
	s.declare(n,0,2,"Segundo frente",w,true,false)
	s.declare(n,0,3,"Tercer frente",w,true,false)
	check(s.wars[w].pairs.size()==3 and s.relation(n,1,2)=="Neutralidad","Uno contra tres independientes")
	s.declare(n,2,1,"Rivalidad",w,true,false)
	check(s.enemies.has(Vector2i(1,2)),"Triángulo de hostilidades")
	check(s.declare(n,4,1,"Intervención",w,true,false)==w,"Se incorpora un neutral")
	var other:int=s.declare(n,2,3,"Paso del río",0,true,false)
	check(other!=w and s.wars.size()==2,"Un reino en dos guerras diferentes")
	check(s.mobilize(n,0,1,3) and not s.mobilize(n,0,2,3),"Una aldea no divide su ejército entre dos frentes")
	check(s.mobilize(n,2,3,3) and s.deployed.size()==6,"Dos ejércitos sin soldados duplicados")
	s.declare(n,5,4,"Intervención",w,true,false)
	check(s.members(s.wars[w]).size()==6,"Conflicto mundial con seis participantes")
	var snap:=State.capture(sim)
	var copy:=State.restore(snap)
	check(copy!=null and var_to_bytes(State.capture(copy))==var_to_bytes(snap),"Dos guerras, seis consejos, dos ejércitos y crónica")
	var bad:=snap.duplicate(true)
	if s.fronts.size()<2:
		quit(1)
		return
	bad.region.strategy.fronts[1].party[0]=s.fronts[0].party[0]
	check(State.restore(bad)==null,"Se rechaza el soldado duplicado")
	s.settle(n,w)
	check(s.wars.size()==1 and s.relation(n,2,3)=="Guerra activa","Conflicto independiente continúa")
	s.settle(n,other)
	s.treaties.clear()
	_treat(n,0,1,50)
	_treat(n,2,3,55)
	w=s.declare(n,0,2,"Disputa por graneros",0,true,false)
	for pair in [[0,3],[1,2],[1,3]]: s.declare(n,pair[0],pair[1],"Apoyo",w,true,false)
	check(s.wars[w].pairs.size()==4 and not s.enemies.has(Vector2i(0,1)),"Dos alianzas enfrentadas")
	var city=n.towns[2]
	var owner:int=r.seats[2].capital
	var roster:={}
	for p in city.living:
		if p.service.unit: roster[p.id]=[p.first_name,p.age,p.gear,p.service.xp,p.service.unit]
	var original:Array=city.huts.duplicate()
	var grain:int=city.grain
	var gold:Color=n.territory.colors[0]
	s.transfer(n,s.wars[w],2,0)
	check(owner!=0 and city.huts==original and city.grain==grain and r.seats[2].capital==0,"Una capital cambia de soberano sin perder recursos ni edificios")
	check(city.culture.livery==gold and n.territory.crowns[2]==0 and n.territory.colors[1]!=gold,"Color y fronteras del ocupante")
	var preserved:=roster.size()>0
	for id in roster:
		var p=city.people[id]
		if p.service.army!=0 or roster[id]!=[p.first_name,p.age,p.gear,p.service.xp,p.service.unit]: preserved=false
	check(preserved,"Supervivientes mantienen nombre, edad, arma, experiencia y especialización")
	check(not s.at_war(2) and s.at_war(3) and s.wars[w].captures.size()==1,"Extinción con historia y guerra de aliados aún abierta")
	var key:=Vector2i(Town.Damage.CROP,0)
	city.damage.strike(city,key,100,true)
	check(not city.damage.available(key.x,key.y),"Parcela destruida")
	var materials:Vector2i=city.stock
	print("Reconstrucción · stock ",materials, " libre ",city.trades._free(city))
	for j in 900:
		city.tick+=1
		city.damage.advance(city,false)
	check(city.damage.available(key.x,key.y) and materials-city.stock==Vector2i(3,2) and n.balanced(),"Reconstrucción gradual con materiales reales")
	city.tick-=900
	s.settle(n,w)
	check(s.archive.size()>=4 and not s.enemies,"Archivo y fin de hostilidades")
	print("DIPLOMACIA | errores ",errors)
	quit(int(errors>0))
