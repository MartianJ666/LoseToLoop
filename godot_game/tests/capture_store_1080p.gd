extends SceneTree

const OUT="E:/LoseToLoop/playtest/v072/store-1080p/"
var host: Control
var chapter: RefCounted

func _initialize() -> void:
	call_deferred("run")

func settle() -> void:
	for i in range(12): await process_frame

func shot(filename: String) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	var picture=root.get_texture().get_image()
	if picture.get_size()!=Vector2i(1920,1080):
		push_error("Capture is not native 1080p: "+str(picture.get_size()))
		quit(1); return
	assert(picture.save_png(OUT+filename)==OK)
	print("STORE_1080P ",filename," ",picture.get_size())

func begin_overload_operation() -> void:
	await settle()
	for control in chapter.overload_screen.ui.get_children():
		if control is Button and control.text=="开始操作":
			var at=control.get_global_transform_with_canvas()*(control.size*.5)
			for pressed in [true,false]:
				var event=InputEventMouseButton.new()
				event.button_index=MOUSE_BUTTON_LEFT; event.position=at; event.pressed=pressed
				root.push_input(event,true)
				await process_frame
			break
	await settle()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	current_scene=host
	await create_timer(4.8).timeout
	host.test_mode=true
	host.preferences.reduced_motion=true
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1920,1080))
	host.preferences.apply(root)
	host.fit()
	chapter=preload("res://scripts/rain_chapter.gd").new(host)
	host.rain=chapter; host.rain_active=true; host.started=true
	chapter.model.path="user://store_capture_1080p.json"
	chapter.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true}
	for key in ["melody","listen","sync"]: chapter.model.tutorials[key]=99
	chapter.show("box")
	await settle()
	for face in [0,1,0]:
		chapter.select_face(face); chapter.tap_face()
		await settle()
	await shot("01-旋律木盒.png")
	for key in ["box","score","shelf","second","loosened","repaired"]: chapter.model.flags[key]=true
	chapter.selected_record=2
	chapter.model.speed=65; chapter.model.record_offset=2
	chapter.show("player")
	await shot("02-双侧录音同步.png")
	chapter.model.flags["tag"]=true
	for id in [0,1,2,4]:
		chapter.model.climax.listen(id)
		chapter.model.climax.remember(id,id)
	for i in range(3): chapter.model.climax.place(chapter.model.Climax.ORDER[i],i)
	chapter.show("climax")
	await shot("03-录音与记忆配对.png")
	chapter.model.flags["filed"]=true
	var state=chapter.model.overload
	state.stage="rings"; state.knot=3; state.photo_seen=true; state.rings=[0,2,5]
	chapter.show("overload")
	await begin_overload_operation()
	await shot("04-铜环导槽.png")
	state.stage="routing"; state.needle_taken=true; state.taps=3
	chapter.show("overload")
	await begin_overload_operation()
	chapter.overload_screen.inspect_route(0)
	await shot("05-记忆导线分配.png")
	chapter.stop(); host.audio.shutdown()
	print("STORE_1080P_OK: five native 1920x1080 game captures")
	host.rain=null; chapter=null
	host.queue_free()
	await process_frame
	host=null
	quit()
