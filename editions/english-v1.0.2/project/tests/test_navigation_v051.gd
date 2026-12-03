extends SceneTree
var h: Control
const OUT="E:/LoseToLoop/playtest/v051-navigation/"
var checks=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: push_error(message); quit(1)
func shot(name: String) -> void:
	await h.await_idle(); await create_timer(.3).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT)
	h.get_viewport().get_texture().get_image().save_png(OUT+name+".png")
func click(caption: String) -> void:
	await h.click_ui(caption); await h.await_idle(); await create_timer(.25).timeout
func key(code: Key) -> void:
	var e=InputEventKey.new(); e.keycode=code; e.pressed=true; root.push_input(e,true)
	await process_frame
	e=InputEventKey.new(); e.keycode=code; e.pressed=false; root.push_input(e,true)
	await h.await_idle(); await process_frame
func run() -> void:
	await process_frame; h=current_scene
	if h==null:
		h=preload("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	# Seed a returning-player save so the splash must reach the title.
	var seed=preload("res://scripts/rain_state.gd").new()
	seed.path="user://rain_chapter_v1.json"
	seed.flags={"intro_seen":true,"lifted":true,"parcel":true}
	seed.view="room"; seed.save()
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	h.preferences.pixel_scene=false; h.preferences.interaction_hints=true
	h.preferences.reduced_motion=false; h.preferences.save_settings()
	await create_timer(5).timeout
	check(h.page=="title","Splash reaches title with an existing save")
	check(h.title_reveal!=null,"Splash schedules title fade-in")
	h.new_game(); await h.await_idle()
	if h.rain and h.rain.view=="intro":
		h.rain.opening.request_skip(); h.rain.opening.request_skip()
		await create_timer(1.6).timeout
	if h.rain and h.rain.controls_teaching:
		await click("知道了")
	if is_instance_valid(h.rain.tutorial) and h.rain.tutorial.active:
		h.rain.tutorial.dismiss()
	await shot("01-room-guided")
	check(h.find_button(h.root,"拿起湿纸包裹").discoverable,"First target visible without hover")
	await h.click_target(h.rain.hint_button); check(not h.preferences.interaction_hints,"Hints button turns cues off")
	await h.await_idle(); await h.click_target(h.rain.hint_button); check(h.preferences.interaction_hints,"Hints button turns cues on")
	await key(KEY_TAB); check(not h.preferences.interaction_hints,"Tab works after tutorials are dismissed")
	await key(KEY_TAB); check(h.preferences.interaction_hints,"Tab restores cues")
	await click("拿起湿纸包裹"); await click("分步操作")
	for step in ["拉出绳头","抽掉绳圈","掀开湿纸"]: await click(step)
	check(h.rain.model.has("parcel"),"Current parcel steps open the package")
	await click("木盒"); check(h.rain.view=="box","Entered nested box")
	await create_timer(.45).timeout
	await click("返回上一层"); check(h.rain.view=="parcel","Back preserves parent parcel")
	await create_timer(.45).timeout
	await click("木盒"); await create_timer(1.2).timeout
	if is_instance_valid(h.rain.tutorial) and h.rain.tutorial.active: h.rain.tutorial.dismiss()
	await key(KEY_ESCAPE); await create_timer(.45).timeout
	check(h.rain.view=="parcel","Escape returns one level after the transition settles")
	await click("返回柜台"); await create_timer(.45).timeout
	check(h.rain.view=="room","Parcel returns to the room")
	await click("选项设置"); check(h.page=="settings","Settings opens from the room")
	var p=h.settings_preferences
	var reduced=h.preferences.reduced_motion
	var reduce_button=h.find_button(p,"减少动态")
	check(reduce_button!=null,"Current settings exposes the reduced-motion switch")
	if reduce_button:
		await h.click_target(reduce_button)
		check(h.preferences.reduced_motion!=reduced,"Settings switch changes the live preference")
	var saved=preload("res://scripts/preferences.gd").new(); saved.load_settings()
	check(saved.interaction_hints==h.preferences.interaction_hints,"Navigation preferences persist")
	await h.click_target(h.find_button(h.overlay,"返回")); await create_timer(.3).timeout
	check(h.page=="rain_room","Settings returns to the same room")
	h.preferences.mobile_override=true; h.preferences.safe_margin=100
	h.preferences.apply(root); h.fit(); await create_timer(.35).timeout
	h.rain.show("box"); await create_timer(.4).timeout
	var back=h.find_button(h.root,"返回上一层")
	check(back!=null and h.safe_viewport_rect.encloses(back.get_global_rect()),"Back remains inside mobile safe area")
	h.preferences.reduced_motion=true
	await h.click_target(back); await create_timer(.2).timeout
	check(not h.carry.busy,"Reduced motion returns without leaving a blocked transition")
	print("NAVIGATION_V051_OK: ",checks," checks")
	h.audio.shutdown(); quit()
