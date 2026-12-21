extends SceneTree
const Basin=preload("res://world/basin.gd")
const Eco=preload("res://simulation/ecosystem.gd")
const Site=preload("res://world/settlement_site.gd")
var errors:=0

func _initialize():
	var seeds:=[31415,31416,414,8765,42]
	for value in seeds: audit(value,{})
	audit(1729,{"size":144,"rivers":3,"lakes":3,"trees":30,"resources":50,"fertility":50})
	audit(73,{"size":240,"rivers":2,"lakes":2,"mountains":30,"resources":150,"trees":130})
	audit(912,{"size":144,"lakes":0,"mountains":0,"hills":0,"rolling":0})
	print("GEOGRAFÍA | errores ",errors)
	quit(1 if errors else 0)

func audit(value:int,options:Dictionary):
	var m:=Basin.new(value,options)
	var e:=Eco.new(m)
	var nav:=e.trails
	var site:=Site.new(e)
	var region:=[0,0,0,0]
	var land:=0
	var flat:=0
	var table:=0
	var largest:=0
	var open:=PackedInt32Array()
	open.resize(nav.occupied.size())
	var edge:=0
	var footprint:={}
	# Approximate the crown from the actual width of its sprite at this age.
	for t in e.trees.values():
		var radius:float=t.height()*.385
		var width:=floori(radius)
		for dz in range(-width,width+1):
			for dx in range(-width,width+1):
				if dx*dx+dz*dz>radius*radius: continue
				var cell:Vector2i=t.cell+Vector2i(dx,dz)
				if nav.area.has_point(cell) and m.margin[m.index(cell.x,cell.y)]>=0.: footprint[cell]=true
	var accessible:=0
	var falls:=0
	var lakes:=0
	for channel in m.channels:
		falls+=channel.falls.size()
		lakes+=channel.lakes.size()
		for f in channel.falls:
			if channel.section(f-1.).w-channel.section(f+1.).w<=2.4: errors+=1
		for k in range(1,channel.samples.size()):
			var p:=channel.samples[k]
			if p.w>channel.samples[k-1].w or p.x-p.y<channel.left or p.x+p.z>channel.right: errors+=1
	for z in range(nav.area.position.y,nav.area.end.y):
		for x in range(nav.area.position.x,nav.area.end.x):
			var j:=m.index(x,z)
			if m.margin[j]<0.: continue
			var c:=Vector2i(x,z)
			var i:=nav.index(c)
			region[m.geography[j]]+=1
			land+=1
			if m.plateau[j] and m.slope[j]==0.: table+=1
			if m.margin[j]>=1.64 and m.margin[j]<2.8:
				edge+=1
				if nav.walkable(c) and absf(m.water_at(x,z)-nav.heights[i])<1.: accessible+=1
			if m.margin[j]<2.8 or nav.grade_at[i]>.00001: continue
			flat+=1
			if not nav.walkable(c): continue
			# Maximal continuous square of empty flat cells, without clearing anything.
			open[i]=1+mini(open[i-1],mini(open[i-nav.area.size.x],open[i-nav.area.size.x-1]))
			largest=maxi(largest,open[i])
	for k in 4: region[k]=snappedf(region[k]*100./land,.1)
	var prev:=0
	if options.is_empty():
		prev=Eco.new(Basin.new(value,{},1)).trees.size()
	var amount:=e.trees.size()
	# Compare density over equal areas. The legacy navigation grid spans 176 m.
	var density:=amount*176.*176./nav.area.get_area()
	var reduction:=snappedf((1.-density/maxi(1,prev))*100.,.1) if prev else 0.
	print("Semilla ",value," | lado ",m.extent*2," | % regiones ",region," | % plano ",snappedf(flat*100./land,.1)," | solar ",largest,"x",largest," | meseta ",table," | árboles ",amount," antes ",prev," reducción de densidad ",reduction," % | ríos ",m.channels.size()," lagos ",lakes," saltos ",falls," | % orillas accesibles ",snappedf(accessible*100./maxi(1,edge),.1)," | % proyección copas ",snappedf(footprint.size()*100./land,.1)," | casas ",site.plots.size())
	if site.starts.size()!=6 or lakes!=m.settings.lakes: errors+=1
	if options.is_empty() and (largest<26 or footprint.size()>.65*land or reduction<25. or reduction>35.): errors+=1
