extends RefCounted
var h: Control

func shot_with_host(host: Control, name: String) -> void:
	h=host
	await shot(name)

func shot(name: String) -> void:
	if h.capture_folder.is_empty(): return
	await h.await_idle()
	DirAccess.make_dir_recursive_absolute(h.capture_folder)
	var point=h.root.get_global_transform()*Vector2(30,700)
	var motion=InputEventMouseMotion.new(); motion.position=point
	if DisplayServer.get_name()!="headless": h.get_viewport().warp_mouse(point)
	h.get_viewport().push_input(motion,true)
	await h.get_tree().create_timer(.3).timeout
	await RenderingServer.frame_post_draw
	h.get_viewport().get_texture().get_image().save_png(h.capture_folder+"/"+name+".png")

func click(text: String) -> void:
	await h.click_ui(text)

func solve(index: int, caption: String) -> void:
	await click(caption)
	h.qa_check(h.page=="mechanism" and is_instance_valid(h.puzzle_lab),"Physical hotspot enters mechanism")
	h.puzzle_lab.snapshot_dir=h.capture_folder
	await h.puzzle_lab.qa_solve_current()
	h.qa_check(h.state.has("puzzle_%d" % index),"Mechanism reward persists into campaign")
	await click("带回店内")
	h.qa_check(h.page=="room" and h.started,"Return to same campaign")
	h.qa_check(not h.audio.record_player.playing,"No loop leaks into store")

func run_campaign(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.5).timeout
	h.qa_check(h.page=="title","Four-second splash finishes")
	h.qa_check(not h.audio.ambience.playing and h.audio.ambience.stream==null,"No automatic ambience")
	await shot("00-menu")
	await click("开始游戏")
	if h.page=="new_confirm": await click("开始新的雨夜")
	if "--silent" in OS.get_cmdline_user_args():
		await click("设置"); await click("静音模式"); await click("返回")
	h.qa_check(h.page=="room","Campaign entry")
	await click("无名包裹"); await click("拆开包裹"); await shot("parcel"); await click("返回")
	await solve(0,"柜台木板")
	await click("档案角")
	await solve(1,"旧地板")
	await click("设置"); await click("保存并返回标题"); await click("继续游戏")
	h.qa_check(h.location=="archive" and h.state.has("puzzle_1"),"Midgame save and room restoration")
	await click("修复工作台")
	await solve(2,"圆片锁扣")
	await click("柜台"); await click("柜台委托")
	await click("先调整转速")
	h.qa_check(not h.state.has("needle_box"),"Wrong deduction is recoverable")
	await click("检查并更换唱针"); await click("回到工作台")
	await click("唱针盒"); await shot("needles"); await click("返回")
	await click("封套残页"); await click("返回唱机")
	await click("33⅓ 转"); await click("细针")
	await shot("repair")
	await click("落下唱针 / 暂停")
	await h.get_tree().create_timer(6.25).timeout
	await click("记录片段")
	h.qa_check(h.state.has("a_repaired"),"First record requires first three mechanisms")
	await click("返回"); await click("档案角"); await click("音乐盒")
	await shot("musicbox-first")
	await click("停在同一个地方"); await click("返回")
	await click("收店"); await click("次日开店")
	await click("柜台委托")
	h.qa_check(h.state.has("customer_returned"),"Next-day customer is an optional changed story scene")
	await shot("customer-day2"); await click("返回")
	await click("修复工作台"); await click("唱机"); await click("02，雨中的敲击")
	await click("环境声"); await click("落下唱针 / 暂停")
	await h.get_tree().create_timer(6.25).timeout
	h.qa_check(h.commit_button.disabled,"Environment observation is recorded automatically")
	h.qa_check(h.state.has("knock_found"),"Second record")
	await click("两盘比较"); await click("后移一拍"); await click("落下唱针 / 暂停")
	await h.get_tree().create_timer(6.25).timeout
	h.qa_check(h.commit_button.disabled,"Alignment observation is recorded automatically")
	h.qa_check(h.state.has("aligned"),"Aligned evidence")
	await click("返回"); await click("档案角")
	await solve(3,"旧抽屉")
	await click("旧照片"); await shot("photo"); await click("放进证据册比较")
	for id in ["musicbox","photo"]:
		for child in h.overlay.get_children():
			if child is Button and child.get_meta("evidence_id","")==id:
				await h.click_target(child)
				break
	h.qa_check("photo" in h.selected and "musicbox" in h.selected,"Photo/box association")
	await shot("journal")
	await click("尝试关联")
	h.qa_check(h.page=="memory_lead" and not h.state.can_remember(),"Memory cannot bypass final two mechanisms")
	await click("回到档案角")
	await click("账本")
	await click("后室架签" if "--silent" in OS.get_cmdline_user_args() else "寄存单")
	await shot("ledger"); await click("返回")
	await solve(4,"后室声控门")
	await shot("archive")
	await solve(5,"后室升降机")
	h.qa_check(not h.state.can_remember(),"All six mechanisms still require installing the core")
	await click("旧照片"); await click("沿着旋律想起")
	h.qa_check(h.page=="musicbox" and not h.state.can_remember(),"Photo leads to uninstalled musicbox")
	await shot("musicbox-before")
	await click("装回旧机芯")
	await h.get_tree().create_timer(1.4).timeout
	h.qa_check(h.state.can_remember(),"Physical installation enables memory")
	await shot("musicbox-restored")
	await click("转动发条")
	h.qa_check(h.page=="memory" and not h.audio.record_player.playing,"Memory is silent")
	await shot("memory")
	h.qa_check(h.find_button(h.overlay,"回到雨夜").disabled,"Unobserved memory cannot be skipped to an ending")
	await click("查看琴凳")
	await click("返回"); await click("设置"); await click("保存并返回标题"); await click("继续游戏")
	h.qa_check(h.page=="memory" and h.state.has("memory_stool") and not h.state.has("memory_keys"),"Partial recollection resumes without losing its observations")
	await click("查看琴键"); await click("查看那只手")
	await shot("memory-complete")
	await click("回到雨夜")
	h.qa_check(h.page=="archive_record" and not h.state.finished,"Recollection still requires a deliberate archive action")
	await click("先记作「空拍」")
	await click("重新写这张便笺"); await click("写下「等一等」")
	await click("返回"); await click("设置"); await click("保存并返回标题"); await click("继续游戏")
	h.qa_check(h.page=="archive_record" and h.state.record_name()=="等一等" and not h.state.finished,"Chosen note survives leaving and resuming before filing")
	await shot("record-note")
	await click("把唱片放回封套")
	await h.get_tree().create_timer(1.2).timeout
	h.qa_check(h.state.finished and h.page=="ending","Campaign completed")
	if "--silent" in OS.get_cmdline_user_args():
		h.qa_check(h.state.muted and h.audio.muted and AudioServer.is_bus_mute(0),"Silent mode remains enabled through every mechanism and the ending")
	await shot("ending")
	await click("翻到第三张封套"); await click("翻开最后一折")
	h.qa_check(h.state.has("third_note") and h.page=="next_record" and not h.audio.record_player.playing,"Next sleeve is an optional silent chapter hook")
	await shot("third-note"); await click("回到第一张唱片")
	var restored=h.StateModel.new()
	h.qa_check(restored.load_game(h.state.save_path) and restored.finished and restored.all_puzzles_complete(),"Completed campaign save")
	await click("保存并返回标题")
	await click("开始游戏"); await click("返回")
	h.qa_check(h.page=="title" and not h.started,"Cancel new game preserves save")
	await click("继续游戏")
	h.qa_check(h.state.finished,"Continue ending")
	h.audio.shutdown()
	print("CAMPAIGN_QA_OK: six mechanisms, changing customer, evidence, optional ledger, three memory details, named archival, next sleeve and resume")
	h.get_tree().quit()

func run_ui(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(.55).timeout
	h.qa_check(h.page=="splash","Startup starts with branding")
	await shot("splash-quastars")
	await h.get_tree().create_timer(1.7).timeout
	await shot("splash-title")
	await h.get_tree().create_timer(1.95).timeout
	h.qa_check(h.page=="title","Startup finishes after four seconds")
	await shot("menu")
	h.qa_check(not h.audio.ambience.playing and not h.audio.record_player.playing,"Title has no BGM")
	h.qa_check(h.find_button(h.root,"进入声学工坊")==null,"No separate puzzle entry")
	# Deliver this synthetic drag without yielding to unrelated desktop mouse moves.
	# The normal pointer helper yields between events, which can change ring selection.
	var start=h.root.get_global_transform()*Vector2(1190,382)
	var end=h.root.get_global_transform()*Vector2(1110,551)
	var move=InputEventMouseMotion.new(); move.position=start
	h.get_viewport().push_input(move,true)
	var press=InputEventMouseButton.new(); press.position=start
	press.button_index=MOUSE_BUTTON_LEFT; press.pressed=true
	h.get_viewport().push_input(press,true)
	move=InputEventMouseMotion.new(); move.position=end; move.relative=end-start
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	h.get_viewport().push_input(move,true)
	press=press.duplicate(); press.position=end; press.pressed=false
	h.get_viewport().push_input(press,true)
	h.qa_check(h.menu.selection==1,"Vinyl drag changes selection")
	var wheel=InputEventMouseButton.new()
	wheel.position=h.root.get_global_transform()*Vector2(1190,382); wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN; wheel.pressed=true
	h.get_viewport().push_input(wheel,true)
	await h.get_tree().process_frame
	h.qa_check(h.menu.selection==2,"Vinyl wheel changes selection")
	var enter=InputEventKey.new(); enter.keycode=KEY_ENTER; enter.pressed=true
	h.get_viewport().push_input(enter,true)
	await h.get_tree().process_frame
	h.qa_check(h.page=="settings","Enter activates selected option")
	await shot("options")
	await choose_resolution(Vector2i(960,540))
	await h.get_tree().create_timer(.3).timeout
	print("WINDOW_ACTUAL: ",h.get_window().size," preference ",h.preferences.resolution," usable ",DisplayServer.screen_get_usable_rect())
	h.qa_check(h.get_window().size==Vector2i(960,540),"Actual window resolution changes")
	await shot("options-960")
	await click("全屏")
	await h.get_tree().create_timer(.3).timeout
	h.qa_check(h.get_window().mode==Window.MODE_FULLSCREEN,"Fullscreen works")
	await click("窗口"); await choose_resolution(Vector2i(1280,720))
	await click("减少动态")
	await click("自定义指针")
	var restored=h.Preferences.new(); restored.path=h.preferences.path; restored.load_settings()
	h.qa_check(restored.resolution==1 and not restored.fullscreen and restored.reduced_motion and not restored.custom_cursor,"Preferences persist")
	h.qa_check(not h.game_cursor.visible,"Native cursor option disables custom cursor")
	await click("减少动态"); await click("自定义指针")
	await click("返回主界面")
	await shot("menu-final")
	h.audio.shutdown()
	print("UI_QA_OK: two logos, vinyl drag/wheel/keyboard, resolution, fullscreen, saved preferences, no BGM")
	h.get_tree().quit()

func choose_resolution(value: Vector2i) -> void:
	await click("选择分辨率")
	var target=h.find_button(h.display_settings.dropdown,"%d×%d" % [value.x,value.y])
	h.qa_check(target!=null,"Resolution exists in dropdown")
	await h.get_tree().create_timer(.15).timeout
	h.display_settings.popup_scroll.ensure_control_visible(target)
	await h.get_tree().create_timer(.2).timeout
	await h.click_target(target)

func pointer(point: Vector2, pressed: bool) -> void:
	var move=InputEventMouseMotion.new(); move.position=h.root.get_global_transform()*point
	h.get_viewport().push_input(move,true)
	await h.get_tree().create_timer(.1).timeout
	var event=InputEventMouseButton.new(); event.position=move.position; event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
	h.get_viewport().push_input(event,true)
	await h.get_tree().process_frame
