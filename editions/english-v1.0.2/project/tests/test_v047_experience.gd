extends SceneTree
var h: Control
var checks: int=0
var failures: int=0
const OUT="E:/LoseToLoop/playtest/v0.4.7"

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, caption: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(caption)

func shot(name: String) -> void:
	await create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+"/"+name+".png")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h)
	await create_timer(4.5).timeout
	h.test_mode=true; h.preferences.path="user://v047_experience.cfg"
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	h.new_game(); h.fit()
	h.preferences.reduced_motion=true; h.preferences.custom_cursor=false
	h.preferences.antialiasing=0
	await shot("aa-baseline")
	var baseline=root.get_texture().get_image().get_data()
	h.preferences.antialiasing=2
	await shot("aa-fine")
	check(baseline!=root.get_texture().get_image().get_data(),"Scene antialiasing changes rendered pixels with animation disabled")
	check(h.message_label.position.x>700 and h.message_label.position.y<220,"Room feedback is upper right")
	check(h.state.observations.has("first_habit"),"Opening private habit is retained")
	await shot("01-room")
	h.state.mark("parcel"); h.open_puzzle(0)
	var lab=h.puzzle_lab
	await lab.qa_click("想一想")
	check(lab.hint_level==1 and not lab.message.contains("下排中间"),"First hint does not reveal solution")
	await lab.qa_click("再提示"); check(lab.hint_level==2,"Second hint reveals a relationship")
	await lab.qa_click("再提示"); check(lab.message==lab.HINTS[0],"Third requested hint gives exact solution")
	lab.exit_lab()
	for i in range(3): h.state.mark("puzzle_%d" % i)
	h.state.day=2; h.state.mark("aligned"); h.open_puzzle(3); lab=h.puzzle_lab
	for action in ["cup","half","bell","full"]: lab.reenact(action)
	await process_frame; await process_frame
	check(lab.m.sequence.size()==4 and lab.complete_here,"Completed drawer keeps successful state")
	check(h.state.evidence.has("photo"),"Photo is awarded into the main campaign")
	await shot("02-photo-reward")
	lab.exit_lab()
	h.state.mark("memory_unlocked"); h.state.mark("puzzle_4"); h.open_puzzle(5); lab=h.puzzle_lab
	lab.m.record_source("A"); lab.m.slot=1; lab.m.record_source("B"); lab.m.move_inside(); lab.m.latch(); lab.m.ascend()
	lab.m.slot=0; lab.m.record_source("C"); lab.build()
	check(h.find_button(lab,"槽 1  /  C").selected,"Selected recording slot has a persistent border")
	check(h.find_button(lab,"取出机芯").get_script()==preload("res://scripts/ui/object_hit.gd"),"Cabinet is operated through its physical hit region")
	await shot("03-backroom")
	lab.m.slot=1; lab.m.record_source("C"); lab.report(lab.m.feedback); lab.build()
	check(lab.m.zone==1 and not lab.message.contains("B"),"Loss of platform sound reports the physical result")
	await shot("04-platform-feedback")
	lab.exit_lab()
	h.state.auditions={"a:33:1:true":{"seconds":3.25,"position":3.25}}
	h.state.save_game()
	var restored=h.StateModel.new(); check(restored.load_game(h.state.save_path),"New save reloads")
	check(restored.observations==h.state.observations and restored.auditions==h.state.auditions,"Observations and partial audition survive restart")
	h.show_notebook(); await shot("05-notebook")
	h.replay_observation("lab_route"); await create_timer(.2).timeout
	h.close_page(); await create_timer(1.0).timeout
	check(not h.audio.record_player.playing,"Leaving notebook cancels a replay sequence")
	h.state.mark("puzzle_5"); h.state.mark("core_installed"); h.start_memory()
	for id in ["keys","stool","hand"]: h.observe_memory(id)
	check(not h.memory_progress.text.contains("/ 3"),"Memory has no visible collection counter")
	await shot("06-memory")
	h.preferences.mobile_override=true
	for dimensions in [Vector2i(2400,1080),Vector2i(1440,1080)]:
		root.size=dimensions; h.preferences.apply(root); await process_frame
		for margin in [0,50,100]:
			h.preferences.safe_margin=margin; h.fit(); h.show_settings()
			check(h.find_button(h.display_settings,"选择分辨率")==null,"Mobile uses quality instead of resolution")
			await shot("07-mobile-%dx%d-margin-%d" % [dimensions.x,dimensions.y,margin])
			h.close_page(); await shot("08-room-%dx%d-margin-%d" % [dimensions.x,dimensions.y,margin])
			var message=h.message_label.get_global_rect()
			check(h.safe_viewport_rect.grow(1).encloses(message),"Guidance stays inside adjusted safe area")
	h.preferences.mobile_override=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	h.show_settings(); await shot("09-desktop-options")
	h.audio.shutdown()
	if failures==0: print("EXPERIENCE_V047_OK: %d checks" % checks)
	quit(1 if failures else 0)
