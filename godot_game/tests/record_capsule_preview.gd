extends "res://tests/test_capsule_controls.gd"

func run() -> void:
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host); await settle()
	host.test_mode=true; host.preferences.path="user://capsule-preview.cfg"
	host.preferences.rewind_learned=false; host.preferences.rewind_words_seen=false
	host.preferences.reduced_motion=false; host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://capsule-preview.json"; c.show("room"); await settle()
	await create_timer(1.5).timeout
	await click(controls().toggle_button); await create_timer(3.0).timeout
	await click(controls().teaching_done); await create_timer(.8).timeout
	await click(controls().toggle_button); await create_timer(1.8).timeout
	await click(controls().toggle_button); await create_timer(.8).timeout
	c.model.flags={"lifted":true,"parcel":true,"melody":true}; c.model.tutorials["melody"]=0
	c.show("box"); await settle(); c.rewind.reset(c)
	await click(host.find_button(host.root,"敲这块木片")); await create_timer(.7).timeout
	await click(controls().toggle_button); await create_timer(1.0).timeout
	await click(controls().undo_button); await create_timer(1.0).timeout
	await click(controls().redo_button); await create_timer(1.0).timeout
	await click(controls().review_button); await create_timer(2.0).timeout
	await click(host.find_button(host.root,"回到当前")); await create_timer(.7).timeout
	await click(controls().toggle_button); await create_timer(1.5).timeout
	print("CAPSULE_PREVIEW_OK")
	host.audio.shutdown(); host.queue_free(); host=null; c=null; await settle(); quit()
