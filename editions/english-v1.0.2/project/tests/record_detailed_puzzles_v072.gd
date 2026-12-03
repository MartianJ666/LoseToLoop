extends "res://tests/record_store_gameplay.gd"
# All puzzle progression below comes from normal game controls and mouse events.

func move(p: Vector2, seconds: float=.65, held: bool=false) -> void:
	var from=cursor
	var frames=maxi(1,roundi(seconds*60))
	for i in range(1,frames+1):
		var f=float(i)/frames
		cursor=from.lerp(p,f*f*(3-2*f))
		var event=InputEventMouseMotion.new()
		event.position=h.root.get_global_transform_with_canvas()*cursor
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
		h.get_viewport().push_input(event,true)
		await process_frame

func press(down: bool) -> void:
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT; event.pressed=down
	event.position=h.root.get_global_transform_with_canvas()*cursor
	h.get_viewport().push_input(event,true)
	await process_frame

func button_point(control: Button, hold: float=.4) -> void:
	var local=control.center_point() if control.has_method("center_point") else control.size*.5
	var position=h.root.get_global_transform_with_canvas().affine_inverse()*control.get_global_transform_with_canvas()*local
	await point(position,hold)

func skip_lesson() -> void:
	await h.await_idle()
	if is_instance_valid(chapter.tutorial) and chapter.tutorial.active:
		await rest(7.0)
		await button_point(chapter.tutorial.close,2.0)

func finish_audio() -> void:
	await rest(h.audio.record_player.stream.get_length()+.3)
	await h.await_idle()

func run() -> void:
	out="E:/LoseToLoop/store_assets/v0.7.2/puzzle-walkthroughs-1080p60/source/"
	DirAccess.make_dir_recursive_absolute(out)
	var preferences=preload("res://scripts/preferences.gd").new()
	preferences.fullscreen=false; preferences.vsync=false
	preferences.set_resolution(Vector2i(1920,1080)); preferences.volume=.8
	preferences.save_settings()
	h=preload("res://scenes/main.tscn").instantiate()
	root.add_child(h); current_scene=h
	await rest(5.0)
	if not h.rain_active: h.new_game()
	chapter=h.rain
	require(chapter.view=="intro","Fresh isolated capture must start from the opening")
	mark("opening_start")
	await until(func(): return chapter.view=="room",55,"Opening must reach the counter")
	await rest(1.4); await h.await_idle()
	await rest(4)
	mark("SEGMENT:01-湿纸包裹")
	await click("拿起湿纸包裹")
	await skip_lesson()
	await drag(Vector2(642,357),Vector2(746,357))
	await drag(Vector2(610,343),Vector2(610,450))
	await drag(Vector2(500,244),Vector2(500,136))
	require(chapter.model.has("parcel"),"Actual parcel gestures must open the package")
	mark("parcel_complete")
	await rest(4)
	mark("SEGMENT:02-照片线索调查")
	await click("旧照片")
	await skip_lesson()
	for caption in ["查看扶门的手","查看布带","查看门槛"]: await click(caption,1.8)
	await click("翻到背面",3)
	await click("返回")
	await rest(4)
	mark("SEGMENT:03-旋律木盒")
	await click("第一张唱片")
	await skip_lesson()
	await click("播放第一张",.1); await finish_audio()
	await click("回到木盒")
	await skip_lesson()
	mark("box_start")
	await click("重听第一张",.1); await finish_audio()
	await click("上一步回顾",5)
	await click("回到当前",2)
	await click("下一面",.35)
	await point(Vector2(450,392),.5)
	await click("撤销",.65)
	await click("重做",.65)
	await click("重新敲一遍",.4)
	await click("试开底扣",3.5)
	mark("旋律木盒：未输入完整时的验证反馈")
	for note in chapter.model.MELODY:
		var caption=["Do","Re","Mi","Sol","La","Do↑"][note]
		if chapter.face!=note: await click(caption,.3)
		await point(Vector2(450,392),.6)
	await rest(1.4)
	await click("试开底扣",2.0)
	require(chapter.model.has("box"),"Actual phrase and latch must unlock the box")
	mark("box_end")
	await rest(4)
	mark("SEGMENT:04-旧柜钥匙与书架连线")
	await click("拿钥匙去旧柜")
	await skip_lesson()
	await click("用钥匙打开")
	await click("带谱纸看书架")
	await skip_lesson()
	mark("books_start")
	await rest(1.0)
	for i in range(5):
		var j=chapter.model.books.find(chapter.model.BOOK_ORDER[i])
		if j!=i: await drag(Vector2(532+i*114,391),Vector2(532+j*114,391))
	for i in [1,4]:
		await point(Vector2(532+i*114,391))
		await click("把选中的书翻面",.65)
	require(chapter.model.has("shelf"),"Book gestures and flips must connect the shelf")
	await rest(1.4); mark("books_end")
	await rest(4)
	mark("SEGMENT:05-清除唱片旧胶")
	await click("拉开背板")
	await skip_lesson()
	mark("repair_start")
	await click("拿起清理工具")
	for i in range(6):
		var direction=Vector2.from_angle(preload("res://scripts/rain_geometry.gd").seam_angle(i))
		await drag(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
	require(chapter.model.has("loosened"),"Actual cleaning must remove all six glue seams")
	mark("SEGMENT:06-唱片碎片拼合")
	await skip_lesson()
	mark("assembly_start")
	for i in range(6):
		var angle=i*TAU/6-PI/2+PI/6+chapter.model.rotations[i]*TAU/3
		await point(chapter.tray_center(i)+Vector2.from_angle(angle)*40,.2)
		while chapter.model.rotations[i]!=0: await click("旋转碎片",.25)
		var direction=Vector2.from_angle(i*TAU/6-PI/2+PI/6)
		await drag(chapter.tray_center(i)+direction*40,Vector2(420,389)+direction*110)
	await click("轻推唱片试转",1.8)
	require(chapter.model.has("repaired"),"Physical placement and trial must repair the record")
	mark("repair_end")
	await rest(4)
	mark("SEGMENT:07-双侧录音同步")
	await click("放到唱机上")
	await skip_lesson()
	mark("sync_start")
	await click("只听深色侧",.1); await finish_audio()
	await click("只听浅色侧",.1); await finish_audio()
	await click("合起来试听",.1); await finish_audio()
	mark("录音同步：调整前合听")
	await drag(Vector2(508,506),Vector2(508+232*.65,506))
	await click("浅色起点，1",.6)
	await click("浅色起点，2",.6)
	await click("合起来试听",.1); await finish_audio()
	require(chapter.model.has("joined"),"Real listening and lever adjustments must align the recordings")
	await rest(1.6); mark("sync_end")
	await rest(4)
	mark("SEGMENT:08-脚步路径辨认")
	await click("沿着脚步进入回忆",1.8)
	await skip_lesson()
	mark("footsteps_start")
	await click("重听那段脚步",.1); await finish_audio()
	for target in chapter.model.ROUTE:
		var i=chapter.route_choices().find(target)
		await click(["试踏草地","试踏木板","试踏门槛"][i],1.0)
		await click("迈出这一步",1.0)
	require(chapter.model.has("door"),"Footstep recognition must reach the door")
	await rest(4)
	mark("SEGMENT:09-门前人物互动")
	mark("door_start")
	await skip_lesson()
	await click("看那只手",2.2)
	await click("试着靠近",2.2)
	await click("退后半步",2.2)
	await click("伸手扶门",2.2)
	await click("走进门里",2.2)
	require(chapter.model.has("memory_exchange"),"Door encounter must respond to cooperation")
	await rest(4)
	mark("SEGMENT:10-风铃与布带")
	await click("回到店里",1.8)
	await click("查看风铃",1.8)
	await skip_lesson()
	await click("解开布带",2.2)
	await rest(4)
	mark("SEGMENT:11-录音联想与照片配对")
	await click("带回柜台",2)
	await skip_lesson()
	require(chapter.view=="climax","Filing must enter the actual memory puzzle")
	mark("recording_photos_start")
	var titles=preload("res://scripts/climax_state.gd").TITLES
	for id in range(5):
		await click("试听 %02d" % (id+1),.1)
		await rest(chapter.climax_screen.audio.audition.stream.get_length()+.3)
		await click("联想 %02d" % (id+1),1.6)
		if id==0:
			await click("再听一遍",.1)
			await rest(chapter.climax_screen.audio.audition.stream.get_length()+1)
		await click(titles[id],2.5)
	for i in range(3):
		await click(titles[[2,0,4][i]],.1)
		await rest(chapter.climax_screen.audio.audition.stream.get_length()+.6)
		# The upper title plays the named recording; its lower selector chooses it.
		await point(Vector2(78+[2,0,4][i]*227+102,569),.5)
		await point(Vector2(115+i*357+157,362),1.4)
	await rest(4)
	mark("SEGMENT:12-三轨敲击声对齐")
	await click("接好这三段",1.8)
	require(chapter.model.climax.stage=="align","Three recordings must match their photos")
	mark("three_tracks_start")
	await click("听三段敲击",4.5)
	for i in range(2): await point(Vector2(990,353),.7)
	await click("听三段敲击",5)
	mark("三轨敲击：调整第二轨后的试听")
	for i in range(3): await point(Vector2(1127,474),.7)
	require(chapter.model.climax.shifts==[0,6,3],"All three transient timings must match")
	await click("听三段敲击",4.5)
	await rest(4)
	mark("SEGMENT:13-首次过载心跳与记忆留存")
	await click("放下唱针，合听",.5)
	mark("first_overload_performance")
	await until(func(): return chapter.model.climax.stage=="heartbeat",40,"First overload must reach heartbeat")
	mark("first_heartbeat")
	for i in range(3): await point(Vector2(640,380),1.1)
	await until(func(): return chapter.model.climax.stage=="choose",15,"Films must finish developing")
	await rest(3)
	await point(Vector2(628,550),2)
	require(chapter.model.has("climax_done"),"A memory must be kept")
	await click("带着它收好唱片",2)
	await skip_lesson()
	await click("把唱片收进封套",3)
	require(chapter.model.has("filed"),"First chapter must be filed through its real control")
	mark("first_chapter_complete")
	await skip_lesson()
	await click("翻看取件签背面",3)
	await rest(4)
	mark("SEGMENT:14-午后包裹与照片压痕")
	await click("午后的新包裹",3)
	mark("mother_box_start")
	for i in range(3):
		await rest(3)
		await click("拆开包裹" if i==2 else "继续",.5)
	await lesson_overload()
	await drag(Vector2(680,314),Vector2(782,314))
	await drag(Vector2(548,441),Vector2(548,542))
	await drag(Vector2(403,344),Vector2(301,344))
	require(chapter.model.overload.stage=="contents","Oilpaper knot must open physically")
	await click("翻看照片背面",5)
	await rest(4)
	mark("SEGMENT:15-铜环解锁与唱针安装")
	await click("查看母盒",1)
	await lesson_overload()
	mark("copper_rings_start")
	await click("翻看压痕",4)
	await click("收起照片",1)
	for i in range(3):
		for j in range([3,4,4][i]): await point(Vector2(217,239+i*99),.55)
	require(chapter.model.overload.rings==[0,2,5],"The three copper ring channels must connect")
	await click("试开盒扣",2)
	await drag(Vector2(324,329),Vector2(982,338))
	require(chapter.model.overload.stage=="lake","The needle must actually be carried into the mount")
	await rest(3)
	await rest(4)
	mark("SEGMENT:16-再次过载与心跳回忆")
	await click("放下唱针",3)
	for i in range(5):
		await rest(3)
		await click("继续",.5)
	mark("second_overload_performance")
	await until(func(): return chapter.model.overload.stage=="threshold",40,"Later overload must reach a choice")
	await rest(4)
	await click("拔出唱针",4)
	await click("回到转盘前",2)
	await click("让唱片继续转",1.5)
	mark("second_heartbeat")
	for i in range(3): await point(Vector2(640,380),1.1)
	mark("SEGMENT:17-六段记忆导线分配")
	await until(func(): return chapter.model.overload.stage=="routing",12,"Six memory films must reach routing")
	await lesson_overload()
	mark("memory_routing_start")
	await rest(5)
	await click("试听刻录",5)
	var nodes=preload("res://scripts/ui/overload_chapter.gd").NODES
	for i in range(1,6):
		await point(nodes[i],2.5)
		if i==2:
			await click("撤销",2.5)
			await click("重做",2.5)
			await click("试听刻录",5)
	await click("试听刻录",5)
	require(chapter.model.overload.routes==[0,1,1,1,1,1],"Six memories must balance across both inner grooves")
	await rest(4)
	mark("SEGMENT:18-长按刻录与母盒封装")
	await click("开始重新刻录",1)
	await lesson_overload()
	mark("engraving_start")
	await h.await_idle()
	await move(Vector2(264,345)); await press(true)
	await rest(1.3); await press(false)
	mark("刻录：松手暂停并保留进度")
	await rest(3)
	await press(true); await rest(3.4); await press(false)
	await h.await_idle(); await rest(2)
	require(chapter.model.overload.stage=="seal","Three real held pulses must engrave the record")
	for caption in ["写下标题：过载","放入唱片","合上铜盖","系好麻绳"]: await click(caption,2.2)
	require(chapter.model.overload.stage=="waiting" and chapter.model.has("overload_recorded") and chapter.model.has("filed"),"Both mainline chapters must reach the shipped story endpoint")
	mark("all_puzzles_complete")
	await rest(7)
	mark("SEGMENTS_END")
	mark("capture_end")
	print("DETAILED_PUZZLES_OK: real mouse inputs, fresh isolated save, all shipped mainline puzzles, native 1080p60, original sound, no edits")
	chapter.persist(); h.audio.shutdown(); chapter.stop()
	h.queue_free(); await process_frame
	quit()

func lesson_overload() -> void:
	await h.await_idle()
	if chapter.overload_screen.lesson_open:
		await rest(8)
		await click("开始操作",2)

func until(predicate: Callable, seconds: float, description: String) -> void:
	var elapsed=0.0
	while not predicate.call() and elapsed<seconds:
		await rest(.25)
		elapsed+=.25
	require(predicate.call(),description)

func mark(label: String) -> void:
	var t=Engine.get_process_frames()/60.0
	marks.append({"label":label,"seconds":t})
	print("FOOTAGE: ",label," @ ",t)
	var file=FileAccess.open(out+"capture-timeline.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(marks,"  "))

func point(p: Vector2, hold: float=1.5) -> void:
	await h.await_idle()
	await move(p)
	await rest(.3)
	await press(true); await rest(.12); await press(false)
	await h.await_idle(); await rest(maxf(1.5,hold))

func drag(a: Vector2, b: Vector2) -> void:
	await h.await_idle(); await move(a); await rest(.7)
	await press(true); await rest(.35)
	await move(b,1.6,true); await press(false)
	await h.await_idle(); await rest(2.2)

func click(label: String, hold: float=1.5) -> void:
	await h.await_idle()
	var b=h.find_button(h.root,label)
	if b==null:
		push_error("Missing gameplay control: "+label); quit(1); return
	require(not b.disabled,"Control must be enabled: "+label)
	var local=b.center_point() if b.has_method("center_point") else b.size*.5
	var p=h.root.get_global_transform_with_canvas().affine_inverse()*b.get_global_transform_with_canvas()*local
	await move(p); await rest(.3)
	mark("操作："+label)
	await press(true); await rest(.12); await press(false)
	await h.await_idle(); await rest(maxf(1.5,hold))
