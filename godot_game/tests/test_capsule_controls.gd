extends SceneTree
const OUT="E:/LoseToLoop/playtest/capsule-controls/"
var host: Control
var c: RefCounted
var count=0
var failed=false
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	count+=1
	print("CAPSULE_CHECK ",message," ",ok)
	if not ok: failed=true; push_error(message)
func settle(n: int=6) -> void:
	for i in range(n): await process_frame
func controls() -> Control:
	return host.overlay.get_children().filter(func(n): return n.has_method("capsule_rect")).back()
func click(b: Button, touch: bool=false) -> void:
	var at=b.get_global_transform_with_canvas()*(b.size*.5)
	await point(at,touch)
func point(at: Vector2, touch: bool=false) -> void:
	for pressed in [true,false]:
		if touch:
			var e=InputEventScreenTouch.new(); e.index=0; e.pressed=pressed; e.position=at
			Input.parse_input_event(e); Input.flush_buffered_events()
		else:
			var e=InputEventMouseButton.new(); e.button_index=MOUSE_BUTTON_LEFT; e.pressed=pressed; e.position=at
			root.push_input(e,true)
		await settle(2)
	await create_timer(.48).timeout
func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); await settle()
	host.test_mode=true; host.preferences.path="E:/LoseToLoop/playtest/capsule-controls/capsule-only.cfg"
	host.preferences.rewind_learned=false; host.preferences.rewind_words_seen=false
	host.preferences.reduced_motion=false; host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1920,1080)); host.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://capsule-only.json"; c.show("room"); await settle()
	check(c.controls_teaching and is_instance_valid(controls().teaching),"First appearance has its own lesson")
	check(not c.tutorial.active,"Puzzle lesson waits for controls lesson")
	check(is_equal_approx(controls().panel_width,48),"Initial silhouette is a circle")
	check(controls().capsule.position.y>=140,"Default capsule stays below the chapter title")
	await shot("01-first-appearance")
	await click(controls().toggle_button)
	check(c.rewind_expanded and controls().undo_button.text=="撤销" and controls().review_button.text=="上一步回顾","First expansion shows all original action names")
	check(controls().capsule.position.y>=140,"Expanded capsule stays below the chapter title")
	check(controls().teaching_done.disabled==false,"Opening the capsule enables lesson confirmation")
	await shot("02-first-text")
	await click(controls().teaching_done,true)
	check(not c.controls_teaching and c.tutorial.active,"Touch confirmation returns to original puzzle lesson")
	check(host.preferences.rewind_learned and host.preferences.rewind_words_seen,"Lesson and label familiarity are remembered")
	await click(controls().toggle_button,true)
	check(controls().undo_button.text.is_empty() and controls().review_button.text.is_empty(),"Later expansion uses hand-drawn icons")
	check(controls().review_button.accessibility_name=="上一步回顾","Icons retain accessible names: "+controls().review_button.accessibility_name)
	await shot("03-room-icons")
	# Dismissal must consume the whole tap, without activating the parcel below.
	await point(host.root.get_global_transform_with_canvas()*Vector2(665,608),true)
	check(not c.rewind_expanded and not c.model.has("lifted"),"Outside touch dismisses without activating underlying puzzle")
	c.model.flags={"lifted":true,"parcel":true,"melody":true}; c.model.tutorials["melody"]=0
	c.show("box"); await settle(); c.rewind.reset(c)
	await click(host.find_button(host.root,"敲这块木片"))
	check(not c.model.knock.is_empty(),"Actual puzzle action creates undo history")
	await click(controls().toggle_button)
	await click(controls().undo_button)
	check(c.model.knock.is_empty() and c.rewind_expanded,"Mouse undo preserves expanded capsule after rebuilding scene")
	await click(controls().redo_button,true)
	check(c.model.knock==[0] and c.rewind_expanded,"Touch redo works through active puzzle tutorial")
	c.rewind.read_text("box","原提示，保持不变。"); c.rewind.read_text("box","当前提示")
	for i in range(20):
		if not controls().review_button.disabled: break
		await process_frame
	await click(controls().review_button,true)
	check(c.review_active and controls().reading.text.contains("当前提示"),"Review opens the latest real entry with touch")
	await click(controls().previous,true)
	check(controls().reading.text.contains("原提示，保持不变。"),"Previous page reveals the original text")
	await shot("04-review")
	await click(host.find_button(host.root,"回到当前"))
	check(not c.review_active and c.model.knock==[0],"Review closes without modifying puzzle state")
	var key=InputEventKey.new(); key.pressed=true; key.keycode=KEY_ESCAPE; root.push_input(key,true); await settle()
	check(not c.rewind_expanded and c.view=="box","Escape first collapses toolbar without leaving puzzle")
	key.keycode=KEY_Z; key.ctrl_pressed=true; root.push_input(key,true); await settle()
	check(c.model.knock.is_empty(),"Ctrl+Z remains available while collapsed")
	key.keycode=KEY_Y; root.push_input(key,true); await settle()
	check(c.model.knock==[0],"Ctrl+Y remains available while collapsed")
	# Rapid reversals finish at the requested state, without a stale tween callback.
	controls().set_expanded(true); await create_timer(.09).timeout
	controls().set_expanded(false); await create_timer(.07).timeout
	controls().set_expanded(true); await create_timer(.5).timeout
	check(c.rewind_expanded and is_equal_approx(controls().reveal,1),"Rapid reversal cancels old motion cleanly")
	for resolution in [Vector2i(1280,960),Vector2i(2400,1080),Vector2i(1920,1080)]:
		host.preferences.set_resolution(resolution); host.preferences.apply(root); await settle()
		var bounds=controls().capsule.get_global_rect()
		check(Rect2(Vector2.ZERO,Vector2(resolution)).encloses(bounds),"Capsule fits "+str(resolution))
		await shot("05-box-%dx%d"%[resolution.x,resolution.y])
	c.model.flags["tag"]=true; c.show("climax"); await settle()
	check(controls().words==false and not c.controls_teaching,"Shared climax control retains familiarity")
	c.model.flags["filed"]=true; c.model.overload.stage="rings"; c.show("overload"); await settle()
	check(controls().review_button.text.is_empty() and not c.controls_teaching,"Shared later chapter uses the same icon capsule")
	await shot("06-overload-icons")
	host.preferences.save_settings()
	var preference_probe=ConfigFile.new(); var preference_error=preference_probe.load(host.preferences.path)
	var saved=preload("res://scripts/preferences.gd").new(); saved.path=host.preferences.path; saved.load_settings()
	print("CAPSULE_PREFERENCES before=",host.preferences.rewind_learned,"/",host.preferences.rewind_words_seen," after=",saved.rewind_learned,"/",saved.rewind_words_seen," load=",preference_error," path=",saved.path," cwd=",OS.get_user_data_dir())
	check(saved.rewind_learned and saved.rewind_words_seen,"Familiarity survives a preferences reload")
	host.preferences.reduced_motion=true; controls().set_expanded(false); controls().set_expanded(true)
	check(is_equal_approx(controls().reveal,1),"Reduced motion opens immediately")
	print("CAPSULE_TEST_OK: ",count," checks, failed=",failed)
	host.audio.shutdown(); host.queue_free(); host=null; c=null; await settle(); quit(1 if failed else 0)
