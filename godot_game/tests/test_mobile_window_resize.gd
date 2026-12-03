extends SceneTree
var h: Control
var checks=0
var failed=false
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failed=true; push_error(message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	root.mode=Window.MODE_WINDOWED
	h.preferences.mobile_override=true; h.preferences.safe_margin=0
	h.preferences.apply(root); root.size=Vector2i(1280,720)
	await create_timer(5).timeout
	h.rain=h.RainChapter.new(h); h.rain.start(true)
	h.rain.opening.request_skip(); h.rain.opening.request_skip()
	await create_timer(1).timeout
	for margin in [0,100]:
		h.preferences.safe_margin=margin
		for pixels in [Vector2i(1920,1080),Vector2i(960,540),Vector2i(480,270),Vector2i(900,1200),Vector2i(2400,1080),Vector2i(1280,960),Vector2i(1280,720)]:
			root.size=pixels
			await create_timer(.45).timeout
			h.fit()
			check(root.content_scale_size==root.size,"Pixel buffer follows native surface "+str(pixels))
			check(h.size.is_equal_approx(Vector2(root.size)),"Root clip follows native surface")
			h.rain.show("room"); await create_timer(.45).timeout
			if is_instance_valid(h.rain.tutorial): h.rain.tutorial.dismiss()
			var button=h.find_button(h.root,"翻看寄存单")
			check(button!=null,"Room hotspot survives resize")
			if button:
				var at=button.get_global_transform_with_canvas()*button.center_point()
				check(h.safe_viewport_rect.has_point(at),"Touch target stays in safe viewport")
				var down=InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=at
				root.push_input(down,true)
				var up=InputEventScreenTouch.new(); up.index=0; up.position=at; root.push_input(up,true)
				await create_timer(.45).timeout
				check(h.rain.view=="ledger","Touch opens visual object at resized coordinates")
			if pixels==Vector2i(480,270) or pixels==Vector2i(900,1200):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/music-revision/mobile-%dx%d-safe%d.png"%[pixels.x,pixels.y,margin])
	h.preferences.mobile_override=false
	root.content_scale_size=Vector2i(1920,1080); root.size=Vector2i(1280,720)
	await create_timer(.3).timeout
	check(root.content_scale_size==Vector2i(1920,1080),"Desktop chosen rendering resolution is preserved")
	h.audio.shutdown(); h.music.shutdown(); h.queue_free()
	await create_timer(.3).timeout
	print("MOBILE_RESIZE: ",checks," checks, ","FAILED" if failed else "OK")
	quit(1 if failed else 0)
