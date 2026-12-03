extends SceneTree
const OUT="E:/LoseToLoop/playtest/safe-margin-slider/"
var host: Control
var checks=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool, reason: String) -> void:
	checks+=1
	if not ok: failures.append(reason)
func swipe(from: Vector2, to: Vector2) -> void:
	var down=InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=from
	Input.parse_input_event(down); await process_frame
	for i in range(1,9):
		var drag=InputEventScreenDrag.new(); drag.index=0; drag.position=from.lerp(to,i/8.0); drag.relative=(to-from)/8
		Input.parse_input_event(drag); await create_timer(.02).timeout
	var up=InputEventScreenTouch.new(); up.index=0; up.position=to; Input.parse_input_event(up)
	await create_timer(.2).timeout
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await create_timer(4.8).timeout
	host.preferences.path="user://safe-margin-slider.cfg"
	for target in [Vector2i(2608,1200),Vector2i(1440,1080)]:
		root.size=target; host.preferences.mobile_override=true; host.preferences.safe_margin=0
		host.fit(); host.show_settings(); await create_timer(.3).timeout
		var display=host.display_settings
		var slider=display.safe_slider
		check(slider is HSlider,"Mobile safe area uses a slider")
		check(slider.min_value==0 and slider.max_value==100 and slider.step==1,"Integer 0–100 range")
		var volume=host.settings_preferences.volume_slider
		check(slider.size.is_equal_approx(volume.size),"Safe area and volume rails have identical dimensions")
		check(slider.get_theme_stylebox("grabber_area").bg_color==volume.get_theme_stylebox("grabber_area").bg_color,"Same volume rail styling")
		for value in [43,0,100]:
			slider.value=value; await process_frame
			check(host.preferences.safe_margin==value and display.safe_value.text==str(value),"Value and preview update: "+str(value))
			var saved=host.Preferences.new(); saved.path=host.preferences.path; saved.load_settings()
			check(saved.safe_margin==value,"Safe area persists: "+str(value))
		slider.value=50; await process_frame
		var page=host.settings_page
		var start=slider.get_global_transform_with_canvas()*(slider.size*.5)
		await swipe(start,start-Vector2(0,160))
		check(slider.value==50,"Vertical swipe does not change the safe area")
		check(page.scroll.scroll_vertical>20,"Vertical swipe still scrolls the settings page")
		page.scroll.velocity=0; page.scroll.scroll_vertical=0; slider.value=0; await create_timer(.1).timeout
		start=slider.get_global_transform_with_canvas()*Vector2(10,20)
		var end=slider.get_global_transform_with_canvas()*Vector2(slider.size.x+24,20)
		await swipe(start,end)
		check(slider.value>=95,"Horizontal native touch adjusts the safe area")
		check(page.scroll.scroll_vertical==0,"Horizontal safe-area drag does not scroll the page")
		check(not is_instance_valid(display.dropdown),"Safe-area editing never opens a popup")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+"safe-slider-%dx%d-%s.png"%[target.x,target.y,Localization.language])
	host.music.shutdown(); host.audio.shutdown(); host.queue_free(); await create_timer(.2).timeout
	for failure in failures: print("SAFE_SLIDER_ISSUE ",failure)
	print("SAFE_MARGIN_SLIDER: ",checks," checks, ",failures.size()," issues")
	quit(1 if failures else 0)
