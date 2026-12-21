extends SceneTree
const Basin=preload("res://world/basin.gd")
const Eco=preload("res://simulation/ecosystem.gd")
const Site=preload("res://world/settlement_site.gd")
func _initialize():
	var errors:=0
	var seeds:=[31415,31416,414,8765,42]
	seeds.append_array(range(31417,31437))
	for value in seeds:
		var e:=Eco.new(Basin.new(value))
		var t:=Time.get_ticks_msec()
		var site:=Site.new(e)
		print(value," ms ",Time.get_ticks_msec()-t," huts ",site.plots," water ",site.water," store ",site.store)
		if site.plots.size()!=2 or site.starts.size()!=6 or site.water==Site.NONE:
			push_error("No se encontró terreno para la semilla %d"%value)
			errors+=1
	print("Parcelas | semillas ",seeds.size()," | errores ",errors)
	quit(1 if errors else 0)
