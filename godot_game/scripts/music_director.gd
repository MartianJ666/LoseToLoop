extends Node
## Score phrases follow the audio clock, not scene lifetime or WAV file length.
## Original 17th bars remain at full gain; only the subsequent tail fades.
const Score=preload("res://scripts/score_arrangement.gd")
const Bank=preload("res://scripts/score_bank.gd")
var stem_bank=Bank.new()
var score_state="S00"
var desired_state="S00"
var state_at=-1.0
var level_context=false
var state_history: Array[String]=[]
const BAR=2.25
const TAIL=7.0
const BASE_GAIN=0.42 # Legacy full-mix fallback.
const STEM_GAIN=1.60 # Fixed family gain; measured PCM sums/seams: playtest/release-polish-v101/music.
const IDS=["intro1","intro2","intro3","theme1","theme2","theme3","bridge1","bridge2"]
const ALLOWED={"intro1":["intro1","intro2"],"intro2":["intro2","theme1"],
	"theme1":["theme1","intro2","bridge1"],"bridge1":["theme2"],
	"theme2":["theme3","intro3"],"intro3":["theme3"],
	"theme3":["theme3","intro3","bridge2"],"bridge2":["theme1"]}
var host: Node
var streams: Dictionary={}
var voices: Array[Dictionary]=[]
var current: Dictionary={}
var region: String="off"
var quiet: bool=false
var gain: float=0.0
var suppressed: bool=false
var suspended: bool=false
var alternate: bool=false
var generation: int=0
var history: Array[String]=[]
var last_clock: float=0.0
var menu_exit_at: float=-1.0
var cue_hold: float=0.0
var puzzle_score: Node
var puzzle_id: String=""
var puzzle_muted: bool=false

static func duration(id: String) -> float:
	return 36.0 if id in ["theme1","theme3"] else 18.0

static func overlap(id: String) -> float:
	return BAR if id in ["theme1","theme3"] else 0.0

static func envelope(id: String, age: float) -> float:
	var tail_start=duration(id)+overlap(id)
	return pow(clampf(1.0-(age-tail_start)/TAIL,0.0,1.0),2.0)

static func next_segment(id: String, target: String, sparse: bool, variation: bool) -> String:
	match id:
		"intro1": return "intro1" if target=="menu" else "intro2"
		"intro2": return "intro2" if target=="opening" else "theme1"
		"bridge2": return "theme1"
		"theme1": return "theme1" if target=="credits" else "bridge1" if target=="b" else "intro2"
		"bridge1": return "theme2"
		"theme2": return "intro3" if sparse else "theme3"
		"intro3": return "theme3"
		"theme3": return "theme3" if target=="credits" else "bridge2" if target=="a" else ("intro3" if sparse or variation else "theme3")
	return "intro2"

func _ready() -> void:
	name="MusicDirector"
	process_mode=Node.PROCESS_MODE_ALWAYS
	puzzle_score=preload("res://scripts/puzzle_music.gd").new(); add_child(puzzle_score)
	# Keep only the current phrase and its outgoing tails resident. Loading eight
	# complete PCM files at launch wastes mobile memory even before the first scene.

func ensure_stream(id: String) -> bool:
	if id not in IDS: return false
	if not streams.has(id):
		var stream=load("res://assets/audio/pcm/bgm/"+id+".wav") as AudioStreamWAV
		if not stream: return false
		stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
		streams[id]=stream
	return true

func trim_streams() -> void:
	var active={}
	for voice in voices: active[voice.id]=true
	for id in streams.keys():
		if not active.has(id): streams.erase(id)
	stem_bank.trim(active)

func set_region(value: String) -> void:
	if value==region: return
	var previous=region
	region=value
	if value=="off":
		shutdown(); return
	if value=="menu":
		# Returning to the title is an explicit musical reset; fade instead of cutting.
		for voice in voices: voice.release_at=age_of(voice)
		current={}; menu_exit_at=-1; alternate=false
		start_segment("intro1")
	elif current.is_empty():
		start_segment("theme1" if value=="credits" else "intro3" if value=="b" else "intro2")
	elif previous=="menu" and current.id=="intro1":
		# Complete all eight bars. The exported file's remaining 30 seconds are tail,
		# not additional composition. Never restart intro2 at an unrelated chord.
		menu_exit_at=duration("intro1")

func start_segment(id: String, offset: float=0.0) -> void:
	if id not in IDS: return
	var player=AudioStreamPlayer.new()
	var mix: AudioStreamSynchronized
	var roles=Score.roles(id)
	var weights=Score.weights(id,desired_state)
	if stem_bank.ensure(id):
		mix=AudioStreamSynchronized.new(); mix.stream_count=roles.size()
		for i in range(roles.size()):
			mix.set_sync_stream(i,stem_bank.banks[id][roles[i]])
			var level=float(weights.get(roles[i],0.0))*Score.envelope(id,roles[i],offset)
			mix.set_sync_stream_volume(i,linear_to_db(maxf(.00000001,level)))
		player.stream=mix
	else:
		# Preserve all eight original full phrases as a recoverable fallback.
		if not ensure_stream(id): player.free(); return
		player.stream=streams[id]
	player.volume_db=-80.0
	add_child(player)
	player.play(offset)
	preload("res://scripts/audio_clock.gd").start(player,offset)
	preload("res://scripts/audio_clock.gd").pause(player,suspended)
	player.stream_paused=suspended
	generation+=1
	current={"id":id,"player":player,"release_at":-1.0,"entry":offset,"clock":offset,
		"mix":mix,"roles":roles,"levels":weights.duplicate(),"targets":weights.duplicate(),"state":desired_state}
	score_state=desired_state; state_at=-1.0
	voices.append(current); last_clock=offset
	history.append(id)
	if history.size()>32: history.pop_front()

func request_state(value: String) -> void:
	if not Score.STATES.has(value): value="S00"
	desired_state=value
	if current.is_empty(): score_state=value; state_at=-1.0; return
	if value==score_state: state_at=-1.0; return
	if state_at<0: state_at=(floorf(age_of(current)/BAR)+1.0)*BAR

func apply_arrangement() -> void:
	if current.is_empty(): return
	score_state=desired_state; state_at=-1.0
	current.state=score_state
	current.targets=Score.weights(current.id,score_state).duplicate()
	state_history.append(score_state)
	if state_history.size()>24: state_history.pop_front()

func update_mix(voice: Dictionary, age: float, delta: float) -> void:
	if voice.mix==null: return
	for i in range(voice.roles.size()):
		var role: String=voice.roles[i]
		var weight=float(voice.levels.get(role,0.0))
		if voice==current:
			var target=float(voice.targets.get(role,0.0))
			weight=move_toward(weight,target,delta/1.5)
			voice.levels[role]=weight
		var level=weight*Score.envelope(voice.id,role,age)
		voice.mix.set_sync_stream_volume(i,linear_to_db(maxf(.00000001,level)))

func age_of(voice: Dictionary) -> float:
	var p: AudioStreamPlayer=voice.player
	return maxf(float(voice.clock),preload("res://scripts/audio_clock.gd").position(p)+AudioServer.get_time_since_last_mix()) if p.playing and not p.stream_paused else float(voice.clock)

func request_clue(seconds: float=0.8) -> void:
	cue_hold=maxf(cue_hold,seconds)
	# The clue's first attack must be clear, including before the next process tick.
	gain=0.0
	for voice in voices: voice.player.volume_db=-80.0

func request_action_duck(seconds: float=.18) -> void:
	if is_instance_valid(puzzle_score): puzzle_score.request_action_duck(seconds)

func follow_story() -> void:
	if not is_instance_valid(host): return
	if host.get_meta("credits_active",false):
		puzzle_id=""; puzzle_muted=true; suppressed=false; quiet=false; cue_hold=0.0; level_context=false
		request_state("S14"); set_region("credits"); return
	puzzle_id=""; puzzle_muted=false; level_context=false
	var arrangement="S00"
	var target="menu" if not host.started else "a"
	suppressed=false; quiet=false
	if host.page=="splash": target="off"
	if host.rain_active and host.rain:
		var chapter=host.rain
		var model=chapter.model
		if chapter.review_active: suppressed=true; puzzle_muted=true
		var music_view: String=chapter.view
		if music_view=="notes": music_view=chapter.return_view
		puzzle_id=puzzle_score.choose(music_view,model)
		arrangement=Score.choose(music_view,model)
		if Score.narrative(music_view,model):
			puzzle_id=""; level_context=music_view not in ["room","intro"]
		puzzle_muted=chapter.listening
		var screen=chapter.climax_screen if chapter.view=="climax" else chapter.overload_screen if chapter.view=="overload" else null
		if is_instance_valid(screen):
			puzzle_muted=puzzle_muted or screen.paused
			if is_instance_valid(screen.audio):
				for sound in screen.audio.layers+screen.audio.cues+[screen.audio.audition,screen.audio.heart]:
					if sound.playing and not sound.stream_paused: puzzle_muted=true
		# The mother-box sequence moves toward B minor through the authored bridges.
		if model.has("filed") and not model.has("story_complete"): target="b"
		if chapter.view=="door" and model.door.stage in ["recognition","door","outside","end"]: target="a"
		if chapter.view=="intro": target="opening"; puzzle_id=""
		quiet=chapter.view in ["intro","photo","letter","ledger","notes"]
		# These screens ask the player to judge sound, so BGM is completely absent.
		suppressed=chapter.view in ["box","player","memory"]
		if chapter.view=="climax":
			suppressed=model.climax.stage in ["collect","align","overload","heartbeat","reveal"]
		if chapter.view=="overload":
			suppressed=model.overload.stage in ["awakening","surge","threshold","retreat","heartbeat","develop","routing","etch"]
			quiet=model.overload.stage in ["arrival","contents","rings","needle","lake"]
		if chapter.view=="door":
			quiet=model.door.stage in ["parcel","recognition","door"]
			if model.door.stage in ["outside","end"]:
				suppressed=true; puzzle_muted=true; puzzle_id=""
		if chapter.view=="intro" and is_instance_valid(chapter.opening) and chapter.opening.paused: suppressed=true
	if is_instance_valid(host.audio):
		var sounds=host.audio
		var playing_record=sounds.record_player.playing and not sounds.record_player.stream_paused
		var playing_fx=sounds.fx.playing and not sounds.fx.stream_paused and sounds.fx.get_meta("music_clue",false)
		if playing_record or playing_fx: cue_hold=.65
		if cue_hold>0: suppressed=true
		if cue_hold>0: puzzle_muted=true
	if host.page=="mechanism": suppressed=true
	if host.rain_active and host.rain and host.rain.review_active: suppressed=true; puzzle_muted=true
	if not host.started or host.page=="splash": puzzle_id=""
	request_state(arrangement)
	set_region(target)

func _process(delta: float) -> void:
	if suspended: return
	cue_hold=maxf(0.0,cue_hold-delta)
	follow_story()
	var story_gain=host.preferences.music_volume if is_instance_valid(host) else 1.0
	var level_gain=host.preferences.level_music_volume if is_instance_valid(host) else 1.0
	if is_instance_valid(puzzle_score): puzzle_score.advance(delta,puzzle_id,puzzle_muted or suppressed or cue_hold>0,level_gain)
	if current.is_empty(): return
	var age=age_of(current)
	# Fallback only when the device was lost or a stream actually finished.
	if not current.player.playing: age=last_clock+delta
	age=maxf(last_clock,age)
	current.clock=age
	last_clock=age
	if state_at>=0 and age>=state_at: apply_arrangement()
	var boundary=menu_exit_at if menu_exit_at>=0 else duration(current.id)
	if age>=boundary-3.0: stem_bank.prefetch(next_segment(current.id,region,quiet,alternate))
	if age>=boundary:
		var old_id: String=current.id
		# Authored intro tails overlap the next complete phrase; do not fade out
		# the old intro in .65 s just because the Start button was pressed.
		var next=next_segment(old_id,region,quiet,alternate)
		assert(next in ALLOWED[old_id])
		if old_id in ["theme1","theme3"]: alternate=not alternate
		menu_exit_at=-1.0
		# Seek by the measured overshoot, including the next mix quantum. A late
		# render frame must not shift every later phrase by another render frame.
		start_segment(next,maxf(0.0,age-boundary)+AudioServer.get_time_to_next_mix())
	var theme_volume=level_gain if level_context else story_gain
	var blocked=suppressed or (puzzle_muted and region!="credits") or puzzle_id!="" or puzzle_score.current_id!=""
	var desired=0.0 if blocked else theme_volume*(.85 if region=="menu" else .8 if quiet else 1.0)
	if level_context: desired*=puzzle_score.duck
	# Listening is silent from its first frame; hold and slow recovery protect gaps.
	gain=0.0 if blocked else move_toward(gain,desired,delta/(.12 if desired<gain else 1.8))
	for i in range(voices.size()-1,-1,-1):
		var voice=voices[i]
		var t=age_of(voice)
		voice.clock=t
		var level=envelope(voice.id,t)
		if voice.release_at>=0: level*=clampf(1.0-(t-voice.release_at)/.65,0.0,1.0)
		update_mix(voice,t,delta)
		# Per-stem tails distinguish the eight overlapping melodies from accompaniment.
		var group_level=envelope(voice.id,t) if voice.mix==null else 1.0
		if voice.release_at>=0: group_level*=clampf(1.0-(t-voice.release_at)/.65,0.0,1.0)
		voice.player.volume_db=linear_to_db(maxf(.00000001,(STEM_GAIN if voice.mix!=null else BASE_GAIN)*gain*group_level))
		if level<=0.0 or (voice!=current and not voice.player.playing):
			voice.player.stop(); voice.player.queue_free(); voices.remove_at(i)
	trim_streams()

func set_suspended(value: bool) -> void:
	suspended=value
	if is_instance_valid(puzzle_score): puzzle_score.set_suspended(value)
	for voice in voices:
		voice.clock=age_of(voice)
		preload("res://scripts/audio_clock.gd").pause(voice.player,value)
		voice.player.stream_paused=value

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED: set_suspended(true)
	elif what==NOTIFICATION_APPLICATION_RESUMED: set_suspended(false)

func shutdown() -> void:
	if is_instance_valid(puzzle_score): puzzle_score.shutdown()
	puzzle_id=""
	for voice in voices:
		voice.player.stop(); voice.player.stream=null; voice.player.queue_free()
	voices.clear(); current={}; menu_exit_at=-1; gain=0.0
	streams.clear(); stem_bank.release(); state_at=-1.0
