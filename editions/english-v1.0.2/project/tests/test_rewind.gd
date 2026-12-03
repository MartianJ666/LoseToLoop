extends SceneTree
var host: Control
var c: RefCounted
var count=0
var failed=false
func check(ok: bool, message: String) -> void:
	count+=1
	if not ok: push_error(message); failed=true
func _initialize() -> void: call_deferred("run")
func settle() -> void:
	for i in range(5): await process_frame
func baseline(view: String) -> void:
	c.show(view); await settle(); c.rewind.reset(c)
func roundtrip(action: Callable, message: String) -> void:
	var before=c.rewind.snapshot(c)
	action.call(); c.rewind.capture(c)
	var after=c.rewind.snapshot(c)
	check(before.model!=after.model,message+" changes actual state")
	check(c.rewind.move(c,false),message+" undo available")
	await settle()
	check(c.rewind.snapshot(c).model==before.model,message+" undo restores all dependent state")
	check(c.rewind.move(c,true),message+" redo available")
	await settle()
	check(c.rewind.snapshot(c).model==after.model,message+" redo restores result")
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host)
	await settle(); host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true; host.test_mode=true; host.preferences.reduced_motion=true
	c=preload("res://scripts/rain_chapter.gd").new(host); host.rain=c; host.rain_active=true
	c.model.path="user://qa_rewind.json"
	c.model.flags={"lifted":true}; await baseline("parcel")
	await roundtrip(func(): c.model.manipulate_parcel(0),"First parcel rope")
	# Teaching is knowledge, not a gameplay transaction. Undo must not block the
	# restored puzzle with a lesson the player already completed.
	c.rewind.reset(c)
	c.model.manipulate_parcel(1); c.model.tutorials.parcel=99; c.rewind.capture(c)
	check(c.rewind.move(c,false),"Undo still restores the parcel before removing its loop")
	await settle()
	check(c.model.tutorials.parcel==99,"Undo retains completed instruction")
	check(not c.tutorial.active,"Undo never reopens a completed blocking tutorial")
	check(c.rewind.move(c,true),"Redo still works with independent teaching progress")
	await settle()
	check(c.model.tutorials.parcel==99,"Redo retains completed instruction")
	c.model.flags={"lifted":true,"parcel":true,"melody":true}
	await baseline("box")
	await roundtrip(func(): c.tap_face(),"Note input")
	c.rewind.move(c,false); c.model.tap(1); c.rewind.capture(c)
	check(c.rewind.future.is_empty(),"New action clears redo branch")
	c.model.knock=c.model.MELODY.duplicate(); await baseline("box")
	await roundtrip(func(): c.model.try_box(),"Solved box and key")
	await baseline("cabinet")
	await roundtrip(func(): c.model.unlock(),"Cabinet unlock and score")
	await baseline("shelf")
	await roundtrip(func(): c.model.swap_books(0,3),"Books swap")
	await roundtrip(func(): c.model.flip_book(0),"Book flip")
	c.selected_book=0; c.swap_books(0,1)
	await create_timer(.2).timeout
	check(c.selected_book==-1,"Swapping ends selection so the next click starts a new operation")
	c.model.tutorials.books=2; c.show("shelf"); await settle()
	var teaching=c.tutorial
	teaching.review_index=0; teaching.refresh()
	check(teaching.holes.is_empty(),"Past instructions do not highlight obsolete puzzle targets")
	check(not teaching.allowed(Vector2(530,400)),"Review cannot execute an obsolete instruction")
	check(teaching.next_step.position.x>=teaching.previous_step.position.x+teaching.previous_step.size.x+8,"Tutorial navigation buttons have a real gap")
	c.model.flags["second"]=true; await baseline("repair")
	await roundtrip(func(): c.model.clean_seam(0),"Glue removal")
	c.model.clean_seams=[true,true,true,true,true,true]; c.model.loosen(); await baseline("repair")
	await roundtrip(func(): c.model.exchange_piece(0,2),"Fragment placement")
	await roundtrip(func(): c.model.rotate_piece(0),"Fragment rotation")
	c.model.flags["repaired"]=true; c.selected_record=2; await baseline("player")
	await roundtrip(func(): c.adjust_speed(35),"Playback speed")
	await roundtrip(func(): c.model.set_offset(1),"Recording offset")
	c.model.flags["joined"]=true; await baseline("memory")
	await roundtrip(func(): c.model.walk("grass"),"Footstep")
	c.model.flags["tag"]=true; await baseline("climax")
	await roundtrip(func(): c.model.climax.listen(0),"Memory listening")
	await roundtrip(func(): c.model.climax.remember(0,0),"Memory naming")
	await roundtrip(func(): c.model.climax.place(0,1),"Memory placement")
	c.model.climax.heard=[true,true,true,true,true]; c.model.climax.named=[true,true,true,true,true]
	c.model.climax.slots=c.model.Climax.ORDER.duplicate(); c.model.climax.stage="align"; await baseline("climax")
	await roundtrip(func(): c.model.climax.shift_track(1,2),"Memory track alignment")
	c.model.climax.stage="heartbeat"; await baseline("climax")
	await roundtrip(func(): c.model.climax.tap(),"First climax heartbeat")
	c.model.climax.taps=3; c.model.climax.stage="choose"; await baseline("climax")
	await roundtrip(func(): c.model.climax.keep(1),"Memory choice")
	await baseline("file")
	await roundtrip(func(): c.model.finish(),"Chapter filing")
	c.model.flags["filed"]=true; c.model.overload.stage="unwrap"; await baseline("overload")
	await roundtrip(func(): c.model.overload.pull(1,Vector2(90,0)),"Mother-box rope")
	c.model.overload.knot=3; c.model.overload.photo_seen=true; c.model.overload.stage="rings"; await baseline("overload")
	await roundtrip(func(): c.model.overload.turn_ring(0,1),"Copper ring")
	c.model.overload.rings=[0,2,5]; c.model.overload.stage="needle"; await baseline("overload")
	await roundtrip(func(): c.model.overload.take_needle(),"Take needle")
	await roundtrip(func(): c.model.overload.mount(),"Mount needle")
	c.model.overload.stage="heartbeat"; await baseline("overload")
	await roundtrip(func(): c.model.overload.tap(),"Heartbeat")
	c.model.overload.taps=3; c.model.overload.stage="routing"; await baseline("overload")
	await roundtrip(func(): c.model.overload.turn_route(0),"Routing")
	c.model.overload.routes=[0,1,1,1,1,1]; c.model.overload.stage="etch"; await baseline("overload")
	await roundtrip(func(): c.model.overload.press_beat(),"Etching")
	c.model.overload.pressed_beats=3; c.model.overload.stage="seal"; await baseline("overload")
	await roundtrip(func(): c.model.overload.seal(0),"Sealing")
	c.rewind.read_text("overload","原提示，保持不变。")
	c.rewind.read_text("overload","第二句")
	var before=c.rewind.snapshot(c)
	var controls=host.overlay.get_children().filter(func(n): return n.get_script()==preload("res://scripts/ui/rewind_controls.gd")).back()
	var was_paused=c.overload_screen.paused
	controls.open_review()
	check(controls.reading.text.contains("第二句"),"Review opens at the latest real entry")
	controls.previous.pressed.emit()
	check(controls.reading.text.contains("原提示，保持不变。"),"Previous review shows the previous exact text")
	controls.close_review(); check(c.rewind.snapshot(c).model==before.model,"Reading previous text never changes gameplay")
	check(c.overload_screen.paused==was_paused,"Closing review restores interaction instead of leaving the puzzle paused")
	check(c.model.save(),"Restored state can be saved")
	c.rewind.reset(c)
	check(c.rewind.past.is_empty() and c.rewind.future.is_empty() and c.rewind.readings.is_empty(),"New session clears old actions and story review")
	print("REWIND_CHECKS: ",count," failed=",failed)
	c.stop(); host.audio.shutdown(); host.music.set_process(false); host.music.shutdown(); host.rain_active=false; host.rain=null
	await create_timer(.15).timeout
	host.free(); host=null; c.host=null; c=null; await settle(); quit(1 if failed else 0)
