extends "res://tests/army.gd"

func _initialize():
	var item:=Store._read("res://examples/estrategia.sav",true)
	var sample:=var_to_bytes(item.snapshot.world)
	var expected:=PackedByteArray()
	for speed in range(1,6):
		var sim:=State.restore(bytes_to_var(sample))
		if not sim:
			quit(1)
			return
		var n:=sim.routes
		var s:=n.strategy
		check(s.wars.size()==2 and s.fronts.size()==2,"Inicio con dos frentes ×"+str(speed))
		var kept:={}
		for id in s.deployed:
			var p:=sim.town.people[id]
			kept[id]=[p.service.unit,p.gear]
		var peak:=0
		var valid:=true
		var from:=sim.tick
		# Exactly 180 world ticks, processed in packets equivalent to one
		# 20 ms clock interval at each speed. The renderer cannot deal damage.
		for frame in (180*Sim.GROUPS)/speed:
			for slice in speed: sim.advance_slice()
			var ids:={}
			for f in s.fronts:
				for id in f.party+f.defenders:
					if ids.has(id): valid=false
					ids[id]=true
					var p:=sim.town.people[id]
					if not p.service.unit or not p.booked or not sim.nav.walkable(p.cell): valid=false
					if kept.has(id) and kept[id][1]!=p.gear: valid=false
				var arrows:={}
				for shot in f.shots:
					if arrows.has(shot[0]): valid=false
					arrows[shot[0]]=true
				peak=maxi(peak,arrows.size())
		for id in kept:
			var p:=sim.town.people[id]
			if p.alive and (not p.service.unit or p.gear!=kept[id][1]): valid=false
		var current:=var_to_bytes(State.capture(sim))
		if expected.is_empty(): expected=current
		print("×",speed," · ",sim.tick-from," pasos · pico de proyectiles ",peak," · frentes ",s.fronts.size()," · bajas ",n.towns[1].tech.fallen.size())
		check(sim.tick-from==180 and peak>0 and valid and current==expected and n.balanced(),"Mismo estado, equipo, heridas y reservas ×"+str(speed))
	print("VELOCIDADES | errores ",errors)
	quit(int(errors>0))
