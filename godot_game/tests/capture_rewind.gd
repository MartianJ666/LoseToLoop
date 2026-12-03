extends SceneTree
const OUT="E:/LoseToLoop/playtest/v070/rewind/"
var host: Control
var c: RefCounted
func _initialize() -> void: call_deferred("run")
func settle() -> void:
	for i in range(8): await process_frame
func shot(id: String) -> void:
	await settle(); await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png(OUT+id+".png"); print("REWIND_CAPTURE ",id," ",img.get_size())
func controls() -> Control:
	return host.overlay.get_children().filter(func(n): return n.get_script()==preload("res://scripts/ui/rewind_controls.gd")).back()
func click(b: Button, touch: bool=false) -> void:
	var at=b.get_global_transform_with_canvas()*(b.size*.5)
	for pressed in [true,false]:
		if touch:
			var event=InputEventScreenTouch.new(); event.index=0; event.pressed=pressed; event.position=at
			Input.parse_input_event(event)
		else:
			var event=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.position=at
			root.push_input(event,true)
		await settle()
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); await settle()
	host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true; host.test_mode=true; host.preferences.reduced_motion=true
	host.preferences.fullscreen=false; host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://qa_rewind_capture.json"; c.model.flags={"lifted":true,"parcel":true,"melody":true}
	c.model.tutorials["melody"]=2; c.show("box"); await settle()
	c.rewind.reset(c); c.tap_face(); await settle()
	await click(controls().toggle_button)
	await click(controls().undo_button)
	assert(c.model.knock.is_empty(),"Mouse undo works through tutorial input layer")
	await click(controls().redo_button,true)
	assert(c.model.knock==[0],"Touch redo works through tutorial input layer")
	var key=InputEventKey.new(); key.keycode=KEY_Z; key.pressed=true; key.ctrl_pressed=true
	root.push_input(key,true); await settle()
	assert(c.model.knock.is_empty(),"Ctrl+Z works during tutorial")
	key.keycode=KEY_Y; root.push_input(key,true); await settle()
	assert(c.model.knock==[0],"Ctrl+Y restores the undone note")
	await shot("01-box-controls")
	var progress=c.model.tutorials.duplicate(true)
	await click(c.tutorial.previous_step,true)
	assert(c.model.tutorials==progress,"Previous tutorial page never changes progress")
	assert(c.tutorial.current.title=="敲击发音","Previous tutorial page is readable")
	await shot("02-tutorial-previous")
	controls().open_review(); await shot("03-text-previous"); controls().close_review()
	c.model.flags["second"]=true; c.model.flags["loosened"]=true; c.model.clean_seams=[true,true,true,true,true,true]
	for resolution in [Vector2i(1280,720),Vector2i(1440,1080),Vector2i(1920,864)]:
		host.preferences.set_resolution(resolution); host.preferences.apply(root); await settle()
		c.model.tutorials["assemble"]=1; c.show("repair"); await settle()
		assert(c.tutorial.card_box.end.y<=630,"Tutorial stays above navigation")
		await shot("04-repair-%dx%d" % [resolution.x,resolution.y])
	c.show("intro"); await settle(); c.opening.capture_mode=true
	c.opening.beat=2; c.opening.elapsed=3; c.opening.fade=0; c.opening.request_previous()
	assert(c.opening.beat==1 and c.opening.subtitle.text==c.opening.LINES[1],"Opening previous restores scene and line")
	await shot("05-opening-previous")
	host.audio.shutdown(); quit()
