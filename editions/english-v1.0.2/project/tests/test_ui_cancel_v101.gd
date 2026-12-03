extends SceneTree
var h: Control
var failures=0
var checks=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func touch(target: Control, at: Vector2, index: int, pressed: bool, canceled: bool=false) -> void:
	var event=InputEventScreenTouch.new(); event.position=target.get_global_transform_with_canvas()*at
	event.index=index; event.pressed=pressed; event.canceled=canceled; target._input(event)
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.path="user://ui_cancel_preferences.cfg"; h.preferences.reduced_motion=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true; h.clear(h.overlay)
	var notebook=preload("res://scripts/ui/touch_scroll.gd").new(); notebook.size=Vector2(400,250); h.overlay.add_child(notebook)
	touch(notebook,Vector2(30,30),0,true); touch(notebook,Vector2(40,40),1,false)
	check(notebook.pending and notebook.finger==0,"Another finger release cannot end notebook drag")
	touch(notebook,Vector2(30,30),0,true)
	notebook.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not notebook.pending and not notebook.dragging,"Pausing clears notebook gesture")
	var scroller=preload("res://scripts/ui/settings_scroll.gd").new(); scroller.host=h; scroller.size=Vector2(400,250); h.overlay.add_child(scroller)
	var slider=HSlider.new(); slider.size=Vector2(300,44); slider.value=35; scroller.add_child(slider)
	touch(scroller,Vector2(250,20),0,true); touch(scroller,Vector2(250,20),0,false,true)
	check(is_equal_approx(slider.value,35),"Canceled volume tap cannot change setting")
	check(scroller.finger==-1 and scroller.held_slider==null and not scroller.dragging,"Canceled setting gesture releases ownership")
	var c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://ui_cancel_rain.json"; c.model.flags={"parcel":true,"repaired":true}; c.selected_record=2
	c.show("player")
	for i in range(4): await process_frame
	h.find_button(h.overlay,"起点 −").pressed.emit()
	for i in range(4): await process_frame
	check(c.model.record_offset==3,"Offset previous wraps in existing four-position state")
	h.find_button(h.overlay,"起点 +").pressed.emit()
	for i in range(4): await process_frame
	check(c.model.record_offset==0,"Offset next reverses previous at wrap boundary")
	# Independent bells and route previews must apply slider gain before play,
	# then track changes while the existing voice remains active.
	h.clear(h.overlay)
	h.preferences.level_sfx_volume=0
	var door=preload("res://scripts/ui/door_chapter.gd").new(); door.chapter=c
	c.model.door.stage="parcel"; h.overlay.add_child(door)
	var bell_events=[0]; door.departure_bell.connect(func(): bell_events[0]+=1)
	door.ring_exit_bell()
	check(is_zero_approx(door.exit_bell.volume_linear),"Exit bell starts muted before its first audio buffer")
	h.preferences.level_sfx_volume=.5; door._process(0)
	check(is_equal_approx(door.exit_bell.volume_linear,db_to_linear(-7.0)*.5),"Exit bell tracks live half-volume")
	h.preferences.level_sfx_volume=0; door._process(0)
	check(is_zero_approx(door.exit_bell.volume_linear),"Exit bell follows live mute")
	check(bell_events[0]==1,"Gain updates never repeat departure event")
	door.stop_audio(); door.free()
	var overload=preload("res://scripts/ui/overload_chapter.gd").new(); overload.chapter=c
	c.model.overload.stage="routing"; h.overlay.add_child(overload)
	check(is_zero_approx(overload.doorbell.volume_linear),"Overload bell initializes muted")
	overload.inspect_route(0)
	var layer=overload.audio.layers[0]
	check(is_zero_approx(layer.volume_linear),"Route preview starts muted before its first buffer")
	h.preferences.level_sfx_volume=.5; overload.audio._process(0); overload._process(0)
	check(is_equal_approx(layer.volume_linear,db_to_linear(-9.0)*.5),"Route preview retains authored trim at half-volume")
	check(is_equal_approx(overload.doorbell.volume_linear,db_to_linear(-10.0)*.5),"Overload bell follows live slider")
	h.preferences.level_sfx_volume=0; overload.audio.active="routing"; overload.last_preview=-1
	overload.paused=false; overload.lesson_open=false; overload._process(.01)
	check(is_zero_approx(layer.volume_linear),"Scheduled route preview applies mute before play")
	check(is_zero_approx(overload.doorbell.volume_linear),"Overload bell follows live mute")
	overload.audio.silence(); overload.doorbell.stop(); overload.free()
	c.stop(); h.audio.shutdown(); h.music.shutdown(); h.rain=null; h.free(); c.host=null; c=null
	await create_timer(.4).timeout
	print("UI_CANCEL_V101 checks=",checks," failures=",failures); quit(1 if failures else 0)
