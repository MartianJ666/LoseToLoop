extends "res://tests/record_full_walkthrough_v072.gd"
# Capture-only driver: normal controls/input, isolated fresh save, no puzzle writes.
var current_action="startup"
var failed=false
var action_clock=0.0

func _process(delta: float) -> bool:
	action_clock+=delta
	if h!=null and Engine.get_process_frames()%180==0:
		var status={"frame":Engine.get_process_frames(),"action":current_action,"page":h.page,"viewport":str(h.get_viewport_rect().size)}
		if chapter!=null:
			status["view"]=chapter.view
			if is_instance_valid(chapter.opening): status["opening"]={"paused":chapter.opening.paused,"beat":chapter.opening.beat,"elapsed":chapter.opening.elapsed}
		var report=FileAccess.open(out+"live-status.json",FileAccess.WRITE)
		report.store_string(JSON.stringify(status))
	if action_clock>100 and not failed:
		failed=true
		push_error("Recording watchdog: "+current_action)
		quit(2)
	return false

func click(label: String, hold: float=1.0) -> void:
	current_action=label; action_clock=0
	print("WALK_ACTION ",label," frame=",Engine.get_process_frames())
	await h.await_idle()
	var b=h.find_button(h.root,label)
	if b==null or not b.is_visible_in_tree():
		push_error("Missing recording control: "+label)
		quit(1); return
	var activated=[false]
	b.pressed.connect(func(): activated[0]=true,CONNECT_ONE_SHOT)
	print("WALK_TARGET ",label," rect=",b.get_global_rect()," local=",b.center_point() if b.has_method("center_point") else b.size*.5)
	await button_point(b,hold)
	if not activated[0] and is_instance_valid(b) and b.is_inside_tree() and b.mouse_filter!=Control.MOUSE_FILTER_IGNORE:
		# The first click may dismiss an instructional layer. Repeat a real input.
		await skip_lesson()
		if is_instance_valid(b): await button_point(b,hold)
	# Physical drag layers can consume input before BaseButton.pressed. Progress
	# is checked by real puzzle state at each milestone, not by that GUI signal.

func skip_lesson() -> void:
	await h.await_idle(); await process_frame; await process_frame
	if is_instance_valid(chapter.tutorial) and chapter.tutorial.active:
		await rest(4.0)
		await button_point(chapter.tutorial.close,.6)

func mark(label: String) -> void:
	action_clock=0; current_action=label
	super.mark(label)
	if h!=null:
		await RenderingServer.frame_post_draw
		h.get_viewport().get_texture().get_image().save_png(out+label+".png")

func lesson_overload() -> void:
	await h.await_idle()
	if chapter.overload_screen.lesson_open:
		await rest(5)
		await click("开始操作",1)

func startup() -> void:
	out="E:/LoseToLoop/store_assets/v1.0.2/full-walkthrough-1080p60/source/"
	DirAccess.make_dir_recursive_absolute(out)
	var capture_prefs=preload("res://scripts/preferences.gd").new()
	capture_prefs.set_resolution(Vector2i(1920,1080)); capture_prefs.fullscreen=false; capture_prefs.vsync=false
	capture_prefs.language="zh"; capture_prefs.language_selected=false
	capture_prefs.save_settings()
	h=preload("res://scenes/main.tscn").instantiate()
	root.add_child(h); current_scene=h
	await rest(4.8)
	await click("中文",1.4)
	chapter=h.rain
	require(chapter!=null and chapter.view=="intro","Fresh launch enters the normal first-run story")
	await mark("opening_start")
	var opening_wait=0.0
	while chapter.view=="intro" and opening_wait<65:
		if chapter.opening.paused: await click("继续观看",.6)
		await rest(.5); opening_wait+=.5
	require(chapter.view=="room","Opening reaches playable counter")
	await rest(2)
	if chapter.controls_teaching:
		await rest(3)
		await click("操作与回顾",4)
		await click("知道了",1)
	await skip_lesson()

func hold_control(title: String, seconds: float) -> void:
	var b=h.find_button(h.root,title)
	require(b!=null,"Hold control exists: "+title)
	var p=h.root.get_global_transform_with_canvas().affine_inverse()*b.get_global_transform_with_canvas()*(b.size*.5)
	await h.await_idle(); await move(p); await press(true)
	await rest(seconds); await press(false); await rest(1)

func finish_story() -> void:
	await click("走向店门",3)
	await mark("final_memories_start")
	for i in range(4): await click("继续",5)
	var moments=preload("res://scripts/door_state.gd").MOMENTS
	for i in range(6):
		var j=chapter.model.door.order.find(i)
		if i!=j:
			await click("%02d  %s"%[i+1,moments[chapter.model.door.order[i]]],.8)
			await click("%02d  %s"%[j+1,moments[chapter.model.door.order[j]]],1.5)
	await rest(4); await click("检查顺序",4)
	for spec in [[1,1],[3,2],[4,1]]:
		for n in range(spec[1]): await point(Vector2(103+spec[0]*221+89,432),1)
	await click("试着播放",5)
	for title in ["○  走廊里的孩子","○  雨夜走进唱片行","○  过载后回到门前"]: await click(title,2)
	await click("放回黑唱针",4)
	await mark("parcel_origin")
	for title in ["查看寄存单","查看包裹里的旧物","查看修复台的记录"]: await click(title,7)
	await click("我就是小满",5)
	for i in range(6): await click("继续",5)
	if chapter.door_screen.lesson_open:
		await rest(5); await click("开始操作",1)
	await mark("leaving_shop")
	await hold_control("按住门把",1.8)
	require(chapter.model.door.stage=="outside","Actual held handle opens shop door")
	await until(func(): return chapter.model.has("story_complete"),35,"Ending must complete naturally")
	await mark("story_complete")
	await until(func(): return h.page=="title" and not h.get_meta("credits_active",false),110,"Full first-time credits return to title")
	await rest(8)
	await mark("capture_end")
	print("FULL_V102_WALKTHROUGH_OK: fresh first launch; normal inputs; complete story and credits; no cuts; original sound")
	chapter.persist(); chapter.stop(); h.audio.shutdown(); h.music.shutdown()
	await process_frame
	quit()

func run() -> void:
	await startup()
	await click("拿起湿纸包裹")
	await skip_lesson()
	await drag(Vector2(642,357),Vector2(746,357))
	await drag(Vector2(610,343),Vector2(610,450))
	await drag(Vector2(500,244),Vector2(500,136))
	require(chapter.model.has("parcel"),"Actual parcel gestures must open the package")
	await mark("parcel_complete")
	await click("旧照片")
	await skip_lesson()
	for caption in ["查看扶门的手","查看布带","查看门槛"]: await click(caption,1.8)
	await click("翻到背面",3)
	await click("返回")
	await click("第一张唱片")
	await skip_lesson()
	await click("播放第一张",.1); await finish_audio()
	await click("回到木盒")
	await skip_lesson()
	await mark("box_start")
	await click("下一面",.35)
	await point(Vector2(450,392),.5)
	await click("重新敲一遍",.4)
	for note in chapter.model.MELODY:
		var caption=["Do","Re","Mi","Sol","La","Do↑"][note]
		if chapter.face!=note: await click(caption,.3)
		await point(Vector2(450,392),.6)
	await rest(1.4)
	await click("试开底扣",2.0)
	require(chapter.model.has("box"),"Actual phrase and latch must unlock the box")
	await mark("box_end")
	await click("拿钥匙去旧柜")
	await skip_lesson()
	await click("用钥匙打开")
	await click("带谱纸看书架")
	await skip_lesson()
	await mark("books_start")
	await rest(1.0)
	for i in range(5):
		var j=chapter.model.books.find(chapter.model.BOOK_ORDER[i])
		if j!=i: await drag(Vector2(532+i*114,391),Vector2(532+j*114,391))
	for i in [1,4]:
		await point(Vector2(532+i*114,391))
		await click("把选中的书翻面",.65)
	require(chapter.model.has("shelf"),"Book gestures and flips must connect the shelf")
	await rest(1.4); mark("books_end")
	await click("拉开背板")
	await skip_lesson()
	await mark("repair_start")
	await click("拿起清理工具")
	for i in range(6):
		var direction=Vector2.from_angle(preload("res://scripts/rain_geometry.gd").seam_angle(i))
		await drag(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
	require(chapter.model.has("loosened"),"Actual cleaning must remove all six glue seams")
	await skip_lesson()
	await mark("assembly_start")
	for i in range(6):
		var angle=i*TAU/6-PI/2+PI/6+chapter.model.rotations[i]*TAU/6
		await point(chapter.tray_center(i)+Vector2.from_angle(angle)*40,.2)
		while chapter.model.rotations[i]!=0: await click("旋转碎片",.25)
		var direction=Vector2.from_angle(i*TAU/6-PI/2+PI/6)
		await drag(chapter.tray_center(i)+direction*40,Vector2(420,389)+direction*110)
	await click("轻推唱片试转",1.8)
	require(chapter.model.has("repaired"),"Physical placement and trial must repair the record")
	await mark("repair_end")
	await click("放到唱机上")
	await skip_lesson()
	await mark("sync_start")
	await click("只听深色侧",.1); await finish_audio()
	await click("只听浅色侧",.1); await finish_audio()
	await drag(Vector2(508,506),Vector2(508+232*.65,506))
	await click("起点 +",.8)
	await click("起点 +",.8)
	await click("合起来试听",.1); await finish_audio()
	require(chapter.model.has("joined"),"Real listening and lever adjustments must align the recordings")
	await rest(1.6); mark("sync_end")
	await click("沿着声音想起",2)
	await skip_lesson()
	await mark("footsteps_start")
	await click("重听那段脚步",.1); await finish_audio()
	for target in chapter.model.ROUTE:
		var i=chapter.route_choices().find(target)
		await click(["试踏草地","试踏木板","试踏门槛"][i],1.0)
		await click("迈出这一步",1.0)
	require(chapter.model.has("door"),"Footstep recognition must reach the door")
	await mark("door_start")
	await skip_lesson()
	await click("看那只手",2.2)
	await click("试着靠近",2.2)
	await click("退后半步",2.2)
	await click("伸手扶门",2.2)
	await click("走进门里",2.2)
	require(chapter.model.has("memory_exchange"),"Door encounter must respond to cooperation")
	await click("回到店里",1.8)
	await click("查看风铃",1.8)
	await skip_lesson()
	await click("解开布带",2.2)
	await click("带回柜台",2)
	await skip_lesson()
	require(chapter.view=="climax","Filing must enter the actual memory puzzle")
	await mark("recording_photos_start")
	var titles=preload("res://scripts/climax_state.gd").TITLES
	for id in range(5):
		await click("试听 %02d" % (id+1),.1)
		await rest(chapter.climax_screen.audio.audition.stream.get_length()+.3)
		await click("联想 %02d" % (id+1),2.5)
		await click(titles[id],1.5)
	for i in range(3):
		await click("联想 %02d"%([2,0,4][i]+1),1)
		await point(Vector2(78+i*384+172,284),2)
	await click("接好这三段",1.8)
	require(chapter.model.climax.stage=="align","Three recordings must match their photos")
	await mark("three_tracks_start")
	await click("听三段敲击",4.5)
	for i in range(2): await point(Vector2(972,352),.7)
	for i in range(3): await point(Vector2(1084,473),.7)
	require(chapter.model.climax.shifts==[0,6,3],"All three transient timings must match")
	await click("听三段敲击",4.5)
	await click("放下唱针，合听",.5)
	await mark("first_overload_performance")
	await until(func(): return chapter.model.climax.stage=="heartbeat",40,"First overload must reach heartbeat")
	await mark("first_heartbeat")
	for i in range(3): await point(Vector2(640,380),1.1)
	await until(func(): return chapter.model.climax.stage=="choose",15,"Films must finish developing")
	await rest(3)
	await point(Vector2(628,550),2)
	require(chapter.model.has("climax_done"),"A memory must be kept")
	await click("带着它收好唱片",2)
	await skip_lesson()
	await click("把唱片收进封套",3)
	require(chapter.model.has("filed"),"First chapter must be filed through its real control")
	await mark("first_chapter_complete")
	await skip_lesson()
	await click("翻看取件签背面",3)
	await click("午后的新包裹",3)
	await mark("mother_box_start")
	for i in range(3):
		await rest(3)
		await click("拆开包裹" if i==2 else "继续",.5)
	await lesson_overload()
	await drag(Vector2(680,314),Vector2(782,314))
	await drag(Vector2(548,441),Vector2(548,542))
	await drag(Vector2(403,344),Vector2(301,344))
	require(chapter.model.overload.stage=="contents","Oilpaper knot must open physically")
	await click("翻看照片背面",5)
	await click("查看母盒",1)
	await lesson_overload()
	await mark("copper_rings_start")
	await click("翻看压痕",4)
	await click("收起照片",1)
	for i in range(3):
		for j in range([3,4,4][i]): await point(Vector2(217,239+i*99),.55)
	require(chapter.model.overload.rings==[0,2,5],"The three copper ring channels must connect")
	await click("试开盒扣",2)
	await drag(Vector2(324,329),Vector2(982,338))
	require(chapter.model.overload.stage=="lake","The needle must actually be carried into the mount")
	await rest(3)
	await click("放下唱针",3)
	for i in range(5):
		await rest(3)
		await click("继续",5.0)
	await mark("second_overload_performance")
	await until(func(): return chapter.model.overload.stage=="threshold",40,"Later overload must reach a choice")
	await rest(4)
	await click("拔出唱针",4)
	await click("回到转盘前",2)
	await click("让唱片继续转",1.5)
	await mark("second_heartbeat")
	for i in range(3): await point(Vector2(640,380),1.1)
	await until(func(): return chapter.model.overload.stage=="routing",12,"Six memory films must reach routing")
	await lesson_overload()
	await mark("memory_routing_start")
	await click("试听刻录",5)
	var nodes=preload("res://scripts/ui/overload_chapter.gd").NODES
	for i in range(1,6):
		await point(nodes[i],1)
		var target=int(preload("res://scripts/overload_state.gd").NEXT[i][1])
		await click("接到唱针" if target==6 else "接到%02d"%(target+1),1.5)
	await click("试听刻录",5)
	require(chapter.model.overload.routes==[0,1,1,1,1,1],"Six memories must balance across both inner grooves")
	await click("开始重新刻录",1)
	await lesson_overload()
	await mark("engraving_start")
	await h.await_idle()
	while chapter.model.overload.stage=="etch":
		# Observe the visible ring clock, and hit the same top tick as a player.
		await move(Vector2(1032,370),.25)
		while fposmod(chapter.overload_screen.stage_clock,1.0)>.06: await process_frame
		await press(true); await rest(.08); await press(false)
		await rest(.8)
	await rest(3)
	require(chapter.model.overload.stage=="seal","Three normal timed clicks engrave the record")
	for caption in ["写下标题：过载","放入唱片","合上铜盖","系好麻绳"]: await click(caption,2.2)
	require(chapter.model.overload.stage=="waiting" and chapter.model.has("overload_recorded") and chapter.model.has("filed"),"Both mainline chapters must reach the shipped story endpoint")
	await mark("mother_box_complete")
	await rest(5)
	await finish_story()
