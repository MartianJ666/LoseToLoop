extends "res://tests/record_store_gameplay_v072.gd"
# Start from a prepared parcel-open checkpoint; all filmed puzzle actions use input.

func move(p: Vector2, seconds: float=.32, held: bool=false) -> void:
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

func mark(label: String) -> void:
	var t=Engine.get_process_frames()/60.0
	marks.append({"label":label,"seconds":t})
	print("FOOTAGE: ",label," @ ",t)
	var file=FileAccess.open(out+"capture-timeline.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(marks,"  "))

func run() -> void:
	out="E:/LoseToLoop/store_assets/v1.0.1/gameplay/source/"
	DirAccess.make_dir_recursive_absolute(out)
	var preferences=preload("res://scripts/preferences.gd").new()
	preferences.fullscreen=false; preferences.vsync=false
	preferences.language="zh"; preferences.language_selected=true
	preferences.set_resolution(Vector2i(1920,1080))
	preferences.volume=.8; preferences.interaction_hints=false
	preferences.rewind_learned=true; preferences.rewind_words_seen=true
	preferences.save_settings()
	h=preload("res://scenes/main.tscn").instantiate()
	root.add_child(h); current_scene=h
	await rest(5.0)
	h.test_mode=true
	Localization.set_language("zh")
	h.preferences.fullscreen=false; h.preferences.vsync=false
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.interaction_hints=false; h.preferences.volume=.8
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.apply(root)
	h.clear(h.overlay)
	chapter=preload("res://scripts/rain_chapter.gd").new(h)
	h.rain=chapter; h.rain_active=true; h.started=true
	chapter.model.path="user://store_v101_record.json"
	chapter.model.flags={"intro_seen":true,"lifted":true,"parcel":true}
	chapter.model.parcel_step=3
	for lesson in ["melody","cabinet","books","clean","assemble","listen","sync"]:
		chapter.model.tutorials[lesson]=100
	chapter.show("box")
	await rest(1.3); await h.await_idle()
	mark("capture_start")
	await point(Vector2(450,392),.8)
	await click("撤掉最后一音",.6)
	await click("重听第一张",.1); await finish_audio()
	for note in chapter.model.MELODY:
		var caption=["Do","Re","Mi","Sol","La","Do↑"][note]
		if chapter.face!=note: await click(caption,.25)
		await point(Vector2(450,392),.65)
	await rest(1.0)
	await click("试开底扣",2.0)
	require(chapter.model.has("box"),"The filmed phrase must unlock the real latch")
	mark("box_end")
	await click("拿钥匙去旧柜",.6)
	await click("用钥匙打开",1.0)
	await click("带谱纸看书架",1.2)
	mark("books_start")
	for i in range(5):
		var j=chapter.model.books.find(chapter.model.BOOK_ORDER[i])
		if j!=i: await drag(Vector2(532+i*114,391),Vector2(532+j*114,391))
	for i in [1,4]:
		await point(Vector2(532+i*114,391),.5)
		await click("把选中的书翻面",.9)
	require(chapter.model.has("shelf"),"Book gestures must release the backboard")
	await rest(1.6); mark("books_end")
	await click("拉开背板",1.0)
	await click("拿起清理工具",.6)
	mark("clean_start")
	for i in range(6):
		var direction=Vector2.from_angle(preload("res://scripts/rain_geometry.gd").seam_angle(i))
		await drag(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
	require(chapter.model.has("loosened"),"All six actual glue seams must be cleaned")
	await rest(3.0)
	mark("capture_end")
	print("STORE_V101_GAMEPLAY_OK: actual mouse input, melody latch, book connections, glue gestures")
	chapter.stop(); h.audio.shutdown(); h.music.shutdown()
	await process_frame; await process_frame
	quit()
