extends SceneTree
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func touch(target: Control, index: int, pressed: bool, canceled: bool=false) -> void:
	var e=InputEventScreenTouch.new(); e.index=index; e.pressed=pressed; e.canceled=canceled
	e.position=target.get_global_transform_with_canvas()*Vector2(160,20); target._input(e)
func mouse(target: Control, pressed: bool) -> void:
	var e=InputEventMouseButton.new(); e.device=-1; e.button_index=MOUSE_BUTTON_LEFT; e.pressed=pressed
	e.position=target.get_global_transform_with_canvas()*(target.size*.5); root.push_input(e,true)
func run() -> void:
	var h=load("res://scenes/main.tscn").instantiate(); h.test_mode=true; root.add_child(h); current_scene=h
	h.clear(h.overlay); h.preferences.mobile_override=true
	var notebook=preload("res://scripts/ui/touch_scroll.gd").new(); notebook.size=Vector2(400,250); h.overlay.add_child(notebook)
	var scroller=preload("res://scripts/ui/settings_scroll.gd").new(); scroller.host=h; scroller.position.y=280; scroller.size=Vector2(400,250); h.overlay.add_child(scroller)
	var slider=HSlider.new(); slider.size=Vector2(300,44); slider.value=35; scroller.add_child(slider)
	for target in [notebook,scroller]:
		touch(target,0,true); touch(target,1,false,true)
		check(target.finger==0,"Secondary canceled finger preserves active ownership")
		touch(target,0,false,true)
		check(target.finger==-1 and not target.dragging,"System cancel releases original finger")
		await process_frame
		for notification_id in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
			touch(target,0,true); target.notification(notification_id)
			check(target.finger==-1 and not target.dragging,"Focus loss and suspension release scroll ownership")
			touch(target,0,false)
	check(is_equal_approx(slider.value,35) and slider.editable,"Canceled settings tap and stale releases preserve volume and editability")
	notebook.free(); scroller.free()
	var button=preload("res://scripts/ui/action_button.gd").new(); button.text="触摸按钮"; button.position=Vector2(300,300); button.size=Vector2(180,44); h.overlay.add_child(button)
	var presses=[0]; button.pressed.connect(func(): presses[0]+=1)
	await process_frame
	check(button.caption_label.mouse_filter==Control.MOUSE_FILTER_IGNORE,"ActionButton caption cannot intercept touch")
	mouse(button,true); mouse(button,false)
	check(presses[0]==1,"Emulated touch mouse completes exactly one action")
	for notification_id in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
		mouse(button,true); check(button.is_pressed(),"ActionButton receives touch press before focus loss")
		h.notification(notification_id); check(not button.is_pressed(),"Application lifecycle cancels held ActionButton")
		mouse(button,false); check(presses[0]==1,"Stale touch release never activates canceled ActionButton")
		h.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	mouse(button,true); mouse(button,false)
	check(presses[0]==2 and not button.disabled,"Fresh touch still works after cancel and resume")
	h.audio.shutdown(); h.music.shutdown(); h.free(); await process_frame
	print("AUDIT_GROUP4_ANDROID checks=",checks," failures=",failures); quit(1 if failures else 0)
