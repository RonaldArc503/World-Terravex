extends "res://tests/army.gd"

const Pioneer=preload("res://tests/pioneers.gd")
const Legion=preload("res://simulation/legion_benchmark.gd")

func _initialize():
	var sim:=load_war("estrategia")
	var n:=sim.routes
	var s:=n.strategy
	Legion.new().deploy(n,1000)
	for j in 12:
		var placed:=false
		for interior in [true,false]:
			for other in [false,true]:
				var cell:=Pioneer.far_cell(sim,other,interior)
				if cell!=Town.Site.NONE and sim.place(Sim.HUMAN,cell):
					placed=true
					break
			if placed: break
		if not placed: break
	var start:=Time.get_ticks_msec()
	var newcomers:=n.total()
	var cursor:=0
	while n.total()<2200:
		var t:=n.towns[cursor%n.towns.size()]
		if not sim.place(Sim.HUMAN,t.site.store): break
		cursor+=1
	var initial:=n.total()
	print("Altas · ",initial-newcomers," · ms ",Time.get_ticks_msec()-start)
	var fronts:=s.fronts.size()
	var before:=s.wars.size()
	var seats:=n.realms.seats.size()
	print("Inicio · ciudadanos ",initial," · sedes ",seats," · guerras ",before," · frentes ",fronts)
	check(initial>=2000 and seats>=6 and fronts>=2,"Presión simultánea en la región")
	var samples:=PackedInt64Array()
	var peak:=0
	var worst:=0
	for frame in 380:
		var prior:=s.timings
		var us:=Time.get_ticks_usec()
		sim.advance()
		samples.append(Time.get_ticks_usec()-us)
		if frame==0: print("Primer paso µs ",samples[0]," · estrategia µs ",s.timings-prior)
		if samples[-1]>worst:
			worst=samples[-1]
			if worst>50000: print("Pico · paso ",sim.tick," · µs ",worst," · desplegados ",s.deployed.size()," · estrategia µs ",s.timings-prior)
		peak=maxi(peak,s.deployed.size())
	var c:=n.realms.court
	var heard:=0
	var all:=0
	for i in n.realms.seats.size():
		if c.houses[i].last>0: heard+=1
		if n.realms.seats[i].capital==i: all+=n.census(i).total
	var alive:=0
	for p in sim.town.people:
		if p.alive and p.service.health>0: alive+=1
	check(heard>=seats and all==alive,"Audiencias escalonadas y censos coherentes")
	samples.sort()
	print("Fin · habitantes efectivos ",all," · máximo desplegado ",peak," · audiencias ",heard," · 380 pasos · mediana µs ",samples[190]," · p95 µs ",samples[361]," · máximo µs ",samples[-1]," · total ms ",Time.get_ticks_msec()-start)
	print("PRESIÓN | errores ",errors)
	quit(int(errors>0))
