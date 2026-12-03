extends RefCounted

func run(owner: Control) -> void:
	await owner.get_tree().create_timer(4.8).timeout
	var qa=preload("res://scripts/rain_qa.gd").new(); qa.host=owner
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			qa.captures=arg.trim_prefix("--capture="); DirAccess.make_dir_recursive_absolute(qa.captures)
	owner.rain=preload("res://scripts/rain_chapter.gd").new(owner); qa.chapter=owner.rain
	owner.rain_active=true; owner.started=true
	owner.preferences.rewind_learned=true
	qa.chapter.model.path="user://door_qa_chapter.json"
	qa.chapter.model.flags={"filed":true,"tag":true,"returned":true,"intro_seen":true}
	qa.chapter.show("door")
	qa.check(qa.chapter.view=="room","Later chapter stays locked before the mother box is sent")
	var overload=qa.chapter.model.overload
	overload.stage="waiting"; overload.knot=3; overload.photo_seen=true
	overload.rings=[0,2,5]; overload.needle_taken=true; overload.taps=3
	overload.routes=[0,1,1,1,1,1]; overload.pressed_beats=3; overload.seal_step=4
	qa.check(preload("res://scripts/overload_state.gd").valid(overload.data()),"Completed mother-box state is valid")
	qa.chapter.show("door"); await qa.shot("01-return")
	for i in range(4): await qa.click("继续")
	qa.check(qa.chapter.model.door.stage=="order","Narrative bridge leads into memory ordering")
	await qa.shot("02-order")
	for step in [["01  雨夜走进唱片行","02  走廊里的孩子"],["02  雨夜走进唱片行","04  唱片行角落的少年"],["03  过载后回到门前","06  把唱片放在门口"]]:
		await qa.click(step[0]); await qa.click(step[1])
	qa.check(qa.chapter.model.door.ordered(),"Three real swap pairs rebuild the life order")
	qa.check(qa.chapter.rewind.move(qa.chapter,false),"Ordering supports undo")
	qa.check(not qa.chapter.model.door.ordered(),"Undo restores a prior sequence")
	qa.check(qa.chapter.rewind.move(qa.chapter,true),"Ordering supports redo")
	qa.check(qa.chapter.model.door.ordered(),"Redo restores solved sequence")
	await qa.click("检查顺序"); await qa.shot("03-spacing")
	qa.check(qa.chapter.model.door.stage=="spacing","Spacing puzzle remains active until all five gaps match")
	for spec in [[1,1],[3,2],[4,1]]:
		for n in range(spec[1]): await qa.point(Vector2(103+spec[0]*221+89,430))
	qa.check(qa.chapter.model.door.spaced(),"Five gaps follow the visible mother-disc marks")
	await qa.click("试着播放"); await qa.shot("04-focus")
	for name in ["○  走廊里的孩子","○  雨夜走进唱片行","○  过载后回到门前"]: await qa.click(name)
	qa.check(qa.chapter.model.door.focus.count(true)==3,"Player chooses foreground memories without erasing the others")
	await qa.click("放回黑唱针"); await qa.shot("05-recognition")
	qa.check(qa.chapter.model.door.stage=="parcel","Memory selection reaches the parcel resolution")
	for title in ["查看寄存单","查看包裹里的旧物","查看修复台的记录"]: await qa.click(title)
	await qa.click("我就是小满")
	qa.check(qa.chapter.model.has("parcel_origin"),"The initial parcel has an explicit recorded source")
	for i in range(6): await qa.click("继续")
	await qa.click("开始操作"); await qa.shot("06-door")
	var handle=owner.find_button(owner.root,"按住门把")
	qa.check(handle!=null,"Door has a real hold target")
	if handle!=null:
		var at=owner.root.get_global_transform_with_canvas().affine_inverse()*handle.get_global_transform_with_canvas()*(handle.size*.5)
		await hold(qa,at,1.7)
	qa.check(qa.chapter.model.door.stage=="outside","Holding the handle opens the door")
	qa.chapter.door_screen.ring_exit_bell()
	qa.check(qa.chapter.door_screen.exit_bell.playing,"Door bell starts once after crossing the threshold")
	qa.chapter.door_screen._notification(Control.NOTIFICATION_APPLICATION_PAUSED)
	qa.check(qa.chapter.door_screen.exit_bell.stream_paused,"Backgrounding pauses the door bell")
	qa.chapter.door_screen._notification(Control.NOTIFICATION_APPLICATION_RESUMED)
	qa.check(not qa.chapter.door_screen.exit_bell.stream_paused,"Resuming continues the door bell")
	await qa.shot("07-outside")
	while qa.chapter.model.door.stage=="outside": await qa.click("下一句")
	qa.check(qa.chapter.model.door.stage=="end" and qa.chapter.model.has("door_opened") and qa.chapter.model.has("story_complete"),"Final memory and door ending are saved")
	await qa.shot("08-ending")
	var loaded=preload("res://scripts/rain_state.gd").new(); loaded.path=qa.chapter.model.path
	qa.check(loaded.load_save() and loaded.door.stage=="end","Current save round-trips the new chapter")
	var old_save=JSON.parse_string(FileAccess.get_file_as_string(loaded.path))
	old_save.erase("door")
	qa.check(loaded.valid(old_save),"Earlier saves without the new chapter remain valid")
	var old=qa.chapter.model.door.data(); old.clear()
	qa.check(not preload("res://scripts/door_state.gd").valid(old),"Invalid new chapter state is rejected")
	print("DOOR_INPUT_OK: ",qa.checks," checks")
	qa.chapter.stop(); owner.audio.shutdown(); owner.music.shutdown()
	var tree=owner.get_tree(); owner.rain=null; tree.current_scene=null; owner.queue_free()
	tree.quit()

func hold(qa: RefCounted, local: Vector2, duration: float) -> void:
	await qa.host.await_idle()
	var at=qa.host.root.get_global_transform_with_canvas()*local
	var motion=InputEventMouseMotion.new(); motion.position=at; qa.inject(motion)
	var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.position=at; down.pressed=true; qa.inject(down)
	await qa.host.get_tree().create_timer(duration).timeout
	var up=InputEventMouseButton.new(); up.button_index=MOUSE_BUTTON_LEFT; up.position=at; up.pressed=false; qa.inject(up)
	await qa.host.get_tree().process_frame
