extends "res://tests/record_store_gameplay.gd"
# All puzzle progression below comes from normal game controls and mouse events.

func move(p: Vector2, seconds: float=.32, held: bool=false) -> void:
	var from=cursor
	var frames=maxi(1,roundi(seconds*30))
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
		await button_point(chapter.tutorial.close,.3)

func finish_audio() -> void:
	await rest(h.audio.record_player.stream.get_length()+.3)
	await h.await_idle()

func run() -> void:
	out="E:/LoseToLoop/store_assets/v0.7.2/gameplay/source/"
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
	await button_point(chapter.opening.skip_button)
	await button_point(chapter.opening.skip_button)
	await rest(1.4); await h.await_idle()
	await click("拿起湿纸包裹")
	await skip_lesson()
	await drag(Vector2(642,357),Vector2(746,357))
	await drag(Vector2(610,343),Vector2(610,450))
	await drag(Vector2(500,244),Vector2(500,136))
	require(chapter.model.has("parcel"),"Actual parcel gestures must open the package")
	await click("第一张唱片")
	await skip_lesson()
	await click("播放第一张",.1); await finish_audio()
	await click("回到木盒")
	await skip_lesson()
	mark("box_start")
	await click("下一面",.35)
	await point(Vector2(450,392),.5)
	await click("撤销",.65)
	await click("重做",.65)
	await click("重新敲一遍",.4)
	for note in chapter.model.MELODY:
		var caption=["Do","Re","Mi","Sol","La","Do↑"][note]
		if chapter.face!=note: await click(caption,.3)
		await point(Vector2(450,392),.6)
	await rest(1.4)
	await click("试开底扣",2.0)
	require(chapter.model.has("box"),"Actual phrase and latch must unlock the box")
	mark("box_end")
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
	await click("拉开背板")
	await skip_lesson()
	mark("repair_start")
	await click("拿起清理工具")
	for i in range(6):
		var direction=Vector2.from_angle(preload("res://scripts/rain_geometry.gd").seam_angle(i))
		await drag(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
	require(chapter.model.has("loosened"),"Actual cleaning must remove all six glue seams")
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
	await click("放到唱机上")
	await skip_lesson()
	mark("sync_start")
	await click("只听深色侧",.1); await finish_audio()
	await click("只听浅色侧",.1); await finish_audio()
	await drag(Vector2(508,506),Vector2(508+232*.65,506))
	await click("浅色起点，1",.6)
	await click("浅色起点，2",.6)
	await click("合起来试听",.1); await finish_audio()
	require(chapter.model.has("joined"),"Real listening and lever adjustments must align the recordings")
	await rest(1.6); mark("sync_end")
	print("STORE_V072_GAMEPLAY_OK: new save, mouse inputs, original gameplay sound, native 1080p")
	h.audio.shutdown(); h.rain=null; chapter=null
	h.queue_free(); await process_frame; h=null
	quit()
