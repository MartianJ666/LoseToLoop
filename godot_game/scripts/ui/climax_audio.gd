extends Node
const STEMS=["air","street","steps","bell","cups","piano","strings","knocks","static","voice0","voice1","voice2"]
var layers: Array[AudioStreamPlayer]=[]
var audition: AudioStreamPlayer
var heart: AudioStreamPlayer
var cues: Array[AudioStreamPlayer]=[]
var active: String=""

func sfx_gain() -> float:
	var ancestor=get_parent()
	while is_instance_valid(ancestor):
		var prefs=ancestor.get("preferences")
		if is_instance_valid(prefs): return clampf(prefs.level_sfx_volume,0,1)
		ancestor=ancestor.get_parent()
	return 1.0

func level(p: AudioStreamPlayer, base_db: float) -> void:
	p.set_meta("sfx_base_db",base_db)
	p.volume_linear=db_to_linear(base_db)*sfx_gain()
	p.set_meta("sfx_applied_linear",p.volume_linear)

func _process(_delta: float) -> void:
	for p in layers+cues+[heart,audition]:
		if not is_instance_valid(p): continue
		# Routing previews also set a layer's authored volume directly. Adopt that
		# value before applying the slider, rather than resetting it to a stale mix.
		var base=float(p.get_meta("sfx_base_db",0.0))
		if not is_equal_approx(p.volume_linear,float(p.get_meta("sfx_applied_linear",p.volume_linear))):
			base=linear_to_db(maxf(.00000001,p.volume_linear))
		level(p,base)

func player(id: String) -> AudioStreamPlayer:
	var p=AudioStreamPlayer.new()
	var path="res://assets/audio/climax/"+id+".wav"
	if ResourceLoader.exists(path): p.stream=load(path).duplicate()
	add_child(p)
	level(p,0.0)
	if p.stream is AudioStreamWAV:
		p.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		p.stream.loop_end=roundi(p.stream.get_length()*p.stream.mix_rate)
	return p

func _ready() -> void:
	for id in STEMS: layers.append(player(id))
	heart=player("heart"); level(heart,-6)
	audition=AudioStreamPlayer.new(); add_child(audition); level(audition,-1)
	for i in range(3):
		var p=player("knocks"); level(p,-6); cues.append(p)

func silence() -> void:
	active=""
	for p in layers+cues+[heart,audition]:
		if is_instance_valid(p): p.stop()

func preview(id: int) -> void:
	silence(); active="preview"
	if sfx_gain()<=0: return
	audition.stream=load("res://assets/audio/climax/sample%d.wav" % id).duplicate()
	if audition.stream is AudioStreamWAV: audition.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	duck_score()
	level(audition,-1)
	audition.play()

func alignment(shifts: Array) -> void:
	duck_score()
	silence(); active="align"
	if sfx_gain()<=0: return
	for i in range(3):
		# Circular delay agrees exactly with the eight visible half-second ticks.
		var delay=posmod([0,2,5][i]+int(shifts[i]),8)*.5
		level(cues[i],-6)
		cues[i].play(fposmod(4-delay,4))
	# Each track remains independently audible, while the player sees its own strip.

func overload(t: float) -> void:
	if active!="overload": silence(); active="overload"
	if sfx_gain()<=0:
		for p in layers: p.stop()
		return
	for i in range(layers.size()):
		var local=t-i*1.7
		var p=layers[i]
		if local<0 or p.stream==null: continue
		p.pitch_scale=lerpf(1,1.75,clampf((t-5)/21,0,1))*(1.0+i*.004)
		# The sum remains bounded; density and dissonance supply the pressure.
		var amplitude=.17*clampf(local/2.0,0,1)
		if t>25: amplitude*=maxf(.001,1-(t-25)/1.5)
		level(p,linear_to_db(maxf(.00000001,amplitude)))
		if not p.playing: p.play()

func heartbeat() -> void:
	if active=="heart": return
	silence(); active="heart"
	if sfx_gain()<=0: active=""; return
	level(heart,-6); heart.play()

func duck_score() -> void:
	var host=get_tree().current_scene
	if is_instance_valid(host) and is_instance_valid(host.get("music")): host.music.request_clue(1.0)

func set_paused(value: bool) -> void:
	for p in layers+cues+[heart,audition]: p.stream_paused=value
