extends "res://tests/army.gd"

# Isolate targeting, local displacement and projectiles. Synthetic recruits
# use the same tactical loop, but do not consume a settlement's real ledger.
func _initialize():
	for count in [20,50,100,250,500,1000]:
		var sim:=load_war("territorios")
		var n:=sim.routes
		n.party.clear()
		n.campaign.defenders.clear()
		n.campaign.shots.clear()
		var party:=[]
		for i in count:
			var t:=n.towns[n.origin if i%2==0 else n.dest]
			var p:=t.new_resident(0)
			p.age=27
			p.lifespan=86
			p.gear=[26,19,4,18,1][(i/2)%5]
			t.guard.enlist(p,t.number)
			p.task=t.MEET
			p.booked=true
			party.append(p)
			if i%2==0: n.party.append(p.id)
			else: n.campaign.defenders.append(p.id)
		var samples:=PackedFloat32Array()
		var peak:=0
		for frame in 80:
			for t in n.towns: t.tick+=1
			var start:=Time.get_ticks_usec()
			Combat.advance(n,frame)
			if frame>=20: samples.append((Time.get_ticks_usec()-start)*.001)
			peak=maxi(peak,n.campaign.shots.size())
		samples.sort()
		var total:=0.
		for ms in samples: total+=ms
		var armed:=0
		var hit:=0
		for p in party:
			if p.service.joined>=0: armed+=1
			if p.service.health<100: hit+=1
		print("%d soldados · CPU táctica media %.2f ms · p95 %.2f · pico de proyectiles %d · heridos %d"%[count,total/samples.size(),samples[56],peak,hit])
		check(count==armed and hit>0,"Despliegue y contacto "+str(count))
		if samples[56]>130.: break
	print("FORMACIONES | errores ",errors)
	quit(int(errors>0))
