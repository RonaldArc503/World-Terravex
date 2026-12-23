extends "res://tests/legion_scene.gd"

# Use the same camera and reinforcements as the original legion test.
func snap(label:String):
	folder="res://build/lab/166/formation/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await super.snap(label)
	if label!="mil": return
	var formation:=game.camp.battle.formation
	var independent:=0
	var selected:=-1
	for id in formation.positions:
		if game.camp.figures.has(id): continue
		independent+=1
		if selected>=0: continue
		var p:=game.sim.town.people[id]
		var center:Vector3=formation.positions[id]+Vector3.UP*Scene.Camp.height_of(p)*.52
		var screen:=game.camera.unproject_position(center)
		if not Rect2(20,55,728,350).has_point(screen): continue
		if game.guide.click(screen)==game.population+id: selected=id
	print("Formación · ",formation.count," · sin malla individual ",independent," · selección ",selected)
	check(independent>=1000,"Sin duplicar las mallas de los refuerzos")
	check(selected>=0,"Selección de un soldado por su posición en la formación")
