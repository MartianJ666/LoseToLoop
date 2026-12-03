extends RefCounted
const T=preload("res://scripts/overload_state.gd")

func run(owner: Control) -> void:
	await owner.get_tree().create_timer(4.8).timeout
	var qa=preload("res://scripts/rain_qa.gd").new(); qa.host=owner
	qa.touch="--touch" in OS.get_cmdline_user_args()
	Input.use_accumulated_input=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): qa.captures=arg.trim_prefix("--capture="); DirAccess.make_dir_recursive_absolute(qa.captures)
	owner.rain=preload("res://scripts/rain_chapter.gd").new(owner); qa.chapter=owner.rain
	owner.rain_active=true; owner.started=true
	owner.preferences.rewind_learned=true
	qa.chapter.model.path="user://overload_qa_chapter.json"
	qa.chapter.model.flags={"tag":true,"returned":true,"intro_seen":true,"lifted":true,"parcel":true}
	if qa.touch:
		owner.preferences.mobile_override=true; owner.preferences.safe_margin=100
		owner.preferences.fullscreen=false; owner.preferences.set_resolution(Vector2i(1440,1080)); owner.preferences.apply(owner.get_window()); owner.fit()
	if "--silent" in OS.get_cmdline_user_args(): owner.audio.set_mute(true)
	qa.chapter.show("overload")
	qa.check(qa.chapter.view=="room","Later chapter is locked before first archive")
	qa.chapter.model.flags["filed"]=true; qa.chapter.show("ending")
	await qa.shot("overload-00-entry")
	await qa.click("翻看取件签背面")
	await qa.click("午后的新包裹")
	qa.check(qa.chapter.view=="overload","Actual archive button enters later mainline")
	await qa.shot("overload-01-afternoon")
	for i in range(3):
		await owner.get_tree().create_timer(.7).timeout
		await qa.click("拆开包裹" if i==2 else "继续")
	await qa.point(Vector2(403,344),Vector2(303,344))
	qa.check(qa.chapter.model.overload.knot==0,"Buried rope end cannot bypass knot dependency")
	await qa.point(Vector2(680,314),Vector2(707,314))
	qa.check(qa.chapter.model.overload.knot==0,"Short pull has no accidental completion")
	await qa.shot("overload-02-knot")
	qa.check(qa.chapter.overload_screen.hint_label.position.x>850,"Interaction feedback stays in upper-right guidance area")
	for drag in [[Vector2(680,314),Vector2(782,314)],[Vector2(548,441),Vector2(548,542)],[Vector2(403,344),Vector2(301,344)]]:
		await qa.point(drag[0],drag[1])
	qa.check(qa.chapter.model.overload.stage=="contents","Three directed real drags open oilpaper")
	await qa.click("查看母盒")
	qa.check(qa.chapter.model.overload.stage=="contents","Photo inspection is mandatory evidence")
	await qa.click("翻看照片背面"); await qa.shot("overload-03-photo")
	await qa.click("查看母盒"); await qa.click("开始操作")
	await qa.click("试开盒扣")
	qa.check(qa.chapter.model.overload.stage=="rings","Incomplete groove path keeps mother box locked")
	await qa.point(Vector2(608,172),Vector2(782,346))
	qa.check(qa.chapter.model.overload.rings[0]!=3,"Real angular ring drag changes an orientation")
	while qa.chapter.model.overload.rings[0]!=3: await qa.point(Vector2(293,239))
	for i in range(3):
		for step in range([3,4,4][i]): await qa.point(Vector2(217,239+i*99))
	qa.check(qa.chapter.model.overload.rings==[0,2,5],"Ring controls produce continuous three-ring path")
	await qa.shot("overload-04-copper")
	qa.check(qa.chapter.overload_screen.connected_rings()==3,"Copper feedback reflects all three real connections")
	await qa.click("翻看压痕")
	qa.check(qa.chapter.overload_screen.note_open and not qa.chapter.overload_screen.hint_label.visible,"Photo reference opens without overlaying feedback text")
	await qa.shot("overload-04-reference"); await qa.click("收起照片")
	await qa.click("回到唱片行"); await qa.click("继续，母盒里的记忆")
	qa.check(qa.chapter.model.overload.rings==[0,2,5],"Leaving mother box preserves all ring positions")
	await qa.click("试开盒扣")
	await qa.click("放入唱头卡口")
	qa.check(qa.chapter.model.overload.stage=="needle","Needle cannot mount before pickup")
	await qa.point(Vector2(324,329),Vector2(982,338))
	qa.check(qa.chapter.model.overload.stage=="lake","Needle physically drags into tonearm mount")
	await qa.click("放下唱针")
	for i in range(5):
		await owner.get_tree().create_timer(.7).timeout; await qa.click("继续")
	qa.check(qa.chapter.model.overload.stage=="surge","Identity revelation starts layered overload")
	await owner.get_tree().create_timer(3).timeout; await qa.click("暂停")
	var stamp=qa.chapter.overload_screen.stage_clock
	await owner.get_tree().create_timer(.3).timeout
	qa.check(qa.chapter.overload_screen.stage_clock==stamp,"Pause freezes cinematic time")
	await qa.click("继续")
	await owner.get_tree().create_timer(18).timeout; await qa.shot("overload-05-surge")
	await owner.get_tree().create_timer(8).timeout
	qa.check(qa.chapter.model.overload.stage=="threshold","Overload reaches recoverable choice")
	await qa.click("拔出唱针")
	qa.check(qa.chapter.model.overload.tried_stop and qa.chapter.model.overload.stage=="retreat","Stop choice does not destroy memories or save")
	await qa.click("回到转盘前"); await qa.click("让唱片继续转")
	await qa.point(Vector2(640,380)); await qa.point(Vector2(640,380))
	qa.check(qa.chapter.model.overload.taps==1,"Double tap consumes only one pulse")
	await owner.get_tree().create_timer(.75).timeout; await qa.point(Vector2(640,380))
	await qa.click("回到唱片行"); await qa.click("继续，母盒里的记忆")
	qa.check(qa.chapter.overload_screen.paused and qa.chapter.model.overload.taps==2,"Loaded heartbeat is silent and retains two taps")
	qa.check(not qa.chapter.overload_screen.audio.heart.playing,"Reentry does not autoplay heartbeat")
	await qa.click("继续这段记忆")
	await owner.get_tree().create_timer(.75).timeout; await qa.point(Vector2(640,380))
	await owner.get_tree().create_timer(3).timeout; await qa.shot("overload-06-films")
	await owner.get_tree().create_timer(3.3).timeout; await qa.click("开始操作")
	await qa.click("试听刻录")
	await qa.click("开始重新刻录")
	qa.check(qa.chapter.model.overload.stage=="routing","Looping memories block engraving without resetting switches")
	var undo=owner.find_button(owner.root,"撤销转动")
	qa.check(is_instance_valid(undo) and not undo.get_rect().has_point(Vector2(451,564)),"Undo control does not cover the needle")
	await qa.shot("overload-06-loop")
	await qa.click("01  雨里的孩子")
	qa.check(qa.chapter.overload_screen.inspected==0 and qa.chapter.overload_screen.hint.contains("绕回"),"Selecting a source identifies its actual looping path")
	await qa.shot("overload-06-trace")
	var nodes=preload("res://scripts/ui/overload_chapter.gd").NODES
	var before_edit=qa.chapter.model.overload.routes.duplicate()
	await set_route(qa,1,1,nodes)
	var edited=qa.chapter.model.overload.routes.duplicate()
	qa.check(edited!=before_edit,"Routing selector commits a specific destination")
	await qa.click("撤销转动")
	qa.check(qa.chapter.model.overload.routes==before_edit,"Undo restores one move rather than the whole puzzle")
	await qa.point(nodes[1])
	qa.check(qa.chapter.model.overload.routes==before_edit,"Opening a selector does not mutate routes")
	await qa.click("试听刻录")
	qa.check(not qa.chapter.overload_screen.hint.is_empty(),"Audition supplies visible feedback without revealing a solution")
	for id in [1,2,3,4,5]: await set_route(qa,id,1,nodes)
	await qa.click("试听刻录"); await qa.shot("overload-07-routed")
	var solved=qa.chapter.model.overload.routes.duplicate()
	qa.check(solved==[0,1,1,1,1,1],"Visible route choices form the balanced solution")
	await qa.click("复原刻线")
	qa.check(qa.chapter.model.overload.routes==solved and qa.chapter.overload_screen.reset_pending,"Reset requires confirmation and does not erase first tap")
	await qa.click("确认复原")
	qa.check(qa.chapter.model.overload.routes==[0,0,0,0,0,0],"Confirmed reset preserves six sources")
	await qa.click("撤销转动")
	qa.check(qa.chapter.model.overload.routes==solved,"Reset can be undone to the player's solution")
	await set_route(qa,5,2,nodes); await qa.click("开始重新刻录")
	qa.check(qa.chapter.model.overload.stage=="routing" and qa.chapter.overload_screen.hint.contains("单条内圈承载超过 3 条路线"),"Acyclic but congested six-memory route is rejected with specific feedback")
	await set_route(qa,5,1,nodes)
	await qa.click("开始重新刻录")
	qa.check(qa.chapter.model.overload.stage=="etch","Balanced six-source route unlocks engraving")
	var etch=qa.chapter.overload_screen
	etch.capture_mode=true; etch.paused=false; etch.stage_clock=0
	await qa.point(Vector2(477,345))
	qa.check(qa.chapter.model.overload.pressed_beats==0,"Clicking the disc center cannot engrave")
	etch.stage_clock=0
	await qa.click("光圈到刻痕时，点一下")
	qa.check(qa.chapter.model.overload.pressed_beats==1,"Visible timing control engraves exactly one beat")
	qa.chapter.overload_screen._notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
	qa.check(qa.chapter.overload_screen.paused,"Focus loss pauses sound and cancels active etch gesture")
	await qa.click("继续这段记忆")
	await qa.click("回到唱片行"); await qa.click("继续，母盒里的记忆")
	qa.check(qa.chapter.overload_screen.paused and qa.chapter.model.overload.pressed_beats==1,"Etch reentry preserves completed beat and waits for resume")
	await qa.click("继续这段记忆")
	etch=qa.chapter.overload_screen; etch.capture_mode=true; etch.paused=false
	for _beat in range(2):
		etch.stage_clock=0; etch.clock+=1
		await qa.click("光圈到刻痕时，点一下")
	qa.check(qa.chapter.model.overload.stage=="seal","Three timed pulses finish engraving")
	qa.chapter.overload_screen.capture_mode=false
	await qa.shot("overload-08-new-record")
	for caption in ["写下标题：过载","放入唱片","合上铜盖","系好麻绳"]: await qa.click(caption)
	for _frame in range(20):
		if qa.chapter.model.has("overload_recorded"): break
		await owner.get_tree().process_frame
	qa.check(qa.chapter.model.has("overload_recorded"),"Repacked mother box records unfinished mainline checkpoint")
	await qa.shot("overload-09-waiting")
	var saved=preload("res://scripts/rain_state.gd").new(); saved.path=qa.chapter.model.path
	qa.check(saved.load_save() and saved.overload.stage=="waiting" and saved.overload.routes==[0,1,1,1,1,1],"Real save reload retains all later-chapter decisions")
	qa.check(qa.chapter.model.has("filed"),"First-chapter archive remains intact")
	print("OVERLOAD_INPUT_OK: ",qa.checks," checks, touch=",qa.touch)
	qa.chapter.stop(); owner.audio.shutdown(); owner.music.shutdown()
	var tree=owner.get_tree(); owner.rain=null; tree.current_scene=null; owner.queue_free()
	tree.quit()

func hold(qa: RefCounted, local: Vector2, duration: float) -> void:
	await qa.host.await_idle()
	var at=qa.host.root.get_global_transform_with_canvas()*local
	if qa.touch:
		var down=InputEventScreenTouch.new(); down.index=0; down.position=at; down.pressed=true; qa.inject(down)
	else:
		var motion=InputEventMouseMotion.new(); motion.position=at; qa.inject(motion)
		var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.position=at; down.pressed=true; qa.inject(down)
	await qa.host.get_tree().create_timer(duration).timeout
	if qa.touch:
		var up=InputEventScreenTouch.new(); up.index=0; up.position=at; up.pressed=false; qa.inject(up)
	else:
		var up=InputEventMouseButton.new(); up.button_index=MOUSE_BUTTON_LEFT; up.position=at; up.pressed=false; qa.inject(up)
	await qa.host.get_tree().process_frame

func set_route(qa: RefCounted, id: int, choice: int, nodes: Array) -> void:
	await qa.point(nodes[id])
	var destination=int(T.NEXT[id][choice])
	await qa.click("接到唱针" if destination==6 else "接到%02d" % (destination+1))
