extends SceneTree

const Score=preload("res://scripts/score_arrangement.gd")
class Host:
	extends Node
	var preferences=preload("res://scripts/preferences.gd").new()
	var music: Node
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func run() -> void:
	var h=Host.new(); root.add_child(h)
	var sound=preload("res://scripts/sound.gd").new(); h.add_child(sound)
	h.music=preload("res://scripts/music_director.gd").new(); h.add_child(h.music)
	h.music.set_process(false)
	for state in Score.STATES:
		for segment in ["theme1","theme3","intro1","intro2","intro3"]:
			check(Score.weights(segment,state).get("Piano_Accompaniment",0)>0,"Piano continuity: "+segment+"/"+state)
	h.preferences.level_sfx_volume=0
	var completed=[false]
	sound.record_player.finished.connect(func(): completed[0]=true,CONNECT_ONE_SHOT)
	var stream=load("res://assets/audio/a_clean.wav")
	sound.play_record("a_clean",1,false,maxf(0,stream.get_length()-.12))
	check(sound.record_player.playing,"Muted clue must retain its transport")
	check(is_zero_approx(sound.record_player.volume_linear),"Muted clue must have exactly zero gain")
	await create_timer(.45).timeout
	check(completed[0],"Muted clue must emit finished so puzzle progression can complete")
	h.preferences.level_sfx_volume=.5
	sound.play_record("a_clean",1,false)
	check(is_equal_approx(sound.record_player.volume_linear,db_to_linear(-2.0)*.5),"Live slider preserves authored record trim")
	sound.stop_record(); sound.action("ring_turn",-20)
	check(sound.action_players.any(func(p): return p.playing and is_equal_approx(p.volume_linear,db_to_linear(-6.0)*.5)),"Quiet action tier applies actual slider gain")
	check(h.music.puzzle_score.action_duck_hold>=.18,"Playing an action requests music duck")
	h.preferences.level_sfx_volume=0; sound._process(0)
	check(sound.action_players.all(func(p): return is_zero_approx(p.volume_linear)),"Live mute silences active actions")
	sound.shutdown(); h.music.shutdown(); h.queue_free()
	await create_timer(.2).timeout
	print("AUDIT_GROUP1_AUDIO checks=",checks," failures=",failures)
	quit(1 if failures else 0)
