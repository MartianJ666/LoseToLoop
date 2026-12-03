extends SceneTree
var failures=0
var checks=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func real_delay(seconds: float) -> void:
	# Headless SceneTreeTimer can consume the current frame's startup delta.
	# Measure the same real elapsed interval as the audio clock under test.
	var deadline=Time.get_ticks_usec()+int(seconds*1000000)
	while Time.get_ticks_usec()<deadline: await process_frame
func run() -> void:
	# Exercise the shipped Android branch on the desktop by changing only the
	# platform predicate. Its clock, pause and loop code is otherwise unchanged.
	var clock=GDScript.new()
	clock.source_code=FileAccess.get_file_as_string("res://scripts/audio_clock.gd").replace('OS.has_feature("android")','true')
	check(clock.reload()==OK,"Android clock compiles")
	var player=AudioStreamPlayer.new(); root.add_child(player)
	player.stream=load("res://assets/audio/rain_melody.wav")
	await process_frame
	clock.start(player,1.2)
	var first=clock.position(player)
	check(absf(first-1.2)<.04,"Seek/start offset is preserved")
	await real_delay(.08)
	print("CLOCK_TIMING first=",first," after=",clock.position(player)," meta=",player.get_meta("safe_audio_clock"))
	check(clock.position(player)>first+.04,"Clock advances without the native playback query")
	clock.pause(player,true); var held=clock.position(player)
	await real_delay(.12)
	check(absf(clock.position(player)-held)<.002,"Background pause freezes position")
	clock.pause(player,true)
	check(absf(clock.position(player)-held)<.002,"Repeated pause notification is idempotent")
	clock.pause(player,false); await real_delay(.08)
	check(clock.position(player)>held+.04 and clock.position(player)<held+.20,"Resume continues without consuming background time")
	var length=player.stream.get_length()
	clock.start(player,length-.05,true); await real_delay(.12)
	check(clock.position(player)<.25,"Loop wraps at the stream length")
	clock.start(player,length-.01,false); await real_delay(.08)
	check(is_equal_approx(clock.position(player),length),"One-shot position stops at its end")
	clock.start(player,.5)
	var stable=true
	for i in range(10000):
		if clock.position(player)<.5: stable=false; break
	check(stable,"Repeated position reads remain valid")
	player.stream=null; check(clock.position(player)==0,"Freed stream returns an empty position")
	check(clock.position(null)==0,"Missing player is safe")
	player.queue_free(); await process_frame
	print("ANDROID_AUDIO_CLOCK_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
