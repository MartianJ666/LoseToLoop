extends RefCounted
## Android's native playback-position query is the symbolicated v0.9.5 crash site.
## Anchor a monotonic clock at each actual play/seek and freeze it with the player.
static func start(player: AudioStreamPlayer, offset: float=0.0, loop: bool=false) -> void:
	player.set_meta("safe_audio_clock",{"origin":Time.get_ticks_usec(),"offset":offset,"paused":false,"loop":loop})

static func position(player: AudioStreamPlayer) -> float:
	if not is_instance_valid(player) or player.stream==null: return 0.0
	if not OS.has_feature("android"): return player.get_playback_position()
	if not player.has_meta("safe_audio_clock"): return 0.0
	var clock: Dictionary=player.get_meta("safe_audio_clock")
	var elapsed=float(clock.offset)
	if not clock.paused: elapsed+=(Time.get_ticks_usec()-int(clock.origin))/1000000.0
	var length=player.stream.get_length()
	return fposmod(elapsed,length) if clock.loop and length>0 else minf(elapsed,length)

static func pause(player: AudioStreamPlayer, value: bool) -> void:
	if not is_instance_valid(player) or not player.has_meta("safe_audio_clock"): return
	var clock: Dictionary=player.get_meta("safe_audio_clock")
	if clock.paused==value: return
	if value: clock.offset+=(Time.get_ticks_usec()-int(clock.origin))/1000000.0
	else: clock.origin=Time.get_ticks_usec()
	clock.paused=value
