extends SceneTree

var host: Control

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await process_frame
	host=preload("res://scenes/main.tscn").instantiate()
	root.add_child(host); current_scene=host
	await create_timer(4.5).timeout
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720))
	host.preferences.apply(root)
	host.show_settings()
	await process_frame; await process_frame
	host.display_settings.open_resolutions()
	await process_frame; await process_frame
	var scroll: ScrollContainer=host.display_settings.popup_scroll
	var bar=scroll.get_v_scroll_bar()
	assert(bar.max_value>bar.page,"Resolution options exceed the visible list")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/v060/resolution-dropdown-top.png")
	var start=scroll.scroll_vertical
	var wheel=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN; wheel.pressed=true
	wheel.position=scroll.get_global_rect().get_center()
	root.push_input(wheel,true); await process_frame
	assert(scroll.scroll_vertical>start,"Mouse wheel scrolls resolution list")
	var before=scroll.scroll_vertical
	var point=scroll.get_global_rect().get_center()
	var down=InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=point
	Input.parse_input_event(down); await process_frame
	var drag=InputEventScreenDrag.new(); drag.index=0; drag.position=point-Vector2(0,100); drag.relative=Vector2(0,-100)
	Input.parse_input_event(drag); await process_frame
	var up=InputEventScreenTouch.new(); up.index=0; up.pressed=false; up.position=drag.position
	Input.parse_input_event(up); await process_frame
	assert(scroll.scroll_vertical>before,"Touch drag scrolls resolution list")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/v060/resolution-dropdown-scrolled.png")
	var selected=host.find_button(host.display_settings.dropdown,"960×540")
	assert(selected!=null and scroll.get_global_rect().encloses(selected.get_global_rect()),"An offscreen resolution can be scrolled into view")
	var selected_point=selected.get_global_transform_with_canvas()*(selected.size*.5)
	var select_down=InputEventScreenTouch.new(); select_down.index=0; select_down.pressed=true; select_down.position=selected_point
	Input.parse_input_event(select_down); await process_frame
	var select_up=InputEventScreenTouch.new(); select_up.index=0; select_up.pressed=false; select_up.position=selected_point
	Input.parse_input_event(select_up); await process_frame
	assert(host.preferences.resolution_size==Vector2i(960,540),"Selecting a scrolled resolution applies the chosen size")
	print("RESOLUTION_SCROLL_OK: mouse wheel, touch swipe, and scrolled resolution selection")
	host.music.shutdown(); host.audio.shutdown(); host.free()
	await process_frame; await process_frame; await create_timer(.2).timeout
	quit()
