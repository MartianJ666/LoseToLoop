extends SceneTree
const Rain=preload("res://scripts/rain_chapter.gd")
const OUT="E:/LoseToLoop/playtest/visual-transitions-v100/"
var host: Control
func _initialize() -> void: call_deferred("run")
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await process_frame
	host.test_mode=true; host.preferences.path="user://qa_memory_render.cfg"
	host.preferences.fullscreen=false; host.preferences.reduced_motion=false
	host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true
	host.preferences.set_resolution(Vector2i(1920,1080)); host.preferences.apply(root)
	host.music.shutdown(); host.music.set_process(false)
	host.clear(host.overlay)
	var chapter=Rain.new(host); host.rain=chapter; host.rain_active=true; host.started=true
	chapter.model.path="user://qa_memory_render.json"
	chapter.model.flags={"tag":true,"filed":true}
	chapter.model.tutorials["overload_routing"]=1
	chapter.model.overload.stage="heartbeat"; chapter.model.overload.taps=0
	chapter.show("overload")
	var screen=chapter.overload_screen
	screen.capture_mode=true; screen.paused=false; screen.resume_required=false; screen.rebuild()
	for _i in range(10): await process_frame
	for frame in range(600):
		if frame in [30,105,180]:
			# Use the actual button input path, including release/focus styling.
			var button: Button=screen.pulse_button
			var point=button.get_global_transform_with_canvas()*button.size*.5
			var down=InputEventMouseButton.new(); down.position=point; down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true
			host.get_viewport().push_input(down,true)
			var up=down.duplicate(); up.pressed=false; host.get_viewport().push_input(up,true)
		screen.paused=false; screen.capture_mode=false; screen._process(1.0/60.0); screen.capture_mode=true
		await process_frame
		if frame in [45,75,181,196,480,520,550]:
			await RenderingServer.frame_post_draw
			var image=host.get_viewport().get_texture().get_image()
			image.save_png(OUT+"frame-%03d.png"%frame)
			print("MEMORY_RENDER_FRAME ",frame," stage=",screen.state.stage," phase=",screen.stage_clock)
	if screen.state.stage!="routing":
		push_error("Rendered input did not reach routing"); quit(1); return
	assert(host.carry.texture==null,"No screenshot-carry image retained after sequence")
	# Exercise the related first recollection sequence using the same native renderer.
	chapter.model.climax.stage="reveal"; chapter.model.climax.taps=3; chapter.show("climax")
	screen=chapter.climax_screen; screen.capture_mode=true; screen.paused=false; screen.rebuild()
	screen.stage_clock=5.4; screen.queue_redraw()
	for _i in range(5): await process_frame
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(OUT+"first-climax-fade.png")
	host.audio.shutdown(); host.music.shutdown(); screen.stop_audio()
	await process_frame; await process_frame
	print("MEMORY_RENDER_OK: 1080p60, mouse press/release, automatic reveal, exit, related scene")
	quit()
