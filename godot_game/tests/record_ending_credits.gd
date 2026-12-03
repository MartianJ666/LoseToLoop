extends "res://tests/record_store_gameplay.gd"

func run() -> void:
	h=load("res://scenes/main.tscn").instantiate()
	h.ending_demo_mode=true; h.ending_demo_resolution=Vector2i(1920,1080)
	root.add_child(h); current_scene=h
	await rest(.3)
	var launcher=h.overlay.get_child(h.overlay.get_child_count()-1)
	launcher.launch("parcel"); chapter=h.rain
	chapter.model.door.stage="outside"; chapter.model.door.beat=4
	chapter.show("door")
	await rest(3.0)
	# Record the actual automatic departure -> roll -> title, without seeking.
	var deadline=Time.get_ticks_msec()+240000
	while h.page!="title" and Time.get_ticks_msec()<deadline: await process_frame
	require(h.page=="title","Credits must return to the main menu on their own")
	await rest(2.8)
	print("CREDITS_MOVIE_OK: automatic departure, logos, full roll, final line, blackout and title fade")
	h.audio.shutdown(); h.music.shutdown(); quit()
