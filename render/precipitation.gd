extends Node2D

const Weather=preload("res://simulation/weather.gd")
var curtain:=ColorRect.new()
var rain:=ShaderMaterial.new()
var elapsed:=0.
var bolt_age:=1.
var last:=0
var flash:=0.
var strength:=0.
var target:=Vector3.ZERO
var anchor:=Vector2.ZERO
var branches:Array[PackedVector2Array]=[]
var rng:=RandomNumberGenerator.new()

func _ready():
	rain.shader=preload("res://render/rain.gdshader")
	curtain.material=rain
	curtain.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(curtain)
	visible=false

func reset(w:Weather):
	last=w.strikes
	strength=w.amount*.01
	flash=0.
	bolt_age=1.
	elapsed=0.
	branches.clear()
	visible=false

func _trace(start:Vector2,end:Vector2,steps:int,jitter:float) -> PackedVector2Array:
	var points:=PackedVector2Array([start])
	for i in range(1,steps):
		var t:=float(i)/steps
		var offset:=rng.randf_range(-jitter,jitter)
		points.append((start.lerp(end,t)+Vector2(offset,rng.randf_range(-2.,2.))).round())
	points.append(end.round())
	return points

func _strike(game,w:Weather):
	var cell:=w.last_cell
	var tree=game.sim.eco.trees.get(cell)
	target=Vector3(cell.x,game.map.height(cell.x,cell.y),cell.y)
	if tree: target=tree.point+Vector3.UP*tree.height()*.68
	if w.manual_point!=Vector3.INF: target=w.manual_point
	bolt_age=0.
	last=w.strikes
	rng.seed=hash(Vector3i(cell.x,cell.y,last))
	branches.clear()
	var h:=get_viewport_rect().size.y
	var main:=_trace(Vector2.ZERO,Vector2(rng.randf_range(-80.,80.),-h),28,10.)
	branches.append(main)
	for k in [3,7,12,17,22]:
		var from:=main[k]
		var twig:=_trace(from,from+Vector2(rng.randf_range(29.,66.)*(-1 if k%2 else 1),rng.randf_range(19.,54.)),6,5.)
		branches.append(twig)

func sync(game,delta:float):
	var w:Weather=game.sim.weather
	if not game.paused:
		elapsed+=minf(delta,.1)
	# Finish a brief flash even when the player pauses on impact.
	bolt_age+=delta
	if last!=w.strikes: _strike(game,w)
	var was_active:=visible
	var previous:=strength
	strength=w.amount*.01
	visible=strength>0. or bolt_age<.34
	if not visible and not was_active: return
	var old_flash:=flash
	flash=0.
	if bolt_age<.34:
		anchor=game.camera.unproject_position(target).round()
		var distance:=target.distance_to(game.focus)
		flash=(1.-smoothstep(.018,.32,bolt_age))*(1.-smoothstep(game.zoom*.65,game.zoom+105.,distance))
		queue_redraw()
	elif not branches.is_empty():
		branches.clear()
		queue_redraw()
	if previous!=strength or old_flash!=flash: game._light()
	var fade:=1.-smoothstep(22.,102.,game.zoom)
	curtain.size=get_viewport_rect().size
	rain.set_shader_parameter("amount",strength)
	rain.set_shader_parameter("seconds",elapsed)
	rain.set_shader_parameter("wind",cos(game.yaw-.5))
	rain.set_shader_parameter("zoom_fade",fade)
	rain.set_shader_parameter("flash",flash)
	game.terrain.turf.set_shader_parameter("rain",strength)
	game.terrain.stream.set_shader_parameter("rain",strength*fade)
	game.terrain.stream.set_shader_parameter("rain_time",elapsed)

func _draw():
	if branches.is_empty() or bolt_age>.28: return
	var alpha:=1.-smoothstep(.06,.28,bolt_age)
	draw_set_transform(anchor)
	var progress:=bolt_age/.28
	draw_arc(Vector2.ZERO,3.+progress*23.,0.,TAU,20,Color(.74,.91,1.,alpha*.8),2.)
	for i in 18:
		var dir:=Vector2.from_angle(i*2.4)
		var p:=dir*(3.+progress*(17.+i%5*6.))
		p.y=p.y*.68-20.*sin(progress*PI)
		draw_rect(Rect2(p.round(),Vector2(2,3)),Color(1.,.88,.55,alpha))
	for i in branches.size():
		var branch:=branches[i]
		if i==0:
			draw_polyline(branch,Color(.46,.67,1.,alpha*.23),10.)
			draw_polyline(branch,Color(.58,.82,1.,alpha*.65),4.)
		draw_polyline(branch,Color(.93,.99,1.,alpha if i==0 else alpha*.74),2. if i==0 else 1.)
	draw_set_transform(Vector2.ZERO)
