extends SceneTree
var host: Control
const OUT="E:/LoseToLoop/playtest/v060/balloon-"
func _initialize() -> void:call_deferred("run")
func check(value: bool,message: String) -> void:
	assert(value,message)
func tap(local_point: Vector2) -> void:
	var point=host.menu.get_global_transform()*local_point
	for pressed in [true,false]:
		var motion=InputEventMouseMotion.new();motion.position=point;root.push_input(motion,true)
		var click=InputEventMouseButton.new();click.position=point;click.button_index=MOUSE_BUTTON_LEFT;click.pressed=pressed;root.push_input(click,true)
	await process_frame;await process_frame
func verify_anchor(point: Vector2) -> Vector2:
	check(is_instance_valid(host.menu.confirmation),"Confirmation opened")
	var panel=host.menu.confirmation.panel
	check((panel.position+host.menu.confirmation.TAIL_TIP).distance_to(point)<.02,"Tail tip at click "+str(point))
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(panel.get_global_rect()),"Panel within viewport")
	return panel.position
func shot(name: String) -> void:
	await create_timer(.3).timeout;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")
func run() -> void:
	await process_frame
	host=preload("res://scenes/main.tscn").instantiate();root.add_child(host);current_scene=host
	await create_timer(4.5).timeout
	host.new_game();host.rain.model.mark("intro_seen");host.rain.model.mark("lifted");host.show_title();await host.await_idle()
	var saved_hash=FileAccess.get_sha256("user://rain_chapter_v1.json")
	for resolution in [Vector2i(1280,720),Vector2i(3840,2160),Vector2i(1440,1080),Vector2i(2400,1080)]:
		host.preferences.fullscreen=true;host.preferences.set_resolution(resolution);host.preferences.apply(root)
		await create_timer(.3).timeout;host.fit();await host.await_idle()
		var a=Vector2(908,303);var b=Vector2(1064,330)
		await tap(a);var first=verify_anchor(a)
		await shot("%dx%d-left" % [resolution.x,resolution.y])
		var motion=InputEventMouseMotion.new();motion.position=host.menu.get_global_transform()*Vector2(500,180);root.push_input(motion,true)
		await process_frame
		check(host.menu.confirmation.panel.position.is_equal_approx(first),"Mouse movement keeps balloon stable")
		await host.click_target(host.menu.confirmation.cancel_button)
		await tap(b);var second=verify_anchor(b)
		check((second-first).is_equal_approx(b-a),"Entire balloon translates with click")
		await shot("%dx%d-right" % [resolution.x,resolution.y])
		await host.click_target(host.menu.confirmation.cancel_button)
		check(FileAccess.get_sha256("user://rain_chapter_v1.json")==saved_hash,"Cancel preserves save")
	# A touch event uses the same viewport-to-menu coordinate conversion.
	var touch=InputEventScreenTouch.new();touch.position=host.menu.get_global_transform()*Vector2(1020,310);touch.pressed=true
	host.menu._input(touch);host.menu.select(0);host.menu.activate();await process_frame
	verify_anchor(Vector2(1020,310));host.menu.close_confirmation()
	var enter=InputEventKey.new();enter.keycode=KEY_ENTER;enter.pressed=true
	host.menu.select(0);root.push_input(enter,true);await process_frame
	verify_anchor(Vector2(986,315))
	var escape=InputEventKey.new();escape.keycode=KEY_ESCAPE;escape.pressed=true
	root.push_input(escape,true);await process_frame
	check(not is_instance_valid(host.menu.confirmation),"Escape closes balloon")
	await tap(Vector2(1000,320))
	await host.click_target(host.menu.confirmation.confirm_button);await host.await_idle()
	check(host.rain_active and not host.rain.model.has("lifted"),"Confirm restarts chapter")
	print("ANCHOR_V10_OK: exact tip alignment and whole-panel translation at two clicks across four resolutions; stationary after mouse motion; touch coordinate and keyboard fallback; save-safe cancel and explicit restart")
	host.music.shutdown(); host.audio.shutdown(); host.free()
	await process_frame; await process_frame; await create_timer(.2).timeout
	quit()
