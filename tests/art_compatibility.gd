extends SceneTree

const State=preload("res://persistence/world_state.gd")
const Store=preload("res://persistence/save_store.gd")
const PowerView=preload("res://render/power_view.gd")
const Basin=preload("res://world/basin.gd")
const Sim=preload("res://simulation/walkers.gd")

func _initialize():
	var failures:=0
	var total:=0
	for file in DirAccess.get_files_at("res://examples"):
		if not file.ends_with(".sav"): continue
		var item:=Store._read("res://examples/"+file,true)
		total+=1
		if not item.has("snapshot"):
			failures+=1
			continue
		var a:=State.restore(item.snapshot.world)
		if not a or not State.valid_view(item.snapshot.view,a):
			failures+=1
			push_error(file+" no se pudo restaurar")
			continue
		var b:=State.restore(State.capture(a))
		if not b:
			failures+=1
			continue
		for i in 60:
			a.advance()
			b.advance()
		var equal:=var_to_bytes(State.capture(a))==var_to_bytes(State.capture(b))
		print(file," · 60 pasos idénticos ",equal," · balance ",a.routes.balanced())
		if not equal or not a.routes.balanced(): failures+=1
	if total==0: failures+=1
	for kind in [4,5,6]:
		var sim:=Sim.new(Basin.new(421,{"size":288 if kind==5 else 144,"layout":1,"rivers":0,"lakes":0}),24)
		sim.powers.impact(sim,kind,Vector2i.ZERO)
		var radius:int=sim.powers.RADIUS[kind]
		var wrong:=0
		for c in sim.eco.ash:
			var level:=PowerView._strength(sim.eco.ash,c,sim.eco.ash[c])
			if absf(level-(1.-c.length()/radius))>.003: wrong+=1
		if wrong or sim.eco.ash.has(Vector2i(radius+1,0)) or not sim.eco.ash.has(Vector2i(radius,0)):
			failures+=1
		print("Radio ",radius," · celdas ",sim.eco.ash.size()," · intensidad incorrecta ",wrong)
	print("COMPATIBILIDAD · ",total," ejemplos · errores ",failures)
	quit(int(failures>0))
