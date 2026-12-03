extends SceneTree
const OUT="E:/LoseToLoop/playtest/v052-composition/"
var host: Control
var checks=0
var failures=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)

func shot(name: String) -> void:
	await create_timer(.2).timeout
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(OUT+name+".png")

func set_screen(pixels: Vector2i,mobile: bool,margin: int) -> void:
	host.preferences.mobile_override=mobile
	host.preferences.safe_margin=margin
	host.preferences.fullscreen=false
	host.preferences.set_resolution(pixels)
	root.mode=Window.MODE_WINDOWED
	root.size=pixels
	root.content_scale_size=pixels
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	await process_frame; await process_frame
	host.fit()
	await process_frame
	check(root.size==pixels,"Window uses requested test resolution")

func check_scene() -> void:
	var canvas=Rect2(Vector2.ZERO,Vector2(1280,720))
	for child in host.overlay.get_children():
		if not child is Control or not child.has_meta("layout_base"): continue
		var base: Rect2=child.get_meta("layout_base")
		if child is Label or child is Button:
			check(child.position.is_equal_approx(base.position),"Scene text and buttons remain with artwork: "+str(child.name))
			check(host.safe_viewport_rect.grow(1).encloses(child.get_global_rect()),"Scene controls avoid screen cutouts: "+str(child.name))
	check(canvas.encloses(Rect2(host.rain.guide.position,host.rain.guide.size)),"Guide stays inside illustrated canvas")
	check(host.rain.guide.position==Vector2(840,54),"Guide does not drift into aspect margins")

func click(caption: String,touch: bool=false) -> void:
	var button=host.find_button(host.root,caption)
	check(button!=null,"Interactive target exists: "+caption)
	if button==null: return
	var point=button.get_global_rect().get_center()
	if touch:
		var press=InputEventScreenTouch.new(); press.index=0; press.position=point; press.pressed=true
		Input.parse_input_event(press); await process_frame
		var release=InputEventScreenTouch.new(); release.index=0; release.position=point; release.pressed=false
		Input.parse_input_event(release)
	else:
		await host.click_ui(caption)
	await process_frame; await host.await_idle(); await process_frame

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	await process_frame
	host=preload("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await create_timer(5).timeout
	host.preferences.reduced_motion=true; host.preferences.pixel_scene=false
	host.preferences.interaction_hints=true
	host.new_game(); await host.await_idle()
	var layouts=[
		[Vector2i(1920,1080),false,0,"desktop-16x9"],
		[Vector2i(2347,1080),true,0,"phone-reference"],
		[Vector2i(2400,1080),true,0,"phone-20x9"],
		[Vector2i(2400,1080),true,100,"phone-safe100"],
		[Vector2i(1440,1080),true,0,"tablet-4x3"],
		[Vector2i(1440,1080),true,100,"tablet-4x3-safe100"],
		[Vector2i(1920,1200),true,0,"tablet-16x10"],
		[Vector2i(2712,1220),true,50,"tablet-irregular"],
	]
	for item in layouts:
		await set_screen(item[0],item[1],item[2])
		host.rain.show("room"); await process_frame
		check_scene(); await shot(item[3]+"-room")
		await click("拿起湿纸包裹",item[1])
		check(host.rain.view=="parcel","Pointer/touch still reaches illustrated parcel")
		await click("拆开包裹",item[1])
		check(host.rain.model.has("parcel"),"Parcel interaction completes after aspect resize")
		await click("木盒",item[1])
		check_scene(); await shot(item[3]+"-box")
		await click("返回上一层",item[1])
		check(host.rain.view=="parcel","Nested return is accessible with safe margins")
		await click("返回柜台",item[1])
		# Restore a fresh chapter before the next aspect, without resetting layout.
		host.new_game(); await host.await_idle()
	# Inspect other backgrounds at the two most different aspect ratios.
	for item in [layouts[1],layouts[4]]:
		await set_screen(item[0],item[1],item[2])
		# Only visual fixtures use direct model state. Input checks above start fresh.
		for flag in ["lifted","parcel","box","score","shelf","second","repaired","joined"]:
			host.rain.model.mark(flag)
		for view in ["shelf","repair","player","memory","notes"]:
			host.rain.show(view); await process_frame
			check(host.rain.view==view and host.rain.art.mode==view,"Visual fixture reaches requested scene: "+view)
			check_scene(); await shot(item[3]+"-"+view)
		await click("选项设置",true)
		check(host.page=="settings","Settings still opens after scene layout")
		await shot(item[3]+"-settings")
		await click("返回",true)
		check(host.page.begins_with("rain_"),"Settings restores scene composition")
		check_scene()
	host.audio.shutdown()
	print("COMPOSITION_V052_", "OK" if failures==0 else "FAILED", ": ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
