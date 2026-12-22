extends RefCounted

# Opt-in probe. Store timings in memory until the first frames have been drawn.
var frames:Array=[]
var start:=0
var before_draw:=0
var last_end:=0
var stage:=""
var origin:=Time.get_ticks_usec()
var world_tick:=0

func begin(label:String,tick:int):
	world_tick=tick
	stage=label
	start=Time.get_ticks_usec()

func pre_draw():
	if start: before_draw=Time.get_ticks_usec()

func post_draw():
	if not start or not before_draw: return
	var end:=Time.get_ticks_usec()
	frames.append({"phase":stage,"tick":world_tick,"at_ms":(start-origin)*.001,
		"gap_ms":(start-last_end)*.001 if last_end else 0.,
		"prepare_ms":(before_draw-start)*.001,"draw_ms":(end-before_draw)*.001,
		"pipelines_mesh":Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH),
		"pipelines_surface":Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE),
		"pipelines_draw":Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW),
		"pipelines_specialization":Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION),
		"calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	last_end=end
	start=0
	before_draw=0

func save():
	var file:=FileAccess.open("user://startup.json",FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(frames,"  "))
	else: push_error("No se pudo guardar la medición de inicio")
