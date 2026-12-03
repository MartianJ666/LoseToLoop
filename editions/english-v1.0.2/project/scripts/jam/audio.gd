extends Node
const BANK="res://assets/jam/audio/"
var voices: Dictionary={}
var streams: Dictionary={}
var bed: AudioStreamPlayer
var ambience: AudioStreamPlayer
var reference: AudioStreamPlayer
var solo: AudioStreamPlayer
var effect: AudioStreamPlayer
var ending_music: AudioStreamPlayer
var foley: Dictionary={}
var model: RefCounted
var loop_seconds=10.4347916667
var master=.9
var music=.85
var effects=.9
var muted=false
var paused=false
var enabled=false
var preview=true
var reference_env="rain"
var solo_env="quiet"
var solo_until=0.0
var elapsed=0.0
var start_stamp=0.0
var halted_position=0.0
var focus_strength=1.0
const SCORE="res://assets/audio/pcm/score/Theme1/"
var music_banks: Array=[]
var music_ages: Array=[-1.0,-1.0]
var music_active=0
var music_clock=0.0
var music_duck=1.0
var music_policy: Dictionary
var clue_loop_seconds=4.5
var arrangement_count=0
var arrangement_gains: Array=[.9,0.0,0.0]
var transport_time=0.0
var last_bar=0
var outro_mode=false

func make_music(role: String) -> AudioStreamPlayer:
	var player=AudioStreamPlayer.new()
	player.stream=load(SCORE+role+".wav")
	player.volume_db=-80; add_child(player)
	return player

func make_player(key: String, loop: bool=true) -> AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	var s=load(BANK+key+".wav") as AudioStreamWAV
	if s:
		s=s.duplicate(); s.loop_mode=AudioStreamWAV.LOOP_FORWARD if loop else AudioStreamWAV.LOOP_DISABLED
		s.loop_begin=0; s.loop_end=roundi(clue_loop_seconds*s.mix_rate) if loop else 0
		p.stream=s; streams[key]=s
	p.volume_db=-80; add_child(p); return p
func _ready() -> void:
	var score=JSON.parse_string(FileAccess.get_file_as_string("res://assets/jam/score.json"))
	loop_seconds=float(score.loop_seconds)
	clue_loop_seconds=float(score.clue_loop_seconds)
	music_policy=JSON.parse_string(FileAccess.get_file_as_string("res://assets/jam/opus_music_policy.json"))
	for role in ["counter","window","door"]:
		for kind in ["a","b"]: voices[role+"_"+kind]=make_player(role+"_"+kind)
	for i in range(2):
		var bank=[]
		for role in music_policy.roles: bank.append(make_music(role))
		music_banks.append(bank)
	bed=music_banks[0][0]; ambience=make_player("rain")
	reference=make_player("ref_rain",false); solo=make_player("counter_a",false); effect=make_player("bell",false)
	ending_music=make_player("outro",false)
	for key in ["bell","lock"]: foley[key]=make_player(key,false)
func position() -> float:
	return music_clock if enabled else halted_position
func set_enabled(value: bool) -> void:
	outro_mode=value and model and model.phase=="ending"
	if enabled==value: return
	enabled=value
	if value:
		ending_music.stop()
		music_active=0; music_clock=halted_position; music_ages=[halted_position,-1.0]
		transport_time=halted_position; last_bar=floori(transport_time/2.25)
		arrangement_count=model.match_count() if model else 0
		arrangement_gains=music_policy.gains_by_matches[arrangement_count].duplicate()
		AudioServer.lock()
		for player in music_banks[0]: player.play(halted_position)
		for voice in voices.values(): voice.play(fposmod(halted_position,clue_loop_seconds))
		ambience.play(fposmod(halted_position,clue_loop_seconds))
		AudioServer.unlock()
	else:
		halted_position=position()
		for bank in music_banks:
			for player in bank: player.stop()
		ambience.stop(); reference.stop(); solo.stop()
		for voice in voices.values(): voice.stop()
func set_paused(value: bool) -> void:
	paused=value
	for player in get_children():
		if player is AudioStreamPlayer: player.stream_paused=value
func play_reference() -> void:
	if not model: return
	solo.stop(); reference_env=model.target()[0]
	reference.stream=load(BANK+"ref_"+reference_env+".wav").duplicate()
	reference.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	reference.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
	reference.play()
func audition() -> void:
	if not model: return
	reference.stop(); preview=true
	var role=model.SOURCES[model.focus]
	var key=role+"_"+str(model.features(model.focus)[1]).to_lower()
	solo.stream=streams[key].duplicate(); solo.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	var beat=60.0/80.0
	var first=0.0
	solo_env=model.features(model.focus)[0]
	solo.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
	solo.play(first); solo_until=elapsed+3.0*beat+.15
func compare() -> void:
	preview=false; solo.stop(); reference.stop()
func cue(key: String) -> void:
	if key=="outro":
		set_enabled(true); outro_mode=true; solo.stop(); reference.stop(); return
	var player=ending_music if key=="outro" else foley.get(key,effect)
	player.volume_db=linear_to_db(maxf(.0001,master*(music if key=="outro" else effects))) if not muted else -80
	player.play()
func stop_cues() -> void:
	outro_mode=false
	ending_music.stop(); effect.stop()
	for player in foley.values(): player.stop()
func sync() -> void:
	if not model: return
	solo.stop(); reference.stop()
func fade_player(player: AudioStreamPlayer, gain: float, delta: float) -> void:
	var current=db_to_linear(player.volume_db)
	var target=0.0 if muted else gain
	var next=move_toward(current,target,delta/float(music_policy.duck_down_s)) if target==0 else lerpf(current,target,1.0-exp(-delta*12))
	player.volume_db=linear_to_db(maxf(.0001,next))
func _process(delta: float) -> void:
	if paused: return
	elapsed+=delta
	if solo.playing and elapsed>=solo_until: solo.stop()
	if not model: return
	var speaking=reference.playing or solo.playing
	# Hover/selection does not leave a second continuous preview running beneath kept takes.
	var focused=-1
	for index in range(3):
		for kind in ["a","b"]:
			var chosen=int(model.kept[index])
			var wanted=chosen>=0 and str(model.features(index,chosen)[1]).to_lower()==kind
			var level=1.0 if wanted else 0.0
			if focused==index:
				level=(.8*focus_strength) if str(model.features(index)[1]).to_lower()==kind else 0.0
			elif focused>=0: level*=.44
			if speaking or outro_mode: level=0.0
			var player=voices[model.SOURCES[index]+"_"+kind]
			fade_player(player,level*master*effects*.6 if enabled else 0.0,delta)
	var env="quiet"
	if reference.playing: env=reference_env
	elif solo.playing: env=solo_env
	elif model.kept.any(func(v): return int(v)>=0):
		for i in range(3):
			if int(model.kept[i])>=0 and model.features(i,int(model.kept[i]))[0]=="rain": env="rain"
	# The ambience player always holds rain; quiet means no competing rain layer.
	fade_player(ambience,(float(music_policy.rain_gain) if env=="rain" and not reference.playing and not outro_mode else 0.0)*master*effects if enabled else 0.0,delta)
	music_duck=move_toward(music_duck,0.0,delta/float(music_policy.duck_down_s)) if speaking else move_toward(music_duck,1.0,delta/float(music_policy.duck_up_s))
	if enabled:
		transport_time+=delta
		var bar=floori(transport_time/2.25)
		if bar!=last_bar:
			last_bar=bar; arrangement_count=3 if outro_mode else model.match_count()
		for j in range(arrangement_gains.size()):
			arrangement_gains[j]=lerpf(float(arrangement_gains[j]),float(music_policy.gains_by_matches[arrangement_count][j]),1-exp(-delta*3))
		music_clock+=delta
		for i in range(2):
			if music_ages[i]>=0: music_ages[i]+=delta
		if music_clock>=loop_seconds:
			music_clock=fposmod(music_clock,loop_seconds); music_active=1-music_active
			music_ages[music_active]=music_clock
			AudioServer.lock()
			for player in music_banks[music_active]: player.play(music_clock)
			AudioServer.unlock()
	for i in range(2):
		for j in range(music_policy.roles.size()):
			var tail_start=38.25 if j==1 else 36.0
			var tail=pow(clampf(1.0-(float(music_ages[i])-tail_start)/7.0,0.0,1.0),2.0) if music_ages[i]>=0 else 0.0
			var gain=master*music*float(arrangement_gains[j])*music_duck*tail if enabled and not muted else 0.0
			music_banks[i][j].volume_db=linear_to_db(maxf(.0001,gain))
			if music_ages[i]>45.25:
				for player in music_banks[i]: player.stop()
				music_ages[i]=-1.0
	if speaking:
		reference.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
		solo.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
	effect.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
	ending_music.volume_db=linear_to_db(maxf(.0001,master*music)) if not muted else -80
	for player in foley.values(): player.volume_db=linear_to_db(maxf(.0001,master*effects)) if not muted else -80
func shutdown() -> void:
	set_enabled(false)
	for child in get_children():
		if child is AudioStreamPlayer: child.stop()
