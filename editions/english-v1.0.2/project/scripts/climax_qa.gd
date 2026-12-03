extends RefCounted
const S=preload("res://scripts/climax_state.gd")

func wait_stage(qa: RefCounted, expected: String, timeout: float=20.0) -> bool:
	var started=Time.get_ticks_msec()
	while qa.chapter.model.climax.stage!=expected:
		if Time.get_ticks_msec()-started>int(timeout*1000.0): return false
		await qa.host.get_tree().create_timer(.05).timeout
	return true

func play(qa: RefCounted) -> void:
	var chapter=qa.chapter
	qa.check(chapter.view=="climax","Archive entry routes through the mainline climax")
	await qa.shot("climax-01-contact-sheet")
	await qa.click("试听 02"); await qa.click("联想 02"); await qa.click(S.TITLES[1]); await qa.click("联想 02"); await qa.click("放入录音")
	await qa.click("接好这三段")
	qa.check(chapter.model.climax.stage=="collect","Incomplete evidence does not advance")
	for i in range(3):
		var id=[2,0,4][i]
		await qa.click("试听 %02d" % (id+1))
		await qa.click("联想 %02d" % (id+1))
		await qa.click(S.TITLES[id])
		await qa.click("联想 %02d" % (id+1))
		var at=Vector2(78+i*384+172,284)
		await qa.point(at)
	await qa.shot("climax-02-selected")
	await qa.click("接好这三段")
	qa.check(chapter.model.climax.stage=="align","Physical evidence unlocks phase puzzle")
	await qa.click("放下唱针，合听")
	qa.check(chapter.model.climax.stage=="align","Wrong timing stays editable")
	await qa.click("听三段敲击")
	await qa.point(Vector2(990,353)); await qa.point(Vector2(990,353))
	for i in range(3): await qa.point(Vector2(1127,474))
	qa.check(chapter.model.climax.shifts==[0,6,3],"Independent controls adjust two film strips")
	await qa.shot("climax-03-aligned")
	# Return through settings/room reconstructs the puzzle from persisted decisions.
	await qa.click("返回柜台"); chapter.show("file"); await qa.host.get_tree().process_frame
	qa.check(chapter.model.climax.stage=="align","Leaving the scene keeps edit decisions")
	await qa.click("放下唱针，合听")
	qa.check(chapter.model.climax.stage=="overload","Successful puzzle starts performance")
	await qa.host.get_tree().create_timer(4).timeout
	await qa.click("暂停")
	var stamp=chapter.climax_screen.stage_clock
	await qa.host.get_tree().create_timer(.3).timeout
	qa.check(chapter.climax_screen.stage_clock==stamp,"Pause freezes performance clock")
	await qa.click("继续")
	await qa.host.get_tree().create_timer(17).timeout
	await qa.shot("climax-04-overload")
	qa.check(await wait_stage(qa,"heartbeat",15.0),"Dense stems cut to heartbeat automatically")
	await qa.point(Vector2(640,380)); await qa.point(Vector2(640,380))
	qa.check(chapter.model.climax.taps==1,"Double tap cannot consume multiple heartbeat beats")
	await qa.shot("climax-05-first-film")
	await qa.host.get_tree().create_timer(.8).timeout
	await qa.point(Vector2(640,380))
	await qa.click("返回柜台"); chapter.show("file"); await qa.host.get_tree().process_frame
	qa.check(chapter.climax_screen.paused and chapter.model.climax.taps==2,"Reentry preserves two developed films and waits silently for resume")
	qa.check(not chapter.climax_screen.audio.heart.playing,"Loaded performance does not autoplay sound")
	await qa.click("继续这段记忆")
	await qa.host.get_tree().create_timer(.8).timeout
	await qa.point(Vector2(640,380))
	qa.check(chapter.model.climax.stage=="reveal","Three lenient taps start automatic development")
	qa.check(await wait_stage(qa,"choose",12.0),"Revealed memories settle into the choice screen")
	await qa.shot("climax-06-choice")
	qa.check(chapter.model.climax.stage=="choose","Remaining film develops without more input")
	await qa.point(Vector2(628,550))
	qa.check(chapter.model.climax.choice==1 and chapter.model.has("climax_done"),"Memory selection writes a durable story outcome")
	await qa.click("带着它收好唱片")
	qa.check(chapter.view=="file","Climax returns to the actual chapter archive")

func run(owner: Control) -> void:
	await owner.get_tree().create_timer(4.8).timeout
	var qa=preload("res://scripts/rain_qa.gd").new(); qa.host=owner
	qa.touch="--touch" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): qa.captures=arg.trim_prefix("--capture="); DirAccess.make_dir_recursive_absolute(qa.captures)
	owner.rain=preload("res://scripts/rain_chapter.gd").new(owner); qa.chapter=owner.rain
	owner.rain_active=true; owner.started=true
	qa.chapter.model.path="user://climax_qa_chapter.json"
	qa.chapter.model.flags={"tag":true,"returned":true,"intro_seen":true}
	if qa.touch:
		owner.preferences.mobile_override=true; owner.preferences.safe_margin=100
		owner.preferences.fullscreen=false; owner.preferences.set_resolution(Vector2i(1440,1080)); owner.preferences.apply(owner.get_window()); owner.fit()
	qa.chapter.show("file")
	await owner.get_tree().process_frame
	await qa.welcome_controls()
	await play(qa)
	await qa.click("把唱片收进封套")
	qa.check(qa.chapter.model.has("filed"),"Complete integrated chapter archives")
	print("CLIMAX_INPUT_OK: ",qa.checks," checks, touch=",qa.touch)
	owner.get_tree().quit()
