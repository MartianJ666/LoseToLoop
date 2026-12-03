extends SceneTree
# Capture actual v0.4.6 scenes from valid campaign checkpoints. No artwork overlays.
const State=preload("res://scripts/state.gd")
const OUT="E:/LoseToLoop/store_assets/v0.4.6/screenshots/"
var h: Control

func _initialize() -> void:
	call_deferred("run")

func set_checkpoint(steps: int) -> void:
	h.state=State.new(); h.state.save_path="user://store_screenshots.json"
	h.started=true; h.state.mark("parcel")
	for i in range(steps): h.state.complete_puzzle(i)
	print("SEED: ",steps," flags=",h.state.flags)
	h.state.muted=true; h.audio.set_mute(true)
	h.location="counter"; h.close_page()

func shot(name: String) -> void:
	await h.await_idle()
	var point=h.root.get_global_transform()*Vector2(15,705)
	h.get_viewport().warp_mouse(point)
	var motion=InputEventMouseMotion.new(); motion.position=point
	h.get_viewport().push_input(motion,true)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	var frame=h.get_viewport().get_texture().get_image()
	assert(frame.get_size()==Vector2i(1920,1080))
	assert(frame.save_png(OUT+name+".png")==OK)
	print("CAPTURED: ",name," ",frame.get_size())

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	# The project main scene is loaded by SceneTree startup; use that one instance.
	await process_frame
	h=current_scene
	print("START SCENES: ",root.get_children()," current=",current_scene)
	if h==null:
		h=preload("res://scenes/main.tscn").instantiate()
		root.add_child(h); current_scene=h
	assert(h.VERSION=="0.4.6")
	assert(h.FONT.get_font_name().contains("HarmonyOS Sans"))
	h.preferences.path="user://store_capture_preferences.cfg"
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1920,1080))
	h.preferences.custom_cursor=false; h.preferences.save_settings(); h.preferences.apply(root)
	await create_timer(4.5).timeout
	h.test_mode=true
	set_checkpoint(3)
	h.go_room("workbench")
	h.state.mark("needle_box"); h.state.mark("sleeve"); h.state.rpm=33; h.state.needle=1
	h.show_repair("a")
	await create_timer(.6).timeout
	h.toggle_playback()
	await create_timer(1.5).timeout
	await shot("01_唱片修复")
	h.stop_playback(); h.close_page()
	set_checkpoint(2); h.go_room("workbench"); h.open_puzzle(2)
	print("DISC STATE: page=",h.page," started=",h.started," flags=",h.state.flags," lab=",h.puzzle_lab)
	assert(h.page=="mechanism" and is_instance_valid(h.puzzle_lab))
	await shot("02_重叠圆片")
	h.puzzle_lab.exit_lab()
	set_checkpoint(3); h.state.mark("needle_box"); h.state.mark("sleeve")
	h.state.rpm=33; h.state.needle=1; h.state.save_fragment("a",6)
	h.state.match_musicbox(1); h.state.close_day(); h.state.environment=true
	h.state.save_fragment("b",6); h.state.offset=1; h.state.save_fragment("compare",6)
	h.go_room("archive"); h.open_puzzle(3)
	h.puzzle_lab.reenact("cup"); await create_timer(.3).timeout
	h.puzzle_lab.reenact("half")
	await shot("03_声音现场")
	h.puzzle_lab.exit_lab()
	set_checkpoint(0); h.state.flags.erase("parcel"); h.go_room("counter")
	await shot("04_唱片店探索")
	h.state.mark("parcel"); h.show_parcel()
	await shot("05_无名包裹")
	h.audio.shutdown()
	print("STORE_SCREENSHOTS_OK: five native 1920x1080 PNG gameplay screenshots")
	quit()
