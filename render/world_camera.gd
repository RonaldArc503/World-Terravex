extends RefCounted

# All distances here are visual. Terrain samples, walkable cells and the
# simulation never depend on this footprint.
const Basin=preload("res://world/basin.gd")
const PITCH:=.76
const MIN_SIZE:=5.
const MARGINS:=[14,22,30,8]
var margin:=0
var screen:=Vector2.ZERO
var max_size:=0.
var overview_size:=0.
var overview_center:=Vector3.ZERO
var far_plane:=650.
var revisions:=0

var _extent:=Vector2.ZERO
var _low:=0.
var _high:=0.
var _yaw:=INF
var _margin:=-1
var _right:=Vector2.RIGHT
var _down:=Vector2.DOWN
var _size:=-1.
var _limits:=PackedVector2Array()
var _pivot:=Vector2.ZERO
var _anchor:=Vector3.ZERO
var _step:=Vector3.ZERO

func bind(map:Basin):
	_extent=Vector2.ONE*map.extent
	_low=-12.
	_high=32.
	if map.version>1:
		_low=-1.
		_high=0.
		for height in map.elevation:
			_low=minf(_low,height)
			_high=maxf(_high,height)
		_high+=6.
	else:
		# Classic banks end at a fixed distance from their meandering shore.
		_extent.x+=24.
	_yaw=INF
	_size=-1.
	screen=Vector2.ZERO

func prepare(viewport:Vector2,angle:float):
	if screen==viewport and _yaw==angle and _margin==margin: return
	screen=viewport
	_yaw=angle
	_margin=margin
	_size=-1.
	_right=Vector2(cos(angle),-sin(angle))
	_down=Vector2(sin(angle),cos(angle))
	# Fit the projected relief below the toolbar. A rotation-independent
	# ceiling means turning at maximum zoom never pushes the view inward.
	var extra:float=MARGINS[margin]*.01
	var reserved:=minf(.16,40./screen.y)
	var height:=(_high-_low)*cos(PITCH)
	var diagonal:=2.*_extent.length()
	max_size=maxf(diagonal/screen.aspect(),(diagonal*sin(PITCH)+height)/(1.-reserved))*(1.+extra)
	var width:=2.*_right.abs().dot(_extent)
	var depth:=2.*_down.abs().dot(_extent)
	overview_size=maxf(width/screen.aspect(),(depth*sin(PITCH)+height)/(1.-reserved))*(1.+extra)
	overview_center=Vector3(0.,(_low+_high)*.5,0.)-pan(Vector2(0,screen.y*reserved*.5))*overview_size
	far_plane=maxf(650.,max_size*1.6+120.)

# Both dragging and zoom use the same orthographic inverse. The screen
# coordinates are in the stretched viewport's coordinate system.
func pan(pixels:Vector2) -> Vector3:
	var offset:=(_right*pixels.x+_down*(pixels.y/sin(PITCH)))/screen.y
	return Vector3(offset.x,0.,offset.y)

func anchor(focus:Vector3,offset:Vector2,size:float):
	_step=pan(offset)
	_anchor=focus+_step*size

func at_size(size:float) -> Vector3:
	return _anchor-_step*size

func _footprint(size:float):
	_size=size
	revisions+=1
	# Project the visible rectangle onto the ground. Extruding the four
	# corners by that rotated rectangle also keeps diagonal travel finite.
	var gap:=maxf(2.,minf(size,_extent.y)*MARGINS[margin]*.01)
	var across:=_right*(size*screen.aspect()*.5+gap)
	var along:=_down*(size*.5/sin(PITCH)+(_high-_low)*.5/tan(PITCH)+gap)
	var points:=PackedVector2Array()
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var corner:=_extent*Vector2(x,z)
			points.append(corner+across+along)
			points.append(corner+across-along)
			points.append(corner-across+along)
			points.append(corner-across-along)
	_limits=Geometry2D.convex_hull(points)
	_pivot=_down/tan(PITCH)

func limit(focus:Vector3,size:float) -> Vector3:
	if absf(focus.x)<=_extent.x and absf(focus.z)<=_extent.y: return focus
	if size!=_size: _footprint(size)
	# A high roof and a river bank can project to the same pixel. Include
	# their height difference even at the closest zoom.
	var shift:=_pivot*(focus.y-(_low+_high)*.5)
	var point:=Vector2(focus.x,focus.z)-shift
	if Geometry2D.is_point_in_polygon(point,_limits): return focus
	var nearest:=point
	var best:=INF
	for i in range(1,_limits.size()):
		var candidate:=Geometry2D.get_closest_point_to_segment(point,_limits[i-1],_limits[i])
		var d:=candidate.distance_squared_to(point)
		if d<best:
			nearest=candidate
			best=d
	nearest+=shift
	return Vector3(nearest.x,focus.y,nearest.y)
