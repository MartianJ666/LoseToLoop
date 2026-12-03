extends SceneTree
const Music=preload("res://scripts/music_director.gd")
const Score=preload("res://scripts/score_arrangement.gd")
const Fixture=preload("res://tests/test_music_director.gd")
const OUT="E:/LoseToLoop/playtest/release-polish-v101/music/engine/"
var checks=0
var failures=0
var m: Node
var capture: AudioEffectRecord
var frames=0
var longest_frame=0.0
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error("STEM_SCORE: "+why)
func _initialize() -> void: call_deferred("run")
func wait(seconds: float) -> void: await create_timer(seconds).timeout
func record_on() -> void: capture.set_recording_active(true)
func record_off(id: String) -> void:
	capture.set_recording_active(false)
	var audio=capture.get_recording()
	check(audio!=null and not audio.data.is_empty(),"Actual audio mixer produced "+id)
	if audio!=null: audio.save_to_wav(OUT+id+".wav")
func start(id: String, state: String, offset: float=0.0, target: String="credits") -> void:
	m.shutdown(); m.region=target; m.quiet=false; m.suppressed=false; m.puzzle_muted=false
	m.request_state(state); m.start_segment(id,offset); m.gain=1.0
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	m=Music.new(); root.add_child(m)
	capture=AudioEffectRecord.new(); capture.format=AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(0,capture)
	# Verify every shipped stem decodes, retains its origin and has no automatic loop.
	var stems=0
	for id in Music.IDS:
		check(m.stem_bank.ensure(id),"Bank loads "+id)
		for role in Score.roles(id):
			stems+=1
			var wav=m.stem_bank.banks[id][role]
			var overlap=2.25 if id in ["theme1","theme3"] and role in Score.MELODIES else 0.0
			check(wav is AudioStreamWAV and wav.mix_rate==48000 and wav.stereo and wav.format==AudioStreamWAV.FORMAT_16_BITS,"PCM48k stereo decoder: "+id+"/"+role)
			check(absf(wav.get_length()-(Music.duration(id)+overlap+7))<.001,"Per-role authored tail: "+id+"/"+role)
			check(wav.loop_mode==AudioStreamWAV.LOOP_DISABLED,"No file-tail loop: "+id+"/"+role)
	check(stems==32,"All 32 v3 stems are present")
	m.stem_bank.release()
	for state in Score.STATES:
		check(Score.STATES[state].size()<=5,"No all-track preset: "+state)
		check(Score.STATES[state].keys().all(func(role): return role in Score.THEME_ROLES),"Preset references delivered roles: "+state)
		for theme in ["theme1","theme3"]:
			check(Score.weights(theme,state).get("Piano_Accompaniment",0)>=.5,"Piano remains audible before every return to a piano intro: "+theme+"/"+state)
		for intro in ["intro1","intro2","intro3"]:
			check(Score.roles(intro).all(func(role): return role.begins_with("Piano_")) and Score.weights(intro,state).keys().all(func(role): return role.begins_with("Piano_")),"Intro contains piano only in every story state: "+intro+"/"+state)
	check(Score.envelope("theme1","ToyPiano_MainMelody",37)==1.0,"17th melody bar is preserved")
	check(Score.envelope("theme1","Kalimba_Arpeggio",37)<1.0,"Accompaniment tail begins at 36s")
	check(Score.envelope("theme2","Piano_MainMelody",19)<1.0,"Theme2 has no invented overlap")
	start("theme1","S13",2)
	var p=m.current.player; var gen=m.generation
	check(p.stream is AudioStreamSynchronized and p.stream.stream_count==12,"One synchronized transport owns the theme bank")
	check(m.current.targets.get("Piano_Accompaniment",0)>=.5 and m.current.targets.get("ToyPiano_MainMelody",0)>0 and m.current.targets.get("Kalimba_Arpeggio",0)>0,"Memory arrangement retains piano beneath toy melody and arpeggio")
	await wait(.25); record_on(); await wait(3)
	m.request_state("S14")
	var at=m.state_at
	check(at>m.age_of(m.current) and is_zero_approx(fposmod(at,2.25)),"Layer change waits for an actual bar boundary")
	await wait(4)
	check(m.current.player==p and m.generation==gen,"S13 to S14 never restarts or replaces the transport")
	check(is_equal_approx(m.current.levels.ToyPiano_MainMelody,.90) and is_equal_approx(m.current.levels.Kalimba_Arpeggio,.85),"Common layers keep their original gain")
	check(m.current.levels.get("Strings_Sustain",0)>.69,"Strings join at the existing musical phase")
	m.request_state("S13"); await wait(4)
	check(is_zero_approx(m.current.levels.Strings_Sustain),"Returning to S13 removes only strings")
	record_off("01-S13-S14-S13")
	m.request_state("S00"); m.request_state("S06"); m.request_state("S13")
	await wait(.1)
	check(m.state_at<0 and m.desired_state=="S13","Rapid cancelled scene changes do not leave a stale transition")
	m.set_suspended(true); var age=m.age_of(m.current); var state_at=m.state_at
	await wait(.4)
	check(absf(m.age_of(m.current)-age)<.01 and m.current.player.stream_paused,"Background freezes the synchronized transport")
	m.set_suspended(false); await wait(.25)
	check(m.age_of(m.current)>age,"Resume advances all layers together")
	check(m.stem_bank.resident_bytes()<110000000,"Only one current theme bank stays resident")
	for pair in [["theme1","S00"],["theme1","S06"],["theme3","S14"],["theme3","S05"],["theme2","S13"]]:
		start(pair[0],pair[1],2); await wait(.15)
		record_on(); await wait(3); record_off("sample-"+pair[0]+"-"+pair[1])
	for seam in [["theme1","theme1","credits"],["theme1","intro2","a"],["theme3","intro3","b"],["theme1","bridge1","b"],["bridge1","theme2","b"],["theme2","theme3","b"],["theme3","bridge2","a"],["bridge2","theme1","a"]]:
		start(seam[0],"S14",Music.duration(seam[0])-1,seam[2])
		m.alternate=seam[0]=="theme3" and seam[1]=="intro3"
		record_on(); await wait(2.5); record_off("seam-"+seam[0]+"-"+seam[1])
		check(m.current.id==seam[1],"Authored harmonic seam: "+str(seam))
		if seam[1] in ["intro2","intro3"]:
			check(m.voices.size()==2,"Intro entry preserves the outgoing theme's authored overlap")
			check(m.current.roles.all(func(role): return role.begins_with("Piano_")),"Returning intro plays only piano")
			var outgoing=m.voices[0]
			check(outgoing.levels.get("Piano_Accompaniment",0)>=.5,"Piano continues across the actual theme/intro handoff")
			check(Score.envelope(outgoing.id,"ToyPiano_MainMelody",m.age_of(outgoing))==1.0,"Actual returning phrase keeps the full 17th melody bar")
	# Exercise the actual scene selector rather than a second hardcoded routing table.
	var h=Fixture.FakeHost.new(); root.add_child(h)
	h.started=true; h.rain_active=true; h.page="rain_room"
	h.audio=preload("res://scripts/sound.gd").new(); h.add_child(h.audio); h.music=m; m.host=h
	h.rain.model.flags.parcel=true
	for view in ["room","photo","cabinet","shelf","bell","file"]:
		h.rain.view=view; m.follow_story()
		check(m.puzzle_id.is_empty(),"Narrative scene uses theme stems: "+view)
		check(m.desired_state==Score.choose(view,h.rain.model),"Scene routes to its arrangement: "+view)
	h.rain.view="photo"; await wait(2)
	h.preferences.level_music_volume=0; await wait(.3)
	check(m.gain==0,"Object-scene music respects the level music slider")
	h.preferences.level_music_volume=.70; await wait(2)
	check(m.gain>0,"Level music restores after the slider is raised")
	h.rain.listening=true; await wait(.3)
	check(m.gain==0,"Recorded clue audition silences every new stem")
	h.rain.listening=false
	for view in ["box","player","memory"]:
		h.rain.view=view; m.follow_story(); await wait(.2)
		check(m.suppressed and m.gain==0,"Listening puzzle remains unmasked: "+view)
	h.rain.view="overload"
	for stage in ["surge","threshold","heartbeat","develop","etch"]:
		h.rain.model.overload.stage=stage; m.follow_story()
		check(m.suppressed,"Performance remains protected: "+stage)
	h.rain.model.flags.filed=true; m.follow_story(); check(m.region=="b","Late memories request the B-minor arc")
	h.rain.view="door"; h.rain.model.door.stage="recognition"; m.follow_story()
	check(m.region=="a","Final recognition requests the return toward A minor")
	h.set_meta("credits_active",true); await wait(2)
	check(m.region=="credits" and m.gain>0 and m.desired_state=="S14","Credits continue the complete warm theme")
	var report={"checks":checks,"failures":failures,"stems":stems,"stateHistory":m.state_history,"residentBytes":m.stem_bank.resident_bytes()}
	m.host=null; m.shutdown(); await wait(.15)
	check(m.voices.is_empty() and m.stem_bank.banks.is_empty() and m.stem_bank.pending.is_empty(),"Shutdown releases players and all pending bank loads")
	h.audio.shutdown(); h.queue_free(); m.queue_free(); AudioServer.remove_bus_effect(0,0); await wait(.2)
	report.checks=checks; report.failures=failures
	var file=FileAccess.open(OUT+"runtime-report.json",FileAccess.WRITE); file.store_string(JSON.stringify(report,"  ")); file.close()
	print("STEM_SCORE_RESULT checks=",checks," failures=",failures)
	if failures==0: print("STEM_SCORE_OK")
	quit(1 if failures else 0)
