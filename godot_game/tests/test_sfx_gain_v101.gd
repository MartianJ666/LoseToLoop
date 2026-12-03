extends SceneTree
const OUT="E:/LoseToLoop/playtest/release-polish-v101/sfx/"
class Host:
	extends Node
	var preferences=preload("res://scripts/preferences.gd").new()
var failures=0
var checks=0
var capture: AudioEffectRecord
var h: Node
var sound: Node
var climax: Node
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(label)
func record(id: String, trigger: Callable, seconds: float=.45, silent: bool=false) -> void:
	sound.shutdown(); climax.silence()
	# Drain queued mixer buffers from the preceding capture before asserting zero.
	await create_timer(.35).timeout
	capture.set_recording_active(true); trigger.call()
	await create_timer(seconds).timeout
	capture.set_recording_active(false)
	var wav=capture.get_recording()
	check(wav!=null and not wav.data.is_empty(),"Captured actual PCM: "+id)
	if wav==null: return
	wav.save_to_wav(OUT+id+".wav")
	var peak=0.0
	for i in range(0,wav.data.size(),2): peak=maxf(peak,absf(wav.data.decode_s16(i)/32768.0))
	check(peak==0 if silent else peak>.0005 and peak<.9,"PCM silence/audibility/headroom: "+id)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=Host.new(); root.add_child(h)
	sound=preload("res://scripts/sound.gd").new(); h.add_child(sound)
	climax=preload("res://scripts/ui/climax_audio.gd").new(); h.add_child(climax)
	await process_frame
	AudioServer.set_bus_volume_db(0,linear_to_db(.9))
	capture=AudioEffectRecord.new(); capture.format=AudioStreamWAV.FORMAT_16_BITS; AudioServer.add_bus_effect(0,capture)
	await record("ring-minus20",func(): sound.action("ring_turn",-20))
	await record("scrape-minus18",func(): sound.action("glue_scrape",-18))
	await record("default-memory",func(): sound.action("memory_select"))
	await record("five-actions",func():
		for kind in ["paper","door_push","glue_scrape","turn","memory_select"]: sound.action(kind))
	await record("record-default",func(): sound.play_record("a_clean",1,false))
	await record("preview-default",func(): climax.preview(1),1.0)
	await record("heart-default",func(): climax.heartbeat(),1.0)
	await record("alignment-default",func(): climax.alignment([0,0,0]),1.0)
	await record("direct-layer-preview",func():
		climax.layers[0].volume_db=-9; climax.layers[0].play(); climax._process(0),.5)
	h.preferences.level_sfx_volume=.45
	await record("record-half",func(): sound.play_record("a_clean",1,false))
	sound.play_record("a_clean",1,false); sound.action_last_play.clear(); sound.action("turn")
	check(sound.action_players.any(func(p): return p.playing and float(p.get_meta("sfx_base_db",0))<=-11),"Tactile feedback remains quieter underneath listening clues")
	h.preferences.level_sfx_volume=0
	await record("zero-all",func():
		sound.action("turn"); sound.effect("rain_note_0"); sound.play_record("a_clean",1,false)
		climax.preview(1); climax.heartbeat(); climax.alignment([0,0,0]); climax.overload(20),.5,true)
	h.preferences.level_sfx_volume=.9
	await record("zero-during-playback",func():
		sound.play_record("a_clean",1,true); climax.heartbeat(); h.preferences.level_sfx_volume=0
		sound._process(0); climax._process(0),.5,true)
	capture.set_recording_active(false)
	sound.shutdown(); climax.silence()
	for p in climax.layers+climax.cues+[climax.heart,climax.audition]: p.stream=null
	# Playback references retire on the audio mixer thread, not the render frame.
	await create_timer(.35).timeout
	AudioServer.remove_bus_effect(0,0)
	capture=null
	h.queue_free()
	await process_frame
	sound=null; climax=null; h=null
	await create_timer(.25).timeout
	print("SFX_GAIN_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
