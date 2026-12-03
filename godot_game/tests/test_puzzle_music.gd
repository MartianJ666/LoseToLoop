extends SceneTree
const Music=preload("res://scripts/music_director.gd")
const Puzzle=preload("res://scripts/puzzle_music.gd")
const Fixture=preload("res://tests/test_music_director.gd")
var checks=0
var failures=0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var h=Fixture.FakeHost.new(); root.add_child(h)
	h.audio=preload("res://scripts/sound.gd").new(); h.add_child(h.audio)
	var m=Music.new(); m.host=h; h.add_child(m)
	h.music=m
	await create_timer(.2).timeout
	check(m.current.id=="intro1" and m.puzzle_id=="","Original title melody remains")
	h.started=true; h.rain_active=true; h.page="rain_room"
	var found={}
	for view in ["parcel","photo","letter","box","cabinet","shelf","repair","player","memory","bell","file","ending"]:
		h.rain.view=view
		for late in [false,true]:
			h.rain.model.flags.loosened=late; h.rain.model.flags.door=late
			m.follow_story(); found[m.puzzle_id]=true
			check(m.puzzle_id=="" or m.puzzle_id in Puzzle.ACTIVE_IDS,"Only approved current cues for "+view)
	for pair in [["climax",["collect","align","choose","resolved"]],["overload",["arrival","unwrap","contents","rings","needle","lake","awakening","retreat","routing","seal","waiting"]]]:
		h.rain.view=pair[0]
		for stage in pair[1]:
			if pair[0]=="climax": h.rain.model.climax.stage=stage
			else: h.rain.model.overload.stage=stage
			m.follow_story(); found[m.puzzle_id]=true
	found.erase("")
	check(found.size()>=5,"Distinct puzzle cues remain reachable alongside the new narrative stems")
	for id in found: check(id in Puzzle.ACTIVE_IDS,"No unapproved track "+id)
	h.rain.view="box"; await create_timer(2).timeout
	check(m.puzzle_score.current_id=="08" and m.puzzle_score.player.playing,"Melody puzzle uses suspense candidate 08")
	h.rain.listening=true; await create_timer(.2).timeout
	check(m.puzzle_score.duck==0,"Whole reference melody silences score")
	h.rain.listening=false; h.audio.effect("rain_note_0"); await create_timer(.15).timeout
	check(m.puzzle_score.duck==0,"Player notes also silence score")
	h.audio.fx.stop(); m.cue_hold=0; await create_timer(2).timeout
	check(m.puzzle_score.duck==0,"Listening puzzle remains quiet even between notes")
	h.rain.view="photo"; await create_timer(2).timeout
	check(m.puzzle_score.duck>.99 and m.puzzle_id=="" and m.desired_state=="S13","Photo switches to the transparent-memory stem arrangement")
	h.rain.return_view="box"; h.rain.view="notes"; m.follow_story()
	check(m.puzzle_id=="08","Review retains underlying puzzle cue")
	h.rain.view="climax"
	var screen=preload("res://scripts/ui/memory_climax.gd").new()
	# Bare test screen must not run its scene-dependent _ready.
	screen.audio=preload("res://scripts/ui/climax_audio.gd").new(); h.add_child(screen.audio)
	h.rain.climax_screen=screen; h.rain.model.climax.stage="collect"
	screen.audio.preview(0); m.follow_story()
	check(m.puzzle_muted,"Recording previews suppress music")
	screen.audio.silence(); screen.paused=true; m.follow_story()
	check(m.puzzle_muted,"Paused dramatic scene is silent")
	screen.paused=false
	for stage in ["overload","heartbeat","reveal"]:
		h.rain.model.climax.stage=stage; m.follow_story()
		check(m.puzzle_id=="" and m.suppressed,"Original performance protected: "+stage)
	h.rain.view="overload"
	for stage in ["surge","threshold","heartbeat","develop","etch"]:
		h.rain.model.overload.stage=stage; m.follow_story()
		check(m.puzzle_id=="" and m.suppressed,"Original climax protected: "+stage)
	h.rain.view="photo"; await create_timer(2).timeout
	h.preferences.level_music_volume=0; await create_timer(.08).timeout
	check(not m.puzzle_score.player.playing and m.puzzle_score.player.stream==null and m.puzzle_score.current_id.is_empty(),"Music volume zero releases the active PCM track")
	h.preferences.level_music_volume=.7
	await create_timer(1.2).timeout
	h.audio.action("turn"); await create_timer(.12).timeout
	check(m.puzzle_score.action_duck_hold>0 and m.puzzle_score.duck<.7,"Interaction sound ducks the scene score")
	m.set_suspended(true); await create_timer(.1).timeout
	var pos=m.puzzle_score.player.get_playback_position()
	await create_timer(.3).timeout
	check(abs(m.puzzle_score.player.get_playback_position()-pos)<.01,"Suspend freezes new score")
	m.set_suspended(false)
	# Drive each actual decoder across its baked seam; loop occurs inside audio mixer.
	for id in Puzzle.ACTIVE_IDS:
		var stream=load("res://assets/audio/pcm/puzzles/"+id+".wav").duplicate() as AudioStreamWAV
		stream.loop_begin=0
		stream.loop_end=int(round(stream.get_length()*stream.mix_rate))
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		var p=AudioStreamPlayer.new(); root.add_child(p); p.stream=stream
		p.volume_db=-80; p.play(stream.get_length()-.08)
		await create_timer(.20).timeout
		check(p.playing and p.get_playback_position()<1,"Decoder wraps without stopping "+id)
		p.stop(); p.queue_free()
	m.shutdown(); check(m.puzzle_score.player.stream==null,"Shutdown frees decoder")
	screen.audio.queue_free(); screen.audio=null; screen.free(); h.queue_free()
	await create_timer(.3).timeout
	print("PUZZLE_MUSIC: ",checks," checks, ",failures," failures")
	if failures==0: print("PUZZLE_MUSIC_OK")
	quit(1 if failures else 0)
