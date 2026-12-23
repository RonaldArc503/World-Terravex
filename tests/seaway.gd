extends "res://tests/terrain_response.gd"

# Two independently founded islands. Crews, materials, travel and the survey
# are all driven by the normal simulation, including the moment A* can cross.
func _initialize():
	var diagonal:="--diagonal" in OS.get_cmdline_user_args()
	var map:=Sim.Basin.new(54421,{"size":192,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	var r:=sim.routes
	for k in [-1,1]:
		var c:=Vector2i(51*k,37*k) if diagonal else Vector2i(39*k,6*k)
		paint(sim,Rect2i(c-Vector2i(22,24),Vector2i(45,49)),map.edits.LAND)
		for n in 24: check(sim.place(sim.HUMAN,c),"Island founder %d"%n)
	check(r.towns.size()==2 and r.road(0,1)<0,"Isolated shores")
	check(r.strategy.alliance(r,0,1),"Paz")
	var checked:=false
	for step in (8500 if diagonal else 6500):
		sim.advance()
		for t in r.towns:
			var project:=t.crossing.seaway
			if not project: continue
			if project.complete():
				check(checked,"Observed both crews")
				check(abs(project.laid.x-project.laid.y)<=1 and r.balanced(),"Contributions")
				if diagonal: check(project.laid.x+project.laid.y>=80,"Long diagonal span")
				var road:=r.road(0,1)
				check(road>=0 and r._clear(r.route_path(road)),"Walkable trade route")
				check(road>=0 and t.crossing.on_route(r.route_path(road)),"Road crosses the deck")
				var partner:=r.towns[project.peer]
				check(partner.crossing.landmark(partner,r)==t,"Both panels show the same bridge")
				print("Bridge joined ",project.laid," tick ",sim.tick," road ",road)
				roundtrip(sim,"joined")
				_damage_cases(sim,t)
				_single_crew()
				print("Long bridge checks · ",failures," failures")
				quit(int(failures>0))
				return
			if not checked and mini(project.laid.x,project.laid.y)>0:
				checked=true
				check(r.road(0,1)<0 and r.balanced(),"Incomplete route")
				roundtrip(sim,"works")
				var data:=State.capture(sim)
				var other:=State.restore(data)
				if other:
					var net:=other.routes
					var pending:=net.towns[t.number].crossing.seaway
					check(net.strategy.incite(net,0,1)>0 and not net.strategy.allied(net,0,1),"War breaks the pact")
					for i in 60: other.advance()
					check(pending.laid==project.laid and net.balanced(),"No construction after breaking the alliance")
				data.region.seaways[t.number].line[1]=project.line[0]
				check(State.restore(data)==null,"Reject invalid span")
	check(false,"Crews did not finish")
	quit(1)

func _damage_cases(sim:Sim,t:Sim.Settlement):
	var work:=t.crossing.seaway
	var mid:=work.line[work.line.size()/2]
	var copy:=State.restore(State.capture(sim))
	if copy:
		copy.powers.impact(copy,copy.powers.NUCLEAR,mid)
		check(copy.routes.towns[t.number].crossing.seaway.broken,"Destroyed by blast")
		check(copy.routes.road(0,1)<0 and copy.routes.balanced(),"No phantom road or lost stock after blast")
		roundtrip(copy,"blast")
	paint(sim,Rect2i(mid,Vector2i.ONE),sim.map.edits.LAND)
	check(work.broken and sim.routes.road(0,1)<0 and sim.routes.balanced(),"Terraforming severs the bridge")
	roundtrip(sim,"terraform")

func _single_crew():
	var map:=Sim.Basin.new(54421,{"size":192,"rivers":0,"lakes":0})
	map.make_ocean()
	var sim:=Sim.new(map,0,false)
	var c:=Vector2i(-39,-6)
	paint(sim,Rect2i(c-Vector2i(22,24),Vector2i(45,49)),map.edits.LAND)
	paint(sim,Rect2i(-6,-14,16,16),map.edits.LAND)
	for n in 24: check(sim.place(sim.HUMAN,c),"Solo founder %d"%n)
	for step in 6000:
		sim.advance()
		var work:=sim.town.crossing.seaway
		if work and work.complete():
			check(work.peer==-1 and work.laid.y==0 and sim.routes.balanced(),"Single crew")
			check(not sim.nav.expedition(sim.town.site.store,work.line[-1]).is_empty(),"Access to uninhabited island")
			roundtrip(sim,"solo")
			print("Lone crew ",work.laid," tick ",sim.tick)
			return
	check(false,"Single crew did not finish")
