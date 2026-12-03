extends "res://tests/test_floating_controls.gd"

func mouse_down(at: Vector2, down: bool) -> void:
	var motion=InputEventMouseMotion.new(); motion.position=host.root.get_global_transform_with_canvas()*at; root.push_input(motion,true)
	var e=InputEventMouseButton.new(); e.position=motion.position; e.button_index=MOUSE_BUTTON_LEFT; e.pressed=down; root.push_input(e,true)
	await process_frame
func demonstration_drag(target: Vector2) -> void:
	var from=controls().capsule.position+Vector2(24,24)
	await mouse_down(from,true); await create_timer(.65).timeout
	for i in range(1,76):
		var u=i/75.0; var at=from.lerp(target,u*u*(3-2*u))
		var e=InputEventMouseMotion.new(); e.position=host.root.get_global_transform_with_canvas()*at; e.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(e,true); await process_frame
	await mouse_down(target,false); await create_timer(1).timeout
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); await settle()
	host.test_mode=true; host.preferences.path="user://floating-preview.cfg"
	host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true; host.preferences.rewind_anchor=Vector2(-1,-1)
	host.preferences.fullscreen=false; host.preferences.reduced_motion=false
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://floating-preview.json"; c.model.flags={"tag":true,"lifted":true}
	for i in range(5): c.model.climax.listen(i); c.model.climax.remember(i,i)
	c.show("climax"); await settle(); c.rewind.reset(c)
	await click(c.climax_screen.recording_cards[2])
	var photo=c.climax_screen.ui.get_children().filter(func(n): return n is Button and n.get_meta("photo_slot",-1)==0)[0]
	await click(photo); await create_timer(.7).timeout
	await demonstration_drag(Vector2(36,590))
	await click(controls().toggle_button); await create_timer(1.2).timeout
	await click(controls().undo_button); await create_timer(.8).timeout
	await click(controls().redo_button); await create_timer(.8).timeout
	await click(controls().toggle_button); await create_timer(.7).timeout
	await demonstration_drag(Vector2(1220,170))
	await click(controls().toggle_button); await create_timer(1.6).timeout
	await click(controls().toggle_button); await create_timer(1).timeout
	print("FLOATING_PREVIEW_OK")
	host.audio.shutdown(); host.queue_free(); host=null; c=null; await settle(); quit()
