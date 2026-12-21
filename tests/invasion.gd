extends "res://tests/strategic_war.gd"

const Invasion=preload("res://simulation/invasion.gd")

# Isolate the influence function with real residents. A movement here is
# a test input only. The independent strategic_war run uses normal marches.
func _place(t:Town,p:Town.Person,c:Vector2i):
	p.service.position=t.point(c)
	p.service.previous=p.service.position
	p.service.joined=t.tick
	p.service.alert=Army.ENGAGE
	p.service.health=100
	p.service.morale=80

func _initialize():
	var sim:=region()
	var n:=sim.routes
	var t:=n.towns[1]
	var s:=n.strategy
	var banners:=[0,2,3]
	var id:=0
	for cap in banners:
		id=s.declare(n,cap,1,"Prueba de coalición",id)
		check(id>0 and s.mobilize(n,cap,1,6),"Columna independiente "+str(cap))
	if errors: quit(1); return
	var d:=Invasion.plan(t)
	s.districts[t.number]=d
	var fronts:=s.fronts.duplicate()
	var f:Dictionary=fronts[0]
	var guard:=n.campaign.recruits(t,8)
	s._call(t,guard,f)
	f.defenders=guard
	for column in fronts:
		column.battle_at=t.tick
		column.phase=s.BATTLE
		for unit in column.party: _place(t,t.people[unit],n.towns[column.origin].site.store)
	for unit in guard:
		t.people[unit].task=Town.MEET
		_place(t,t.people[unit],d.posts[-1])
	for i in 4: _place(t,t.people[f.party[i]],d.posts[i])
	var w:=Invasion.evaluate(n,t,d,fronts,f)
	var peak:int=d.pct
	check(w<0 and peak in range(1,100) and n.territory.control.size()>0,"Ocupación parcial sin cambio de soberanía")
	check(n.territory.flag(t.nav.index(t.site.store))==0 and n.territory.at(t.site.store)==1,"Color militar y administración civil separados")
	for k in 5:
		t.tick+=10
		Invasion.evaluate(n,t,d,fronts,f)
	check(not t.damage.sites.is_empty(),"Incursión en un barrio ocupado aunque la llegada no coincida con el intervalo")
	check(peak==d.pct,"El mero transcurso del tiempo no da control")
	for i in 4: _place(t,t.people[guard[i]],d.posts[i/2])
	Invasion.evaluate(n,t,d,fronts,f)
	var lesser:int=d.pct
	check(lesser<peak and d.change<0 and not n.territory.disputed.is_empty(),"Los refuerzos revierten el avance")
	for unit in f.party: _place(t,t.people[unit],n.towns[0].site.store)
	Invasion.evaluate(n,t,d,fronts,f)
	check(d.pct==0 and d.leading<0 and n.territory.control.is_empty() and n.territory.disputed.is_empty(),"Expulsión y restitución completa de fronteras")
	print("Control medido ",peak," → ",lesser," → ",d.pct)
	for unit in guard: t.people[unit].service.alert=Army.DOWN
	for j in fronts.size():
		var column:Dictionary=fronts[j]
		for i in 3: _place(t,t.people[column.party[i]],d.posts[j*3+i])
	w=Invasion.evaluate(n,t,d,fronts,f)
	check(w<0 and d.shares.size()==3 and d.shares.values().min()>0 and d.shares.values().max()<100,"Tres candidaturas rivales en una ciudad")
	for a in banners:
		for b in banners:
			if b>a: n.realms._change(n.realms.pair(a,b),t.tick,90,"Alianza")
	for unit in guard:
		t.people[unit].waypoint=t.people[unit].path.size()
	w=Invasion.evaluate(n,t,d,fronts,f)
	check(w in banners and d.pct==100 and n.realms.seats[1].capital==1,"Una coalición asegura la plaza y propone un único vencedor")
	var key:=Vector2i(Town.Damage.HOUSE,t.lodge)
	t.damage.sites.erase(key)
	t.damage.strike(t,key,29,true)
	check(t.damage.sites[key].hp==71 and t.damage.sites[key].fire>0,"Daño parcial e incendio")
	for j in 3: t.damage.strike(t,key,25,false)
	check(t.damage.sites[key].hp==0 and not t.damage.available(key.x,key.y),"Ruina con identificador persistente")
	t.stock+=Vector2i(18,14)
	t.tick+=60-t.tick%60
	var before:=t.damage.spent
	for i in 16:
		t.tick+=60
		t.damage.advance(t,false)
	check(t.damage.available(key.x,key.y) and t.damage.spent!=before and not t.damage.sites.has(key),"Recuperación gradual con materiales")
	print("INVASIÓN | errores ",errors)
	quit(int(errors>0))
