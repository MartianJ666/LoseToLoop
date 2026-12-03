extends "res://tests/test_capsule_controls.gd"
const SHOTS="E:/LoseToLoop/playtest/floating-controls-2026-10-16/"

func touch_at(at: Vector2, pressed: bool) -> void:
	var e=InputEventScreenTouch.new(); e.index=0; e.position=host.root.get_global_transform_with_canvas()*at; e.pressed=pressed
	Input.parse_input_event(e); Input.flush_buffered_events(); await settle()
func drag_to(at: Vector2, touch: bool) -> void:
	var e=InputEventScreenDrag.new() if touch else InputEventMouseMotion.new()
	e.position=host.root.get_global_transform_with_canvas()*at
	if touch: e.index=0
	else: e.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e); Input.flush_buffered_events(); await settle()
func hold_drag(target: Vector2, touch: bool) -> void:
	var start=controls().capsule.position+Vector2(24,24)
	if touch: await touch_at(start,true)
	else:
		var e=InputEventMouseButton.new(); e.position=host.root.get_global_transform_with_canvas()*start; e.button_index=MOUSE_BUTTON_LEFT; e.pressed=true; root.push_input(e,true)
	await create_timer(.52).timeout
	check(controls().dragging_ball,"Long hold enters drag mode, touch="+str(touch))
	await drag_to(target,touch)
	if touch: await touch_at(target,false)
	else:
		var e=InputEventMouseButton.new(); e.position=host.root.get_global_transform_with_canvas()*target; e.button_index=MOUSE_BUTTON_LEFT; e.pressed=false; root.push_input(e,true)
	await create_timer(.15).timeout
func capture(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(SHOTS+id+".png")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS)
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); await settle()
	host.test_mode=true; host.preferences.path="user://floating-qa.cfg"
	host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true; host.preferences.rewind_anchor=Vector2(-1,-1)
	host.preferences.reduced_motion=false; host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1920,1080)); host.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://floating-qa.json"; c.show("room"); await settle()
	var before=c.rewind.snapshot(c).model
	await hold_drag(Vector2(1120,550),true)
	check(controls().anchor.distance_to(Vector2(1096,526))<1,"Touch follows finger without a position jump")
	check(not c.rewind_expanded,"Releasing a drag never opens the menu")
	check(not controls().pointer_down and not controls().dragging_ball,"Release clears captured pointer")
	check(c.rewind.snapshot(c).model==before,"Dragging never operates the puzzle below")
	await click(controls().toggle_button,true)
	check(c.rewind_expanded,"A normal touch still expands after dragging")
	check(controls().safe_bounds().encloses(controls().capsule_rect()),"Expansion beside right edge stays on screen")
	await capture("01-right-edge-expanded")
	await hold_drag(Vector2(300,300),false)
	check(controls().anchor.distance_to(Vector2(276,276))<1,"Mouse long-hold drag works while menu was expanded")
	var saved=host.preferences.rewind_anchor
	c.show("room"); await settle()
	check(controls().anchor.distance_to(Vector2(276,276))<1,"Position survives scene reconstruction")
	var pref=preload("res://scripts/preferences.gd").new(); pref.path=host.preferences.path; pref.load_settings()
	check(pref.rewind_anchor.is_equal_approx(saved),"Position persists to settings, separately from undo history")
	await hold_drag(Vector2(-300,-300),true)
	check(controls().safe_bounds().encloses(controls().capsule_rect()),"Dragging beyond screen clamps to safe edges")
	check(controls().anchor.is_equal_approx(controls().safe_bounds().position),"Top-left corner remains reachable")
	await click(controls().toggle_button)
	check(c.rewind_expanded,"Mouse click still works after touch clamp")
	for resolution in [Vector2i(1280,960),Vector2i(2400,1080),Vector2i(3840,2160)]:
		host.preferences.set_resolution(resolution); host.preferences.apply(root); await settle()
		check(controls().safe_bounds().encloses(controls().capsule_rect()),"Position adapts to "+str(resolution))
		await capture("floating-%dx%d"%[resolution.x,resolution.y])
	# Inspect the new icons in the actual recording workspace at native 4K.
	c.model.flags={"lifted":true,"tag":true,"filed":true}
	for i in range(5): c.model.climax.listen(i); c.model.climax.remember(i,i)
	c.show("climax"); await settle(); c.climax_screen.select(2); await settle()
	await capture("02-recordings-4k")
	host.preferences.set_resolution(Vector2i(1920,1080)); host.preferences.apply(root); await settle()
	await capture("03-recordings-1080p")
	print("FLOATING_CONTROLS_OK: ",count," checks, failed=",failed)
	host.audio.shutdown(); host.queue_free(); host=null; c=null; await settle(); quit(1 if failed else 0)
