extends RefCounted
var h: Control
var checks: int=0

func check(value: bool, caption: String) -> void:
	checks+=1; h.qa_check(value,caption)

func shot(name: String) -> void:
	await preload("res://scripts/campaign_qa.gd").new().shot_with_host(h,name)

func select_resolution(size: Vector2i) -> void:
	await h.click_ui("选择分辨率")
	var b=h.find_button(h.display_settings.dropdown,"%d×%d" % [size.x,size.y])
	check(b!=null,"Requested resolution is in the dropdown")
	await h.get_tree().create_timer(.15).timeout
	h.display_settings.popup_scroll.ensure_control_visible(b)
	await h.get_tree().create_timer(.2).timeout
	print("PICK_RECT: ",b.get_global_rect()," scroll ",h.display_settings.popup_scroll.get_global_rect()," value ",h.display_settings.popup_scroll.scroll_vertical)
	await shot("pick-resolution")
	await h.click_target(b)

func run(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.3).timeout
	h.show_settings()
	await h.get_tree().create_timer(.5).timeout
	await shot("settings")
	await h.click_ui("选择分辨率")
	check(is_instance_valid(h.display_settings.dropdown),"Resolution dropdown opens")
	await shot("resolutions")
	var cancel=InputEventKey.new(); cancel.keycode=KEY_ESCAPE; cancel.pressed=true
	h.get_viewport().push_input(cancel,true)
	await h.get_tree().process_frame
	check(h.page=="settings" and not is_instance_valid(h.display_settings.dropdown),"Escape dismisses dropdown before leaving settings")
	await select_resolution(Vector2i(1024,768))
	await h.get_tree().create_timer(.3).timeout
	print("DISPLAY_WINDOW: ",h.get_window().size," selected ",h.preferences.resolution_size)
	check(h.get_window().size==Vector2i(1024,768),"4:3 window applies")
	await h.click_ui("选择抗锯齿"); await shot("antialiasing")
	await h.click_ui("FXAA 标准")
	check(h.preferences.antialiasing==1,"Standard FXAA is selected")
	await h.click_ui("选择抗锯齿"); await h.click_ui("FXAA 精细")
	check(h.preferences.antialiasing==2 and Engine.max_fps==0,"Fine FXAA is selected without a frame cap")
	var saved=h.Preferences.new(); saved.path=h.preferences.path; saved.load_settings()
	check(saved.antialiasing==2 and saved.resolution_size==Vector2i(1024,768),"Display settings persist as dimensions and frame cap")
	await h.click_ui("全屏")
	await h.get_tree().create_timer(.4).timeout
	check(h.get_window().mode==Window.MODE_FULLSCREEN,"Fullscreen applies")
	check(h.get_window().content_scale_mode==Window.CONTENT_SCALE_MODE_VIEWPORT,"Fullscreen resolution controls actual render target")
	var native=h.preferences.native_size(h.get_window().current_screen)
	await verify_fullscreen()
	await h.click_ui("重置设置")
	check(Engine.max_fps==0 and h.preferences.resolution_size==native and h.preferences.fullscreen,"Reset restores native fullscreen defaults")
	await h.click_ui("窗口")
	# Exercise real viewport/input transforms, including non-standard phone and tablet sizes.
	for res in [Vector2i(960,540),Vector2i(1536,864),Vector2i(1440,1080),Vector2i(1920,1440),Vector2i(2304,1440),Vector2i(2560,1440),Vector2i(2560,1600),Vector2i(3840,2160),Vector2i(2712,1220),Vector2i(3440,1440)]:
		h.get_window().size=res
		await h.get_tree().create_timer(.2).timeout
		h.fit(); h.show_settings()
		await h.get_tree().create_timer(.15).timeout
		var bounds=h.root.get_global_transform()*h.content_bounds
		check(bounds.position.x>=-.1 and bounds.position.y>=-.1,"Responsive safe rectangle is inside viewport")
		var displayed=h.get_viewport().get_screen_transform()*h.root.get_global_transform()
		check(is_equal_approx(displayed.get_scale().x,displayed.get_scale().y),"Circular artwork retains its aspect")
		await h.click_ui("选择抗锯齿")
		check(is_instance_valid(h.display_settings.dropdown),"Scaled pointer hits dropdown at "+str(res))
		h.display_settings.close_dropdown()
		await shot("settings-%dx%d" % [res.x,res.y])
		h.new_game(); h.state.mark("parcel"); h.state.mark("puzzle_0"); h.location="archive"; h.close_page()
		await h.click_ui("旧地板")
		await h.puzzle_lab.qa_click("地面1-2")
		check(h.puzzle_lab.m.tile==Vector2i(1,2),"Scaled pointer hits the adjacent floor tile")
		var right=h.puzzle_lab.status.get_global_rect()
		check(Rect2(Vector2.ZERO,h.get_viewport_rect().size).encloses(right),"Upper guidance remains visible")
		await shot("route-%dx%d" % [res.x,res.y])
		h.puzzle_lab.exit_lab()
	h.preferences.mobile_override=true
	h.get_window().size=Vector2i(2400,1080)
	h.preferences.apply(h.get_window()); h.fit(); h.show_settings()
	check(h.find_button(h.display_settings,"窗口")==null,"Mobile removes window modes")
	check(h.find_button(h.display_settings,"选择分辨率")==null,"Mobile removes resolution controls")
	check(h.find_button(h.display_settings,"选择帧率")==null,"Mobile removes frame controls")
	for quality in ["低","中","高"]:
		await h.click_ui("选择画质"); await h.click_ui(quality)
		check(h.get_window().msaa_2d==Viewport.MSAA_DISABLED,"Quality does not request unsupported MSAA")
	for value in [0,50,100]:
		h.display_settings.safe_slider.value=value
		await h.get_tree().create_timer(.2).timeout
		check(h.preferences.safe_margin==value,"Margin slider saves its value")
		await shot("settings-mobile-margin-%d" % value)
	h.audio.shutdown()
	print("DISPLAY_QA_OK: %d checks, resolution dropdown, FXAA, fullscreen, persistence, ten viewport sizes and gameplay input" % checks)
	h.get_tree().quit()

func verify_fullscreen() -> void:
	var native=h.preferences.native_size(h.get_window().current_screen)
	for requested in [Vector2i(3840,2160),Vector2i(2560,1600),Vector2i(2560,1440),Vector2i(2048,1536)]:
		await select_resolution(requested)
		await h.get_tree().create_timer(.4).timeout
		h.fit()
		var viewport=h.get_viewport()
		var mapping=viewport.get_screen_transform(); mapping.origin=Vector2.ZERO
		var presented=mapping*h.root.get_global_transform()
		var bounds=presented*h.content_bounds
		var buffer=viewport.get_texture().get_size()
		print("FULLSCREEN_ACTUAL: requested=",requested," buffer=",buffer," output=",h.get_window().size," stretch=",mapping," coverage=",bounds)
		check(h.get_window().mode==Window.MODE_FULLSCREEN and h.get_window().size==native,"Fullscreen output fills the native monitor")
		check(Vector2i(buffer)==requested and h.get_window().content_scale_size==requested,"Render buffer exactly matches the selected resolution")
		check(bounds.position.length()<1 and bounds.size.distance_to(Vector2(native))<1,"Artwork covers the entire monitor without borders")
		check(is_equal_approx(presented.get_scale().x,presented.get_scale().y),"Final display keeps circles and typography undistorted")
		var button=h.find_button(h.display_settings,"选择抗锯齿")
		var native_point=mapping*button.get_global_transform_with_canvas()*(button.size*.5)
		var move=InputEventMouseMotion.new(); move.position=native_point
		# Deliver a complete native-coordinate tap atomically. Unrelated desktop mouse
		# movement between synthetic down/up events would correctly cancel the tap.
		for pressed in [true,false]:
			viewport.push_input(move.duplicate(),false)
			var event=InputEventMouseButton.new(); event.position=native_point
			event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
			viewport.push_input(event,false)
		check(is_instance_valid(h.display_settings.dropdown),"Native screen-coordinate pointer reaches settings at the selected fullscreen resolution")
		h.display_settings.close_dropdown()
		await RenderingServer.frame_post_draw
		var image=viewport.get_texture().get_image()
		var folder=h.capture_folder if not h.capture_folder.is_empty() else "user://fullscreen-qa"
		check(DirAccess.make_dir_recursive_absolute(folder)==OK,"Capture folder is writable")
		check(image.save_png(folder+"/fullscreen-%dx%d-buffer.png" % [requested.x,requested.y])==OK,"Exact render buffer screenshot saves")
		image.resize(native.x,native.y,Image.INTERPOLATE_CUBIC)
		check(image.save_png(folder+"/fullscreen-%dx%d-presented.png" % [requested.x,requested.y])==OK,"Native presentation screenshot saves")

func run_fullscreen(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.3).timeout
	h.show_settings()
	await h.get_tree().create_timer(.4).timeout
	await h.click_ui("全屏")
	await verify_fullscreen()
	h.audio.shutdown()
	print("FULLSCREEN_QA_OK: %d checks" % checks)
	h.get_tree().quit()

func run_sharpness(host: Control) -> void:
	h=host
	await h.get_tree().create_timer(4.3).timeout
	h.show_settings()
	await h.get_tree().create_timer(.4).timeout
	check(h.FONT.get_font_name().contains("HarmonyOS Sans"),"All labels and custom buttons use HarmonyOS Sans")
	check(not h.FONT.multichannel_signed_distance_field and h.FONT.antialiasing==TextServer.FONT_ANTIALIASING_GRAY,"Outline rasterization with grayscale antialiasing avoids MSDF contour spikes")
	await h.click_ui("全屏")
	await verify_fullscreen()
	await h.click_ui("窗口")
	for requested in [Vector2i(3840,2160),Vector2i(2560,1600),Vector2i(2560,1440),Vector2i(1920,1080),Vector2i(1536,864),Vector2i(1440,1080),Vector2i(960,540)]:
		await select_resolution(requested)
		await h.get_tree().create_timer(.5).timeout
		var window=h.get_window()
		var buffer=h.get_viewport().get_texture().get_size()
		print("WINDOW_ACTUAL: selected=",requested," client=",window.size," buffer=",buffer," os_client=",DisplayServer.window_get_size(window.get_window_id()))
		check(h.FONT.oversampling>=maxf(h.root.scale.x,h.root.scale.y),"Glyph raster density covers the actual UI transform")
		check(window.mode==Window.MODE_WINDOWED and window.size==requested,"Window client area exactly matches the requested resolution")
		check(DisplayServer.window_get_size(window.get_window_id())==requested and Vector2i(buffer)==requested,"OS window client and render buffer match")
		await shot("window-%dx%d" % [requested.x,requested.y])
		check(h.display_settings.actual_label.text.contains("%d×%d" % [requested.x,requested.y]),"Options show measured dimensions and version")
	h.audio.shutdown()
	print("SHARPNESS_QA_OK: %d checks" % checks)
	h.get_tree().quit()
