extends SceneTree
var h: Control
var checks=0
var failures=0
func check(value: bool,message: String) -> void:
	checks+=1
	if not value: failures+=1; push_error(message)
func _initialize() -> void: call_deferred("run")
func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/music-revision/"+label+".png")
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h; h.test_mode=true
	h.preferences.fullscreen=false; h.preferences.reduced_motion=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	await create_timer(4.8).timeout
	h.rain=h.RainChapter.new(h); h.rain.start(true)
	h.rain.opening.request_skip(); h.rain.opening.request_skip(); await create_timer(.8).timeout
	for pixels in [Vector2i(2400,1080),Vector2i(1280,960)]:
		h.preferences.set_resolution(pixels); h.preferences.apply(root)
		await create_timer(.35).timeout; h.fit()
		h.rain.model.tutorials.erase("explore"); h.rain.model.flags.erase("lifted"); h.rain.model.flags.erase("parcel")
		h.rain.show("room"); await create_timer(.35).timeout
		var tutorial=h.rain.tutorial
		check(tutorial.active,"First interaction tutorial is visible")
		await shot("tutorial-mask-%dx%d"%[pixels.x,pixels.y])
		var after=root.get_texture().get_image()
		tutorial.visible=false; await process_frame; await RenderingServer.frame_post_draw
		var before=root.get_texture().get_image()
		var b: Rect2=h.content_bounds
		var samples=[Vector2(b.position.x+10,320),Vector2(b.end.x-10,320)] if pixels.x>pixels.y*1.8 else [Vector2(640,b.position.y+10),Vector2(640,b.end.y-10)]
		for point in samples:
			var p=Vector2i(h.root.get_global_transform_with_canvas()*point)
			var a=after.get_pixelv(p); var o=before.get_pixelv(p)
			var expected=o.lerp(Color(.025,.035,.035),.57)
			var error=maxf(absf(a.r-expected.r),maxf(absf(a.g-expected.g),absf(a.b-expected.b)))
			print("VEIL_PIXEL ",point," actual=",a," expected=",expected," error=",error)
			check(error<.035,"Tutorial veil composites across expanded border "+str(point))
		tutorial.visible=true; tutorial.dismiss()
		var scrim=preload("res://scripts/ui/viewport_scrim.gd").new(); scrim.host=h; scrim.color=Color(0,0,0,.72); h.overlay.add_child(scrim)
		await process_frame; await process_frame
		check(scrim.get_rect().is_equal_approx(b),"Modal veil covers exact expanded scene")
		scrim.queue_free()
		# State change while a transition snapshot exists cannot leave the old view.
		h.dispatch(func(): h.rain.show("ledger"),Vector2(1160,548)); await create_timer(.4).timeout
		check(not h.carry.visible and not h.carry.busy,"Transition fully clears")
	h.audio.shutdown(); h.music.shutdown(); h.queue_free(); await create_timer(.25).timeout
	print("SCRIM_COVERAGE: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
