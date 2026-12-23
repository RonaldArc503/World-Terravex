extends SceneTree
# Cross-check the native records before projection, including off-screen
# figures and jobs which don't appear in the island benchmark.
const Town=preload("res://simulation/settlement.gd")
const State=preload("res://persistence/world_state.gd")
const Batch=preload("res://render/civilian_batch.gd")
const Sectors=preload("res://render/resident_sectors.gd")
var errors:=0
var comparisons:=0

func check(ok:bool,label:String):
	if ok: return
	push_error(label)
	errors+=1

func compare(t:Town,figures:Dictionary):
	var snapshot:=Sectors.Snapshot.new()
	snapshot.build(t)
	var ordered:Array[Town.Person]=[]
	for block in snapshot.blocks.values(): ordered.append_array(block.members)
	var capture:=Batch.Capture.new()
	var expected:=capture.gather(ordered,figures,t.tick)
	var separate:Array[Town.Person]=[]
	for part in capture.chunks: separate.append_array(part.individual)
	var page:=t.state
	var water:=t.site.water
	var spec:=PackedFloat64Array([page.count,t.tick,t.people.size(),water.x,water.y])
	var rows:=PackedVector3Array()
	var singles:=PackedInt32Array()
	rows.resize(page.count*4)
	singles.resize(page.count+2)
	var data:=[spec,page.facts,page.current,page.previous,PackedInt32Array(figures.keys()),rows,singles]
	var found:int=ClassDB.class_call_static(Town.Motion.CLASS,&"visible_residents",data)
	check(found>=0 and found*4==expected.size(),"Número de poses")
	if found<0: return
	rows=data[5]
	singles=data[6]
	check(rows.slice(0,found*4)==expected,"Celdas, orientaciones, posiciones y banderas")
	check(singles[0]==separate.size(),"Número de figuras individuales")
	for i in mini(singles[0],separate.size()):
		check(t.living[singles[i+2]]==separate[i],"Orden de las figuras")
	var drinking:=false
	for p in t.living:
		if p.task in [Town.DRINK,Town.FILL] and p.cell==water and not p.walking(): drinking=true
	check(singles[1]==int(drinking),"Marca del río")
	comparisons+=t.living.size()
	data[6]=PackedInt32Array()
	check(ClassDB.class_call_static(Town.Motion.CLASS,&"visible_residents",data)==-1,"Rechazar una salida incompleta")

func _initialize():
	if not Batch.has_columns:
		push_error("Se necesita AmberMotion.visible_residents")
		quit(2)
		return
	var sim:=State.Sim.new(State.Basin.new(42,{"size":192}),8,true)
	var t:=sim.town
	while t.living.size()<1800: t.new_resident(0)
	t.tick=321
	var figures:={}
	# The first comparison seeds fields before binding, the others mutate
	# them while bound and cover integer boundaries of negative sectors.
	for step in 3:
		for i in t.living.size():
			var p:=t.living[i]
			p.task=(i+step)%Town.ACTIONS.size()
			p.cell=Vector2i(i%67-34,(i*13+step)%71-35)
			p.direction=Vector2(i%3-1,(i+step)%5-2).normalized()
			p.previous=Vector3(p.cell.x,1.3,p.cell.y)
			p.current=p.previous+Vector3(p.direction.x,.2,p.direction.y)
			p.path=PackedVector2Array([p.cell,p.cell+Vector2i.RIGHT]) if (i+step)%2 else PackedVector2Array()
			p.style=(i+step)%6
			p.trade=2 if i%11==step else -1
			p.cargo=Town.GRAIN if i%31==step else Town.EMPTY
			p.sheltered=i%17==step
			p.age=(i+step)%90
			p.service.hit=t.tick-5 if i%7==step else t.tick-6
			p.service.unit=int(i%19==step)
			p.service.army=i%10-1
			p.gear=int(i%3==step)
			p.service.joined=0 if i%23==step else -1
			p.service.alert=int(i%29==step)
			if i%43==step: figures[p.id]=true
		t.living[0].task=Town.DRINK
		t.living[0].cell=t.site.water
		t.living[0].path=PackedVector2Array()
		if step==2: t.living[0].task=Town.IDLE
		t.prepare_state()
		compare(t,figures)
	print("VISIBILIDAD · ",comparisons," registros · errores ",errors)
	quit(int(errors>0))
