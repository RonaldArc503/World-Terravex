extends SceneTree

const Motion=preload("res://simulation/native_motion.gd")
const Page=preload("res://simulation/resident_page.gd")
const Town=preload("res://simulation/settlement.gd")

# Interleave scalar edges with staged arrivals. Compare every sample, not
# just the first position after walking onto a bridge or a terraformed tile.
func _initialize():
	var terrain:=Motion.Terrain.new(132)
	var nav:=Motion.Nav.new(terrain)
	var page:=Page.new(64)
	page.tick=42
	terrain.edits.cells[Vector2i(-3,1)]=Vector4(3.,1.,0.,0.)
	terrain.edits.revision+=1
	var ref:=Motion.new(terrain,8)
	var batch:=Motion.new(terrain,8)
	nav.bank.fill(1)
	for i in 64:
		var c:=Vector2i(i%8-4,i/8-4)
		if i%5==0: nav.bank[nav.index(c)]=0
		if i%3==0: nav.paved[c]=true
		if i%7==0: nav.slowdown[c]=.57
	for i in 64:
		var a:=Vector2i(i%8-4,i/8-4)
		var b:=a+(Vector2i.ONE if i%2 else Vector2i.RIGHT)
		var senior:=i%4==0
		var job:int=[Town.ROAM,Town.REST,Town.DRINK,Town.EAT,Town.EAT_GRAIN][i%5]
		ref.push(a,b,1.05,senior,.93,0.,.48,.52,.78,nav,terrain,job)
		if i%11==0:
			batch.push(a,b,1.05,senior,.93,0.,.48,.52,.78,nav,terrain,job)
			continue
		page.locate(i,a)
		page.change(i,Page.PACE,1.05)
		page.change(i,Page.AGE,65 if senior else 22)
		page.change(i,Page.RATE,.93)
		page.change(i,Page.TASK,job)
		page.set_value(i,Page.APPETITE,.48)
		page.set_value(i,Page.THIRST,.52)
		page.set_value(i,Page.ENERGY,.78)
		page.link(i,batch.enqueue(i,b))
	ref.publish()
	batch.publish_arrivals(page,nav,terrain)
	var ok:=batch.workers>0 and batch.records.to_byte_array()==ref.records.to_byte_array()
	if not ok: push_error("Diferencia entre tramos normales y llegadas por lote")
	print("LLEGADAS · ",batch.departures," en lote · ",batch.count-batch.departures," individuales · errores ",int(not ok))
	quit(int(not ok))
