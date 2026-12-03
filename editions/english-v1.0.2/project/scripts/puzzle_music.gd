extends Node
const ACTIVE_IDS=["06","08","09","10","11","13","15"]
const RESERVED_IDS=["12","16","19","22"] # Future story candidates, never auto-play.
## Prepared PCM loops wrap in the audio mixer, never on a render-frame timer.
## Predecoded samples avoid Vorbis synthesis during scene changes.
var player: AudioStreamPlayer
var current_id: String=""
var target_id: String=""
var level: float=0.0
var duck: float=1.0
var action_duck_hold: float=0.0
var suspended: bool=false
var positions: Dictionary={}

func _ready() -> void:
	player=AudioStreamPlayer.new(); add_child(player)
	player.volume_db=-80

static func choose(view: String, model: RefCounted) -> String:
	match view:
		"photo","letter": return "09"
		"box": return "08"
		"repair": return "06"
		"player": return "15"
		"memory": return "13" if model.has("door") else "15"
		"bell": return "09"
		"file","ending": return "13"
		"climax":
			return {"collect":"08","align":"10","choose":"13","resolved":"13"}.get(model.climax.stage,"")
		"overload":
			return {"arrival":"11","unwrap":"11","contents":"11","rings":"08","needle":"15","lake":"15","routing":"10","seal":"13","waiting":"13"}.get(model.overload.stage,"")
		"door":
			return {"return":"13","order":"15","spacing":"10","needle":"13","parcel":"09","recognition":"13","door":"13"}.get(model.door.stage,"")
	return ""

func advance(delta: float, id: String, muted: bool, user_volume: float) -> void:
	if suspended: return
	target_id=id
	if user_volume<=0.0:
		if is_instance_valid(player) and player.playing:
			if current_id!="": positions[current_id]=preload("res://scripts/audio_clock.gd").position(player)
			player.stop(); player.stream=null
		current_id=""; level=0.0; duck=1.0; action_duck_hold=0.0
		return
	# Duck before audition; restoring takes longer than a gap between melody notes.
	action_duck_hold=maxf(0.0,action_duck_hold-delta)
	var target_duck=0.0 if muted else .30 if action_duck_hold>0.0 else 1.0
	var duck_time=.06 if muted else .045 if target_duck<duck else .30 if action_duck_hold>0.0 else 1.8
	duck=move_toward(duck,target_duck,delta/duck_time)
	if current_id!=target_id:
		level=move_toward(level,0.0,delta/.45)
		if level<=0:
			if current_id!="": positions[current_id]=preload("res://scripts/audio_clock.gd").position(player)
			player.stop(); player.stream=null; current_id=target_id
			if current_id!="":
				var stream=load("res://assets/audio/pcm/puzzles/"+current_id+".wav").duplicate() as AudioStreamWAV
				stream.loop_begin=0
				stream.loop_end=int(round(stream.get_length()*stream.mix_rate))
				stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
				player.stream=stream
				player.play(fposmod(float(positions.get(current_id,0.0)),stream.get_length()))
				preload("res://scripts/audio_clock.gd").start(player,fposmod(float(positions.get(current_id,0.0)),stream.get_length()),true)
	else: level=move_toward(level,1.0,delta/1.2)
	player.volume_db=linear_to_db(maxf(.0001,level*duck*user_volume*.50))

func request_action_duck(seconds: float=.18) -> void:
	action_duck_hold=maxf(action_duck_hold,seconds)

func set_suspended(value: bool) -> void:
	suspended=value
	if is_instance_valid(player):
		preload("res://scripts/audio_clock.gd").pause(player,value)
		player.stream_paused=value

func shutdown() -> void:
	if is_instance_valid(player): player.stop(); player.stream=null
	current_id=""; target_id=""; level=0; positions.clear()
	action_duck_hold=0.0; duck=1.0
