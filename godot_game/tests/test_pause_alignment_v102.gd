extends SceneTree
var h: Control
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(why)
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	await create_timer(5).timeout
	h.test_mode=true; h.preferences.path="user://pause_alignment.cfg"
	h.preferences.fullscreen=false; h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.clear(h.overlay)
	var c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://pause_alignment.json"
	c.model.flags={"tag":true,"filed":true}
	for language in ["zh","en"]:
		Localization.set_language(language)
		for resolution in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2608,1200)]:
			h.preferences.set_resolution(resolution); h.preferences.apply(root); h.fit()
			for view in ["climax","overload"]:
				if view=="climax": c.model.climax.stage="heartbeat"
				else: c.model.overload.stage="heartbeat"
				c.show(view)
				var screen=c.climax_screen if view=="climax" else c.overload_screen
				screen.paused=true; screen.rebuild()
				await process_frame; await process_frame
				var caption: Label=null
				for node in screen.ui.get_children():
					if node is Label and node.text.replace("\n","")==Localization.tr_text("已暂停，进度已保存").replace("\n",""): caption=node
				var resume=h.find_button(screen.ui,"继续这段记忆")
				check(is_instance_valid(caption) and is_instance_valid(resume),"Pause controls exist: "+view+language)
				if caption and resume:
					check(caption.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER,"Pause caption centers its actual text")
					check(is_equal_approx(caption.get_rect().get_center().x,resume.get_rect().get_center().x),"Pause caption and resume share a vertical centerline")
					check(is_equal_approx(resume.get_rect().get_center().x,640.0),"Pause group centers in scene")
				if language=="zh" and resolution==Vector2i(1920,1080):
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/release-polish-v101/pause-aligned-"+view+".png")
				screen.stop_audio()
	h.music.shutdown(); h.audio.shutdown(); c.stop()
	h.rain=null; h.queue_free()
	await create_timer(.3).timeout
	c.host=null; c=null
	await create_timer(.2).timeout
	print("PAUSE_ALIGNMENT_V102: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
