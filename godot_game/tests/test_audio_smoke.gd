extends SceneTree

const Prefs=preload("res://scripts/preferences.gd")
const Puzzle=preload("res://scripts/puzzle_music.gd")

class FakeHost:
	extends Node
	var preferences=Prefs.new()

var checks=0
var failures=0

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error("AUDIO_SMOKE: "+message)

func _initialize() -> void:
	call_deferred("run")

func capture(sound: Node, name: String, action: Callable) -> AudioStreamWAV:
	var record=AudioEffectRecord.new()
	record.format=AudioStreamWAV.FORMAT_16_BITS
	var index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,record)
	record.set_recording_active(true)
	action.call()
	await create_timer(.22).timeout
	record.set_recording_active(false)
	var result=record.get_recording()
	if result:
		DirAccess.make_dir_recursive_absolute("E:/LoseToLoop/playtest/flicker-retest-v101/audio")
		result.save_to_wav("E:/LoseToLoop/playtest/flicker-retest-v101/audio/"+name+".wav")
	AudioServer.remove_bus_effect(0,index)
	return result

func run() -> void:
	var host=FakeHost.new()
	root.add_child(host)
	var sound=preload("res://scripts/sound.gd").new()
	host.add_child(sound)
	await process_frame

	var one=await capture(sound,"interaction-single",func(): sound.action("turn",-8))
	check(one!=null and not one.data.is_empty(),"interaction SFX produces captured PCM")
	var burst=await capture(sound,"interaction-burst",func():
		for kind in ["turn","turn","paper","ring_turn","memory_select"]:
			sound.action_last_play.erase(kind)
			sound.action(kind,-8))
	check(burst!=null and burst.data.size()>one.data.size()*.9,"overlapping interaction SFX produces continuous PCM")

	var puzzle=Puzzle.new()
	root.add_child(puzzle)
	await process_frame
	var levels=[]
	for i in range(90):
		puzzle.advance(1.0/60.0,"08",false,.7)
		levels.append(puzzle.level)
	await create_timer(.05).timeout
	check(puzzle.current_id=="08","puzzle cue starts on the requested level")
	check(levels.front()<.05,"puzzle music begins near silence")
	check(levels.back()>.98,"puzzle music reaches full gain")
	var monotonic=true
	for i in range(1,levels.size()):
		if levels[i]+.0001<levels[i-1]: monotonic=false
	check(monotonic,"puzzle entrance fades in monotonically")
	var before_out=puzzle.level
	puzzle.advance(1.0/60.0,"09",false,.7)
	check(puzzle.level<before_out and puzzle.current_id=="08","scene change begins a fade instead of cutting")
	var out_levels=[]
	for i in range(26):
		puzzle.advance(1.0/60.0,"09",false,.7)
		out_levels.append(puzzle.level)
	check(out_levels.back()<.05 and puzzle.target_id=="09","old level fades to silence before replacement")
	for i in range(90): puzzle.advance(1.0/60.0,"09",false,.7)
	check(puzzle.current_id=="09" and puzzle.level>.98,"next level fades in after the handoff")

	await capture(sound,"level-music-with-sfx",func():
		puzzle.advance(1.0/60.0,"09",false,.7)
		sound.action("memory_select",-10))
	check(puzzle.duck>=0 and puzzle.duck<=1,"scene score and interaction cue keep a valid mix envelope")

	var heart_record=AudioEffectRecord.new()
	heart_record.format=AudioStreamWAV.FORMAT_16_BITS
	var heart_index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,heart_record)
	var heart=preload("res://scripts/ui/climax_audio.gd").new()
	root.add_child(heart)
	await process_frame
	heart_record.set_recording_active(true)
	heart.heartbeat()
	await create_timer(4.25).timeout
	heart_record.set_recording_active(false)
	var captured_heart=heart_record.get_recording()
	check(captured_heart!=null and not captured_heart.data.is_empty(),"looping heartbeat produces captured PCM")
	if captured_heart:
		captured_heart.save_to_wav("E:/LoseToLoop/playtest/flicker-retest-v101/audio/heartbeat-loop.wav")
	captured_heart=null
	AudioServer.remove_bus_effect(0,heart_index)
	heart.silence(); heart.queue_free()

	sound.shutdown(); puzzle.shutdown()
	one=null; burst=null
	for _frame in range(3): await process_frame
	sound.queue_free(); puzzle.queue_free(); host.queue_free()
	for _frame in range(4): await process_frame
	await create_timer(.15).timeout
	print("AUDIO_SMOKE_OK: ",checks," checks")
	quit(1 if failures else 0)
