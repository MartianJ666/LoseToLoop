extends SceneTree
var h: Control
var count=0
var failures=[]
func check(ok: bool, why: String) -> void:
	count+=1
	if not ok: failures.append(why); print("ISSUE ",why)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	h=load("res://scenes/jam_main.tscn").instantiate(); root.add_child(h); current_scene=h
	await create_timer(.2).timeout
	h.new_game(); h.model.path="user://revision-audio-test.json"
	for i in range(4): h.advance()
	var a=h.audio; a.set_process(false)
	check(a.music_banks.size()==2,"Two transport banks preserve tails, not duplicate steady backgrounds")
	for bank in a.music_banks:
		check(bank[0].stream.resource_path.contains("Theme1/Piano_Accompaniment"),"RinGin accompaniment asset")
		check(bank[1].stream.resource_path.contains("Theme1/Piano_MainMelody"),"RinGin melody asset")
	check(a.loop_seconds==36,"80 BPM 3/4, sixteen bars")
	check(a.clue_loop_seconds==4.5,"Clues repeat every two 3/4 bars")
	check(a.music_banks[0].size()==3,"At most three active arrangement roles")
	check(a.music_banks[0][2].stream.resource_path.contains("Strings_Sustain"),"Completion accent uses RinGin strings")
	h.model.keep(0); a.compare(); a._process(.2)
	check(a.voices.counter_a.volume_db>-40,"Kept clue audible")
	a.play_reference()
	a._process(.021)
	for bank in a.music_banks:
		for player in bank: check(player.volume_db<=-79,"Reference owns foreground over every music tail")
	for player in a.voices.values(): check(player.volume_db<=-79,"Reference suppresses other clue layers immediately")
	a._process(.1); check(a.ambience.volume_db<=-79,"Reference rain is not duplicated by shared ambient player")
	a.reference.stop(); a.audition(); check(a.solo.playing,"Single-source audition plays")
	a._process(.1); check(a.voices.counter_a.volume_db<=-79,"Solo does not duplicate kept source")
	a.solo.stop(); a.compare(); a._process(.7)
	check(a.bed.volume_db>-40,"RinGin resumes after listening")
	for matched in range(4):
		h.model.kept=[-1,-1,-1]
		for i in range(matched): h.model.kept[i]=[0,1,0][i]
		a._process(2.25-fposmod(a.transport_time,2.25)+.01)
		check(a.arrangement_count==matched,"Matching choices drive arrangement at bar boundary")
		check(float(a.music_policy.gains_by_matches[matched][0])==.9,"Piano foundation is preserved")
	check(float(a.music_policy.gains_by_matches[0][1])==0 and float(a.music_policy.gains_by_matches[2][1])==.8,"Melody emerges with correct choices")
	var before=a.music_active; a._process(36.05-a.music_clock)
	check(a.music_active!=before,"Phrase boundary starts alternate bank")
	check(a.music_ages[before]>36 and a.music_ages[before]<37,"Outgoing bank retains original tail age")
	check(a.music_banks[before][1].playing,"Extra melody bar is retained beyond boundary")
	a._process(9.3); check(a.music_ages[before]<0,"Outgoing tail is retired instead of accumulating")
	h.settings.music=0; h.apply_audio()
	for bank in a.music_banks:
		for player in bank: check(player.volume_db<=-79,"Zero music silences both banks")
	a._process(.1); check(a.voices.counter_a.volume_db>-40,"Zero music preserves clue audio")
	h.settings.music=.85; h.apply_audio(); a._process(.7)
	var saved_clock=a.music_clock
	h.model.phase="ending"; a.cue("outro"); a._process(.03)
	check(a.enabled and a.outro_mode,"Ending keeps existing music transport")
	check(a.music_clock>saved_clock,"Ending does not restart the phrase")
	check(not a.ending_music.playing,"Ending does not start a second premix")
	for player in a.voices.values(): check(player.volume_db<=-79,"Ending suppresses puzzle loops")
	for n in a.get_children():
		if n is AudioStreamPlayer: check(not n.stream.resource_path.ends_with("bed.wav"),"No procedural harmony bed remains")
	a.shutdown(); h.queue_free(); await create_timer(.1).timeout
	print("REVISION_AUDIO_QA ",count," checks, ",failures.size()," failures")
	quit(1 if failures else 0)
