extends SceneTree

# Use exactly the production pixel artist, including all ten samples of the
# Blender clips. Encode only variable clothing and flag colors in alpha.
const Sheet=preload("res://render/formation_sheet.gd")
const Artist=preload("res://render/people_art.gd")
const Town=Artist.Town
class Stencil extends Artist:
	var masks:={}
	func _box(x:int,y:int,w:int,h:int,c:Color):
		img.fill_rect(Rect2i(x,y,w,h),masks.get(c,c))

func _initialize():
	var art:=Stencil.new()
	var sheet:=Sheet.new()
	sheet.dyes=Image.create(8,6,false,Image.FORMAT_RGBA8)
	for i in 6:
		var c:=Color(art.COATS[i])
		var palette:=[c,c.darkened(.23),c.darkened(.18),c.lightened(.42),c.lightened(.5),c.lightened(.12)]
		for j in palette.size():
			sheet.dyes.set_pixel(j,i,palette[j])
			if i==0: art.masks[palette[j]]=Color(0,0,0,(j+1.)/255.)
	art.colors=PackedColorArray([Color.GREEN])
	art.masks[Color.GREEN]=Color(0,0,0,7./255.)
	var p:=Town.Person.new()
	p.service.army=0
	p.service.unit=1
	var images:Array[Image]=[]
	var found:={}
	for variant in 18:
		p.style=variant%6
		p.age=25 if variant<6 else 61
		p.female=variant<12
		for gear in Sheet.KITS:
			p.gear=gear
			for action in 11:
				for sample in 10:
					art.cache.clear()
					art.combat(p,sample,action)
					var data:=art.img.get_data()
					if not found.has(data):
						found[data]=images.size()
						images.append(art.img)
					sheet.tiles.append(found[data])
	sheet.pixels=Image.create(Sheet.COLUMNS*32,ceili(float(images.size())/Sheet.COLUMNS)*32,false,Image.FORMAT_RGBA8)
	for i in images.size():
		sheet.pixels.blit_rect(images[i],Rect2i(0,0,32,32),Vector2i(i%Sheet.COLUMNS,i/Sheet.COLUMNS)*32)
	print("Poses ",sheet.tiles.size()," · únicas ",images.size()," · ",sheet.pixels.get_size())
	quit(ResourceSaver.save(sheet,"res://render/formation.res",ResourceSaver.FLAG_COMPRESS))
