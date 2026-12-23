extends AudioStreamPlayer

const SONGS:=["ambiente01","ambiente02","ambiente03"]
const GAIN:=.68
var rng:=RandomNumberGenerator.new()
var remaining:=0.
var bag:Array[String]=[]
var last_song:=""
var level:=0.

func _ready():
	rng.randomize()
	finished.connect(_ended)
	restart()

func restart():
	stop()
	stream_paused=false
	stream=null
	level=0.
	remaining=rng.randf_range(5.,12.)

func _ended():
	stream=null
	level=0.
	remaining=rng.randf_range(50.,115.)

# Play all three before refilling. Keep the last pick across world loads
# and exclude it from the first draw of the following round.
func _draw() -> String:
	if bag.is_empty(): bag.assign(SONGS)
	var index:=rng.randi_range(0,bag.size()-1)
	if bag.size()>1 and bag[index]==last_song:
		index=(index+rng.randi_range(1,bag.size()-1))%bag.size()
	last_song=bag.pop_at(index)
	return last_song

# Use real seconds. Hold both the countdown and the current song when the
# player pauses, opens the atlas, mutes the music or visits a battle.
func advance(dt:float,bank:Dictionary,hold:bool) -> String:
	var started:=""
	if not stream:
		if hold: return ""
		remaining-=dt
		if remaining>0.: return ""
		started=_draw()
		stream=bank[started]
		volume_db=-80.
		play()
	var target:=0. if hold else GAIN
	if level!=target:
		level=move_toward(level,target,GAIN*dt/(.68 if hold else 3.2))
		volume_linear=maxf(.0001,level)
	var suspended:=hold and level==0.
	if stream_paused!=suspended: stream_paused=suspended
	return started
