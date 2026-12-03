extends SceneTree
const OUT="E:/LoseToLoop/playtest/settings-list/"
var host: Control

func _initialize() -> void: call_deferred("run")

func shot(name: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")

func swipe(from: Vector2,to: Vector2) -> void:
	var down=InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=from
	Input.parse_input_event(down); await process_frame
	for i in range(1,13):
		var move=InputEventScreenDrag.new(); move.index=0; move.position=from.lerp(to,i/12.0); move.relative=(to-from)/12.0
		Input.parse_input_event(move); await create_timer(.025).timeout
	var up=InputEventScreenTouch.new(); up.index=0; up.pressed=false; up.position=to
	Input.parse_input_event(up); await create_timer(.25).timeout

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await create_timer(4.7).timeout
	for spec in [[Vector2i(1280,720),false,"en"],[Vector2i(2608,1200),true,"en"],[Vector2i(1440,1080),true,"zh"]]:
		root.size=spec[0]; host.preferences.mobile_override=spec[1]; host.preferences.safe_margin=0
		Localization.set_language(spec[2]); host.preferences.language=spec[2]; host.fit(); host.show_settings()
		await create_timer(.5).timeout
		var suffix="%dx%d-%s"%[spec[0].x,spec[0].y,spec[2]]
		var page=host.settings_page
		var all_rows=host.display_settings.rows+host.settings_preferences.rows
		var last=-10000.0
		for row in all_rows:
			assert(row.size.y>=80,"Every option has its own full-height row")
			assert(row.global_position.y>=last,"Setting rows are not in vertical order")
			last=row.global_position.y+row.size.y
			assert(row.title.get_global_rect().end.x<row.slot.get_global_rect().position.x,"Option title overlaps its control")
			if row.description.is_empty():
				var text_center=row.title.position.y+row.title.reading.position.y+row.title.text_height()*.5
				assert(absf(text_center-row.size.y*.5)<1.1,"Option name is not vertically centered")
			for control in row.slot.get_children():
				if control is HSlider or control is Label: continue
				assert(control is Button and control.kind=="dropdown","Non-volume settings use one dropdown style")
		for button in host.settings_footer.buttons:
			assert(button.size.x>900,"Footer actions are single full-width rows")
		assert(page.scroll.get_v_scroll_bar().max_value>page.scroll.get_v_scroll_bar().page,"Settings must overflow and scroll")
		await shot("top-"+suffix)
		var start=page.scroll.get_global_transform_with_canvas()*Vector2(200,page.scroll.size.y-40)
		var finish=page.scroll.get_global_transform_with_canvas()*Vector2(200,40)
		await swipe(start,finish)
		print("SETTINGS_TOUCH_OFFSET ",suffix," ",page.scroll.scroll_vertical)
		assert(page.scroll.scroll_vertical>30,"Native touch swipe did not scroll settings")
		await shot("scrolled-"+suffix)
		page.scroll.scroll_vertical=100000
		await create_timer(.3).timeout; await shot("bottom-"+suffix)
		assert(page.scroll.get_global_rect().encloses(host.settings_footer.buttons[-1].get_global_rect()),"Last action cannot be reached")
		page.scroll.scroll_vertical=0
		await process_frame
		var selector=host.display_settings.quality_button if spec[1] else host.display_settings.resolution_button
		selector.pressed.emit(); await create_timer(.2).timeout
		assert(is_instance_valid(host.display_settings.dropdown),"Selector does not open")
		await shot("dropdown-"+suffix)
		host.display_settings.close_dropdown(false)
		var prefs=host.settings_preferences
		assert(prefs.volume_rows.size()==4,"Four volume sliders are present")
		page.scroll.velocity=0; page.scroll.scroll_vertical=roundi(prefs.position.y+prefs.volume_rows[0].row.position.y)
		await create_timer(.2).timeout; await shot("audio-"+suffix)
		var volume=prefs.level_music_slider
		var before_volume=volume.value
		var before_scroll=page.scroll.scroll_vertical
		var slider_point=volume.get_global_transform_with_canvas()*(volume.size*.5)
		await swipe(slider_point,slider_point-volume.get_global_transform_with_canvas().basis_xform(Vector2(0,120)))
		print("SLIDER_VERTICAL ",before_volume," -> ",volume.value," scroll ",before_scroll," -> ",page.scroll.scroll_vertical)
		assert(is_equal_approx(volume.value,before_volume),"Vertical scrolling changed the volume")
		assert(page.scroll.scroll_vertical>before_scroll,"Vertical swipe starting on a slider did not scroll")
		page.scroll.velocity=0; page.scroll.ensure_control_visible(volume); await create_timer(.15).timeout
		var left=volume.get_global_transform_with_canvas()*Vector2(20,20)
		var right=volume.get_global_transform_with_canvas()*Vector2(volume.size.x-25,20)
		var horizontal_before=page.scroll.scroll_vertical
		await swipe(left,right)
		assert(volume.value>85,"Horizontal swipe did not change volume")
		assert(page.scroll.scroll_vertical==horizontal_before,"Horizontal volume drag scrolled the page")
		if not spec[1]:
			var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; down.position=left
			root.push_input(down,true); await process_frame
			var move=InputEventMouseMotion.new(); move.position=right; move.button_mask=MOUSE_BUTTON_MASK_LEFT
			root.push_input(move,true); await process_frame
			var up=InputEventMouseButton.new(); up.button_index=MOUSE_BUTTON_LEFT; up.pressed=false; up.position=right
			root.push_input(up,true); await process_frame
			assert(volume.value>85,"Desktop mouse cannot drag the volume slider")
			var wheel_before=page.scroll.scroll_vertical
			var wheel=InputEventMouseButton.new(); wheel.button_index=MOUSE_BUTTON_WHEEL_UP; wheel.pressed=true
			wheel.position=page.scroll.get_global_transform_with_canvas()*Vector2(150,150)
			root.push_input(wheel,true); await process_frame
			assert(page.scroll.scroll_vertical<wheel_before,"Desktop mouse wheel cannot scroll the list")
		prefs.level_music_slider.value=31; prefs.level_sfx_slider.value=27
		await create_timer(.5).timeout
		var loaded=host.Preferences.new(); loaded.path=host.preferences.path; loaded.load_settings()
		assert(is_equal_approx(loaded.level_music_volume,.31) and is_equal_approx(loaded.level_sfx_volume,.27),"Audio settings did not save")
	print("SETTINGS_LIST_OK: single rows, page swipe, dropdown, horizontal volume drag, vertical slider swipe and persisted audio in three layouts")
	print("SETTINGS_V060_OK: vertical settings list, aligned rows, audio persistence and mobile-safe controls")
	host.music.set_process(false); host.audio.set_process(false); host.music.shutdown(); host.audio.shutdown()
	await create_timer(.15).timeout; host.free(); await process_frame; quit()
