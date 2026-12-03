extends SceneTree
# Store footage uses the unchanged game scene and real mouse events.
# Isolate APPDATA when launching. No puzzle flags are set by this driver.
var h: Control
var chapter: RefCounted
var cursor=Vector2(640,590)
var marks: Array=[]
var out="E:/LoseToLoop/store_assets/v0.5.0/gameplay/"

func _initialize() -> void:
	call_deferred("run")

func rest(seconds: float) -> void:
	await create_timer(seconds).timeout

func mark(label: String) -> void:
	var t=Engine.get_process_frames()/30.0
	marks.append({"label":label,"seconds":t})
	print("FOOTAGE: ",label," @ ",t)
	var file=FileAccess.open(out+"capture-timeline.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(marks,"  "))

func move(p: Vector2,seconds: float=.32,held: bool=false) -> void:
	var from=cursor
	var frames=maxi(1,roundi(seconds*30))
	for i in range(1,frames+1):
		var f=float(i)/frames
		cursor=from.lerp(p,f*f*(3-2*f))
		var e=InputEventMouseMotion.new()
		e.position=h.root.get_global_transform_with_canvas()*cursor
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
		Input.parse_input_event(e)
		await process_frame

func press(down: bool) -> void:
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT; e.pressed=down
	e.position=h.root.get_global_transform_with_canvas()*cursor
	Input.parse_input_event(e)
	await process_frame

func point(p: Vector2,hold: float=.35) -> void:
	await h.await_idle()
	await move(p)
	await press(true); await rest(.09); await press(false)
	await h.await_idle(); await rest(hold)

func drag(a: Vector2,b: Vector2) -> void:
	await h.await_idle(); await move(a)
	await press(true); await rest(.12)
	await move(b,.7,true); await press(false)
	await h.await_idle(); await rest(.4)

func click(label: String,hold: float=.4) -> void:
	await h.await_idle()
	var b=h.find_button(h.root,label)
	if b==null:
		push_error("Missing gameplay control: "+label); quit(1); return
	var local=b.center_point() if b.has_method("center_point") else b.size*.5
	var p=h.root.get_global_transform_with_canvas().affine_inverse()*b.get_global_transform_with_canvas()*local
	await point(p,hold)

func require(ok: bool,label: String) -> void:
	if not ok: push_error(label); quit(1)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--footage-out="): out=arg.trim_prefix("--footage-out=")+"/"
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	h=current_scene
	if h==null:
		h=preload("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720))
	h.preferences.vsync=false; h.preferences.volume=.8
	h.preferences.apply(root)
	await rest(4.6)
	h.new_game(); chapter=h.rain
	await h.await_idle(); await rest(.7)
	mark("capture_start")
	await click("拿起湿纸包裹",.6)
	await click("拆开包裹",1.0)
	await click("第一张唱片",.7)
	mark("first_record")
	await click("播放第一张",7.8)
	await click("回到木盒",.7)
	mark("wooden_box")
	for n in [0,1,0,3,4,3,0]:
		while chapter.face!=n:
			var distance=posmod(n-chapter.face,6)
			await drag(Vector2(430,390),Vector2(515 if distance<=3 else 345,390))
		await point(Vector2(450,392),.4)
	require(chapter.model.has("box"),"Wood box not solved")
	await rest(.7)
	await click("拿钥匙去旧柜",.5); await click("用钥匙打开",1)
	await click("带谱纸看书架",1.0)
	mark("books")
	for i in range(5):
		var j=chapter.model.books.find(chapter.model.BOOK_ORDER[i])
		if j!=i: await drag(Vector2(532+i*114,391),Vector2(532+j*114,391))
	require(chapter.model.has("shelf"),"Books not solved")
	await click("拉开背板",.9); await click("处理旧胶",.7)
	mark("repair")
	for i in range(6):
		var a=i*TAU/6-PI/2+PI/6+chapter.model.rotations[i]*TAU/3
		await point(chapter.tray_center(i)+Vector2.from_angle(a)*45,.15)
		while chapter.model.rotations[i]!=0: await click("旋转碎片",.15)
		var angle=i*TAU/6-PI/2+PI/6
		await drag(chapter.tray_center(i)+Vector2.from_angle(angle)*45,Vector2(420,389)+Vector2.from_angle(angle)*110)
	require(chapter.model.has("repaired"),"Record not repaired")
	await rest(1)
	await click("放到唱机上",1)
	mark("audition")
	await click("换上第二张",.6)
	await click("试听这一档",1.6)
	await drag(Vector2(595,487),Vector2(652,439))
	await rest(6)
	require(chapter.model.has("joined"),"Record blend not unlocked")
	await click("沿着声音想起",1)
	mark("memory")
	for target in ["grass","wood","threshold"]:
		var i=chapter.route_choices().find(target)
		await click("试踏左边" if i==0 else "试踏右边",.9)
		await click("迈出这一步",.7)
	await click("看那只手",2.5)
	mark("capture_end")
	print("STORE_GAMEPLAY_OK: real inputs, new save, box/books/repair/blend/route completed")
	h.audio.shutdown(); quit()
