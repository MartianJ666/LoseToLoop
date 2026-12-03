extends RefCounted
var h: Control
var checks: int=0

func check(value: bool, message: String) -> void:
	checks+=1; h.qa_check(value,message)

func click(caption: String) -> void:
	await h.click_ui(caption)

func shot(name: String) -> void:
	await preload("res://scripts/campaign_qa.gd").new().shot_with_host(h,name)

func run(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.5).timeout
	h.new_game()
	var size=Vector2i(1440,1080)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--story-size="):
			var parts=arg.trim_prefix("--story-size=").split("x")
			size=Vector2i(int(parts[0]),int(parts[1]))
	h.preferences.set_resolution(size); h.preferences.fullscreen=false
	h.preferences.apply(h.get_window())
	h.state.mark("parcel"); h.state.mark("needle_box"); h.state.mark("sleeve")
	for i in range(3): h.state.complete_puzzle(i)
	h.state.rpm=33; h.state.needle=1; h.state.save_fragment("a",6)
	h.state.match_musicbox(1); h.state.close_day()
	h.state.environment=true; h.state.save_fragment("b",6); h.state.offset=1; h.state.save_fragment("compare",6)
	h.state.complete_puzzle(3); h.state.link_evidence("photo","musicbox")
	for i in [4,5]: h.state.complete_puzzle(i)
	h.state.install_core(); h.state.muted=true; h.audio.set_mute(true)
	h.location="archive"; h.state.last_room="archive"; h.close_page()
	await click("音乐盒"); await click("转动发条")
	check(h.page=="memory" and not h.audio.record_player.playing,"Silent memory begins from the restored object")
	await click("查看那只手")
	check(h.state.has("memory_hand") and not h.state.memory_complete(),"Physical hand target records one detail")
	await shot("memory-hand-4x3")
	await click("返回")
	check(h.page=="room" and not h.state.finished,"Leaving an incomplete memory does not force story advancement")
	await click("音乐盒"); await click("转动发条")
	check(h.memory_art.seen.size()==1 and h.memory_return.disabled,"Re-entering retains observations without granting an ending")
	await click("琴凳"); await click("琴键")
	check(h.state.memory_complete() and not h.memory_return.disabled,"Large labels are usable touch targets too")
	await shot("memory-complete-4x3")
	await click("回到雨夜"); await click("先记作「空拍」")
	check(h.state.record_name()=="空拍" and not h.state.finished,"Neutral label is a valid choice")
	await shot("record-note-4x3")
	await click("把唱片放回封套")
	await h.get_tree().create_timer(1.2).timeout
	check(h.state.finished and h.page=="ending" and h.state.has("record_filed"),"Only physical filing finishes the new chapter")
	var text=""
	for child in h.overlay.get_children():
		if child is Label: text+=child.text
	check(not "已故" in text,"Ending does not reveal the optional ledger before it is read")
	await shot("ending-4x3")
	await click("翻到第三张封套"); await click("翻开最后一折")
	check(h.state.has("third_note") and not h.audio.record_player.playing,"Hook follows voluntary fold opening without automatic sound")
	await shot("third-note-4x3")
	await click("留在店里")
	check(h.page=="room" and h.location=="counter" and h.state.finished,"Post-chapter exploration remains available")
	await click("无名包裹"); await click("看看第三张封套")
	check(h.page=="next_record" and h.find_button(h.overlay,"回到第一张唱片")!=null,"Hook remains accessible from the parcel and remembers its opened fold")
	await click("回到第一张唱片"); await click("保存并返回标题"); await click("继续游戏")
	check(h.state.record_name()=="空拍" and h.state.has("third_note") and h.state.finished,"Final save retains neutral choice and next sleeve")
	h.audio.shutdown()
	print("STORY_UI_QA_OK: %d checks, silent %s, physical and label targets, optional clues, reflection, filing and replay" % [checks,str(size)])
	h.get_tree().quit()
