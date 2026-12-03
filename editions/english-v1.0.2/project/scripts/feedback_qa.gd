extends RefCounted
var h: Control
var checks: int=0

func check(value: bool, caption: String) -> void:
	checks+=1
	h.qa_check(value,caption)

func shot(name: String) -> void:
	await preload("res://scripts/campaign_qa.gd").new().shot_with_host(h,name)

func run(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.5).timeout
	h.new_game()
	h.state.mark("parcel"); h.state.mark("puzzle_0")
	h.location="archive"; h.close_page()
	await h.click_ui("旧地板")
	var lab=h.puzzle_lab
	check(not lab.route_visible(Vector2i(3,0)),"Faraway tiles are hidden")
	check(h.find_button(lab,"地面3-0")==null,"Hidden tiles cannot be clicked")
	check(h.find_button(lab,"地面1-2")!=null,"Adjacent tile is actionable")
	var recording=h.find_button(lab,"听脚步录音")
	check(recording.size.y>=80 and recording.treatment=="listen","Recording entry is a large dedicated button")
	await shot("route-start")
	await lab.qa_click("地面1-2")
	check(h.find_button(lab,"地面2-2")!=null and h.find_button(lab,"地面0-0")==null,"Spotlight follows the player")
	await shot("route-step")
	check(lab.status.position.x>700 and lab.status.position.y<220,"Live guidance is at the upper right")
	lab.exit_lab()
	h.state.mark("puzzle_1"); h.state.mark("puzzle_2"); h.state.mark("needle_box"); h.state.mark("sleeve")
	h.show_repair("a")
	check(h.find_button(h.overlay,"45 转").selected,"Selected speed is bright")
	check(not h.find_button(h.overlay,"33⅓ 转").selected,"Unselected speed is not marked active")
	await h.click_ui("33⅓ 转"); await h.click_ui("细针")
	check(h.find_button(h.overlay,"33⅓ 转").selected and h.find_button(h.overlay,"细针").selected,"New speed and needle are highlighted")
	check(not h.find_button(h.overlay,"33⅓ 转").disabled,"Selected is distinct from unavailable")
	await h.click_ui("落下唱针 / 暂停")
	await h.get_tree().create_timer(2.0).timeout
	await h.click_ui("落下唱针 / 暂停")
	var before=h.listened
	check(before>1.9 and before<5.0 and not h.playing,"Pause retains partial listening progress")
	check(h.audio.record_player.stream_paused,"Audio pauses at its current position")
	await h.get_tree().create_timer(.5).timeout
	check(is_equal_approx(h.listened,before) and h.commit_button.disabled,"Paused time does not count as listening")
	await shot("repair-paused")
	await h.click_ui("落下唱针 / 暂停")
	await h.get_tree().create_timer(6.1-before).timeout
	check(h.listened>=6 and not h.commit_button.disabled,"Resumed listening completes the same passage")
	check(not h.playing and not h.audio.record_player.playing,"Passage ends once without automatic looping")
	await shot("repair-ready")
	await h.click_ui("落下唱针 / 暂停")
	await h.get_tree().create_timer(.35).timeout
	await h.click_ui("落下唱针 / 暂停")
	check(h.listened>=6 and not h.commit_button.disabled,"Pausing a replay preserves the right to record")
	await h.click_ui("记录片段")
	check(h.state.has("a_repaired"),"Recording after replay pause succeeds")
	await h.click_ui("45 转")
	check(h.listened==0 and h.commit_button.disabled,"Changed reading does not inherit qualified progress")
	await h.click_ui("33⅓ 转")
	check(h.listened>=6 and h.commit_button.disabled,"Returning restores progress without requiring duplicate confirmation")
	h.audio.shutdown()
	print("FEEDBACK_QA_OK: %d checks, spotlight, selected controls, pause/resume and eligibility" % checks)
	h.get_tree().quit()
