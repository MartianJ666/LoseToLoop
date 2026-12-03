extends Node
var ambience: AudioStreamPlayer
var record_player: AudioStreamPlayer
var fx: AudioStreamPlayer
var action_players: Array[AudioStreamPlayer]=[]
var action_streams: Dictionary={}
var action_last_play: Dictionary={}
var muted: bool = false

func sfx_gain() -> float:
	var host=get_parent()
	return clampf(host.preferences.level_sfx_volume,0,1) if is_instance_valid(host.get("preferences")) else 1.0

func level(player: AudioStreamPlayer, base_db: float) -> void:
	player.set_meta("sfx_base_db",base_db)
	player.volume_linear=db_to_linear(base_db)*sfx_gain()

func _process(_delta: float) -> void:
	for p in [record_player,fx]+action_players:
		if is_instance_valid(p): p.volume_linear=db_to_linear(float(p.get_meta("sfx_base_db",-80.0)))*sfx_gain()

func _ready() -> void:
	ambience = AudioStreamPlayer.new()
	record_player = AudioStreamPlayer.new()
	fx = AudioStreamPlayer.new()
	for player in [ambience,record_player,fx]: add_child(player)
	for i in range(5):
		var player=AudioStreamPlayer.new()
		player.process_mode=Node.PROCESS_MODE_ALWAYS
		add_child(player); action_players.append(player)
	# Interaction audio is separate from the phrase-based MusicDirector.

func set_mute(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0,muted)

func play_record(name: String, pitch: float = 1.0, loop: bool=true, start: float=0.0) -> void:
	record_player.stop()
	# Silent auditions still own gameplay completion through the finished signal.
	record_player.stream_paused=false
	record_player.stream = load("res://assets/audio/" + name + ".wav")
	if record_player.stream is AudioStreamWAV:
		record_player.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD if loop and name!="memory" else AudioStreamWAV.LOOP_DISABLED
	record_player.pitch_scale = pitch
	level(record_player,-7.0 if name=="a_noise" else -2.0)
	var host=get_parent()
	if is_instance_valid(host.get("music")): host.music.request_clue(.9)
	record_player.play(start)
	preload("res://scripts/audio_clock.gd").start(record_player,start,loop)

func pause_record() -> void:
	preload("res://scripts/audio_clock.gd").pause(record_player,true)
	record_player.stream_paused=true

func resume_record() -> void:
	preload("res://scripts/audio_clock.gd").pause(record_player,false)
	record_player.stream_paused=false

func stop_record() -> void:
	record_player.stop()
	record_player.stream_paused=false

func set_suspended(value: bool) -> void:
	for player in [ambience,record_player,fx]+action_players:
		if is_instance_valid(player):
			preload("res://scripts/audio_clock.gd").pause(player,value)
			player.stream_paused=value

func effect(name: String, gain_db: float=-5.0) -> void:
	var host=get_parent()
	var user_gain=host.preferences.level_sfx_volume if is_instance_valid(host.get("preferences")) else 1.0
	if user_gain<=0.0: return
	fx.set_meta("music_clue",name.begins_with("rain_") or (name.begins_with("lab_") and name!="lab_success"))
	fx.stream = load("res://assets/audio/"+name+".wav")
	level(fx,gain_db)
	if fx.get_meta("music_clue",false):
		if is_instance_valid(host.get("music")): host.music.request_clue(.9)
	fx.play()

func action(kind: String, gain_db: float=-7.0) -> void:
	var path="res://assets/audio/interaction/"+kind+".wav"
	if not action_streams.has(kind):
		if not ResourceLoader.exists(path): return
		action_streams[kind]=load(path)
	var host=get_parent()
	var user_gain=host.preferences.level_sfx_volume if is_instance_valid(host.get("preferences")) else 1.0
	if user_gain<=0.0: return
	var now=Time.get_ticks_msec()
	var min_gap=65 if kind in ["ring_turn","glue_scrape"] else 25
	if now-int(action_last_play.get(kind,-10000))<min_gap: return
	action_last_play[kind]=now
	var player: AudioStreamPlayer
	for candidate in action_players:
		if not candidate.playing:
			player=candidate; break
	if not player:
		player=action_players[0]
		for candidate in action_players:
			if candidate.get_meta("action_order",0)<player.get_meta("action_order",0): player=candidate
	player.stream=action_streams[kind]
	# Delivered tactile clips peak at -12.4..-20.5 dBFS. Legacy -18/-20
	# call-site trims made them disappear; compress that trim range as a family,
	# preserving a quieter gesture tier and each recording's original dynamics.
	var action_gain=clampf(-3.0+(gain_db+7.0)*.25,-6.0,-3.0)
	if record_player.playing or (fx.playing and fx.get_meta("music_clue",false)): action_gain-=8.0
	level(player,action_gain)
	player.set_meta("action_order",now)
	player.play()
	if is_instance_valid(host.get("music")): host.music.request_action_duck(clampf(player.stream.get_length(),.18,.6))

func shutdown() -> void:
	for player in [ambience,record_player,fx]+action_players:
		player.stop()
		player.stream=null
	action_streams.clear()
	action_last_play.clear()
