extends SceneTree
var host: Control
var checks=0
const OUT="E:/LoseToLoop/playtest/rebuild/onboarding-"
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: push_error("FEEDBACK_V5: "+message); quit(1)
func shot(name: String) -> void:
	await host.await_idle(); await create_timer(.45).timeout; await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(OUT+name+".png")
func click(caption: String) -> void:
	await host.click_ui(caption); await host.await_idle(); await create_timer(.25).timeout
func run() -> void:
	await process_frame
	host=preload("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	host.preferences.fullscreen=false;host.preferences.set_resolution(Vector2i(1280,720));host.preferences.apply(root)
	await create_timer(4.5).timeout
	host.new_game(); await shot("intro")
	check(host.rain.view=="intro" and host.rain.model.opening_beat==0,"Fresh game begins inside the five-shot story prologue")
	var opening=host.rain.opening
	check(opening.cue.text=="点击屏幕继续" and opening.auto_button.words,"First shot explains the drawn controls")
	opening.capture_mode=true; opening.elapsed=3; opening.auto_play=false; opening.last_input_msec=-1000; opening.request_next(); opening.capture_mode=false
	await create_timer(.8).timeout; await shot("intro-parcel")
	check(host.rain.model.opening_beat==1 and not opening.cue.visible and not opening.auto_button.words,"Later shots use icons without repeating the tap instruction")
	opening.request_skip(); opening.request_skip(); await create_timer(1.6).timeout; await shot("focus")
	check(host.rain.model.has("intro_seen"),"Opening is acknowledged and saved")
	check(host.rain.guide.get_meta("source_copy")==preload("res://scripts/ui/chapter_copy.gd").clean(host.rain.model.objective()),"Guide hands control to the parcel, with punctuation cleanup")
	if host.rain.controls_teaching:
		await click("操作与回顾"); await click("知道了")
	host.rain.tutorial.dismiss()
	await click("查看书架"); await shot("shelf-locked")
	check(not host.rain.model.has("score"),"Early shelf visit never grants score")
	check(host.find_button(host.root,"先看纸包")!=null,"Early shelf offers a relevant return action")
	var original=host.rain.model.books.duplicate()
	await click("查看书脊0")
	check(not host.rain.feedback.text.is_empty(),"Locked shelf responds to investigation")
	host.rain.swap_books(0,1)
	check(host.rain.model.books==original and not host.rain.busy,"Locked shelf cannot swap or animate")
	await click("先看纸包"); await click("拿起湿纸包裹");await click("分步操作")
	for action in ["拉出绳头","抽掉绳圈","掀开湿纸"]: await click(action)
	await click("木盒")
	await shot("box")
	check(host.rain.art.pixel_captions.any(func(c): return c.value=="Do" and c.at.x>300 and c.at.y>250),"Box note caption follows its world transform")
	await click("重听第一张");await create_timer(6.3).timeout
	check(not host.rain.listening and host.rain.model.has("melody"),"Playback finishes at the actual phrase end")
	check(host.FONT.get_font_name().contains("HarmonyOS"),"HarmonyOS face is active")
	for note in host.rain.model.MELODY: host.rain.model.tap(note)
	host.rain.model.try_box()
	host.rain.show("shelf");await shot("shelf-key")
	check(host.find_button(host.root,"去开旧柜")!=null,"Key acquired redirects to locked cabinet")
	await click("去开旧柜");await click("用钥匙打开");await click("带谱纸看书架");await shot("shelf-unlocked")
	check(host.rain.model.has("score"),"Score appears only after cabinet unlock")
	host.rain.swap_books(0,1);await create_timer(.7).timeout
	check(host.rain.model.books!=original,"Unlocked book swapping remains functional")
	host.rain.show("room");host.preferences.set_resolution(Vector2i(1440,1080));host.preferences.apply(root);await shot("4x3")
	host.preferences.set_resolution(Vector2i(2340,1080));host.preferences.apply(root);await shot("wide")
	print("FEEDBACK_V5_OK: ",checks," checks")
	host.music.shutdown(); host.audio.shutdown(); host.free()
	await process_frame; await process_frame; await create_timer(.2).timeout
	quit()
