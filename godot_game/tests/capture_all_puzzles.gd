extends "res://tests/test_repair_ui.gd"
const DEST="E:/LoseToLoop/playtest/v0.9.5/all-puzzles/screens/"
func shot(id: String) -> void:
	await settle(); audit(h.overlay)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(DEST+id+".png")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(DEST)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true; h.preferences.mobile_override=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	var cases=["01-parcel","02-photo","03-box","04-shelf","05-clean","06-assemble","07-sync","08-steps","09-npc","10-bell","11-recordings","12-tracks","13-heartbeat","14-choose","15-unwrap","16-rings","17-needle","18-second-heartbeat","19-routing","20-etch","21-seal","22-order","23-spacing","24-focus","25-origin","26-door"]
	for id in cases:
		c.model=preload("res://scripts/rain_state.gd").new(); c.model.path="user://all_puzzle_capture.json"
		c.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"shelf":true,"second":true,"loosened":true,"repaired":true,"low":true,"high":true,"joined":true,"route_heard":true,"door":true,"memory_exchange":true,"returned":true,"tag":true}
		for key in ["parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag"]: c.model.tutorials[key]=99
		for key in ["rings","routing","etch","unwrap"]: c.model.tutorials["overload_"+key]=1
		c.model.tutorials.door_door=1
		c.model.pieces=[0,1,2,3,4,5]; c.model.rotations=[0,0,0,0,0,0]
		c.selected_piece=-1; c.selected_book=-1; c.route_preview=-1; c.cleaning=false; c.photo_back=false
		var view="room"
		match id:
			"01-parcel": c.model.flags.erase("parcel"); view="parcel"
			"02-photo": view="photo"
			"03-box": c.model.flags.erase("box"); c.model.knock=[0,1,0]; view="box"
			"04-shelf": c.model.flags.erase("shelf"); c.model.flags.erase("second"); view="shelf"
			"05-clean": c.model.flags.erase("loosened"); c.model.flags.erase("repaired"); c.cleaning=true; view="repair"
			"06-assemble": c.model.flags.erase("repaired"); c.model.pieces=[0,-1,2,-1,-1,-1]; view="repair"
			"07-sync": c.selected_record=2; c.model.speed=40; c.model.record_offset=1; c.model.flags.erase("joined"); view="player"
			"08-steps": c.model.flags.erase("door"); c.model.flags.erase("memory_exchange"); c.model.route_step=1; view="memory"
			"09-npc": c.model.flags.erase("memory_exchange"); view="memory"
			"10-bell": c.model.flags.erase("tag"); view="bell"
			"11-recordings": c.model.climax.stage="collect"; view="climax"
			"12-tracks": c.model.climax.stage="align"; view="climax"
			"13-heartbeat": c.model.climax.stage="heartbeat"; c.model.climax.taps=2; view="climax"
			"14-choose": c.model.climax.stage="choose"; view="climax"
			"15-unwrap": c.model.overload.stage="unwrap"; view="overload"
			"16-rings": c.model.overload.stage="rings"; view="overload"
			"17-needle": c.model.overload.stage="needle"; c.model.overload.needle_taken=true; view="overload"
			"18-second-heartbeat": c.model.overload.stage="heartbeat"; c.model.overload.taps=2; view="overload"
			"19-routing": c.model.overload.stage="routing"; view="overload"
			"20-etch": c.model.overload.stage="etch"; view="overload"
			"21-seal": c.model.overload.stage="seal"; view="overload"
			"22-order": c.model.door.stage="order"; view="door"
			"23-spacing": c.model.door.stage="spacing"; view="door"
			"24-focus": c.model.door.stage="needle"; view="door"
			"25-origin": c.model.door.stage="parcel"; view="door"
			"26-door": c.model.door.stage="door"; c.model.door.needle_placed=true; view="door"
		if view in ["overload","door"]: c.model.flags.filed=true
		if view=="door": c.model.overload.stage="waiting"
		c.rewind.reset(c); c.show(view)
		if view=="climax": c.climax_screen.capture_mode=true; c.climax_screen.paused=false; c.climax_screen.rebuild()
		if view=="overload": c.overload_screen.capture_mode=true; c.overload_screen.paused=false; c.overload_screen.rebuild()
		await shot(id)
	var out=FileAccess.open(DEST+"../screens.json",FileAccess.WRITE)
	out.store_string(JSON.stringify({"scenes":cases,"checks":checks,"failures":failures,"type":"rendered isolated checkpoints, not a manual full playthrough"},"  ")); out.close()
	await settle(); h.music.shutdown(); c.stop(); h.audio.shutdown(); h.rain=null; h.free(); c.host=null; c=null
	for i in range(15): await process_frame
	print("ALL_PUZZLE_SCREENS_RESULT checks=",checks," failures=",failures," scenes=",cases.size())
	quit(1 if failures else 0)
