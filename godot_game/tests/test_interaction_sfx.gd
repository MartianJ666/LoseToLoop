extends SceneTree

const Prefs=preload("res://scripts/preferences.gd")

class FakeHost:
	extends Node
	var preferences=Prefs.new()

var checks: int=0
var failures: int=0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		push_error(message)

func run() -> void:
	var host=FakeHost.new()
	root.add_child(host)
	var sound=preload("res://scripts/sound.gd").new()
	host.add_child(sound)
	await process_frame
	check(sound.action_players.size()==5,"Interaction sound pool has five players")
	var directory=DirAccess.open("res://assets/audio/interaction")
	check(directory!=null,"Interaction audio directory opens")
	if directory:
		for filename in directory.get_files():
			if not filename.ends_with(".wav"):
				continue
			var kind=filename.trim_suffix(".wav")
			var stream=load("res://assets/audio/interaction/"+filename)
			check(stream is AudioStreamWAV,"WAV imports as AudioStreamWAV: "+filename)
			if not stream is AudioStreamWAV:
				continue
			check(stream.get_length()>.04 and stream.get_length()<.6,"Clip duration is within interaction range: "+filename)
			sound.action(kind)
			check(sound.action_streams.has(kind),"Action loads into playback cache: "+filename)
			var triggered=false
			for player in sound.action_players:
				if player.stream==stream and player.playing:
					triggered=true
					break
			check(triggered,"Action starts a playback voice: "+filename)
	await process_frame
	var active=0
	for player in sound.action_players:
		if player.playing: active+=1
	check(active==sound.action_players.size(),"Five rapid actions occupy the complete voice pool")
	sound.action("cancel")
	active=0
	for player in sound.action_players:
		if player.playing: active+=1
	check(active==sound.action_players.size(),"Voice-pool overflow replaces a voice without reducing active playback")
	for player in sound.action_players: player.stop()
	sound.action_last_play.clear()
	host.preferences.level_sfx_volume=.5
	sound.action("turn")
	var scaled_voice: AudioStreamPlayer=null
	for player in sound.action_players:
		if player.playing: scaled_voice=player; break
	# Default action trim is now -3 dB; source dynamics remain unchanged.
	var expected_gain=-3.0+linear_to_db(.5)
	check(is_instance_valid(scaled_voice) and absf(scaled_voice.volume_db-expected_gain)<.05,"Level effect slider scales action gain")
	for player in sound.action_players: player.stop()
	sound.action_last_play.erase("paper")
	host.preferences.level_sfx_volume=0.0
	sound.action("paper")
	check(not sound.action_last_play.has("paper"),"Zero level effect volume suppresses interaction audio and duck requests")
	host.preferences.level_sfx_volume=.85
	host.preferences.level_sfx_volume=.5
	sound.effect("discover",-6.0)
	var expected_effect=-6.0+linear_to_db(.5)
	check(absf(sound.fx.volume_db-expected_effect)<.05,"Level effect slider scales non-clue sound effects")
	sound.fx.stop()
	host.preferences.level_sfx_volume=0.0
	sound.effect("discover")
	check(not sound.fx.playing,"Zero level effect volume suppresses one-shot effects")
	host.preferences.level_sfx_volume=.85
	print("INTERACTION_SFX_RESULT checks=",checks," failures=",failures," loaded=",sound.action_streams.size())
	sound.shutdown()
	sound.action_streams.clear()
	sound.queue_free()
	await process_frame
	await process_frame
	host.queue_free()
	quit(1 if failures else 0)
