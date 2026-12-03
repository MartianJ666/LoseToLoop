extends SceneTree
const OUT="E:/LoseToLoop/playtest/ui-alignment-2026-10-16/"
var h: Control
var c: RefCounted
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	checks+=1; print("HIERARCHY_CHECK ",why," ",ok)
	if not ok: failures+=1; push_error(why)
func settle() -> void:
	for i in range(8): await process_frame
func shot(id: String) -> void:
	await settle(); await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+id+".png")
func click(b: Button, touch: bool=false) -> void:
	await h.await_idle()
	var at=b.get_global_transform_with_canvas()*(b.size*.5)
	var motion=InputEventMouseMotion.new(); motion.position=at
	root.push_input(motion,true); await process_frame
	for down in [true,false]:
		if touch:
			var e=InputEventScreenTouch.new(); e.index=0; e.pressed=down; e.position=at
			Input.parse_input_event(e); Input.flush_buffered_events()
		else:
			var e=InputEventMouseButton.new(); e.button_index=MOUSE_BUTTON_LEFT; e.pressed=down; e.position=at
			root.push_input(e,true)
		await settle()
	await create_timer(.22).timeout
	await h.await_idle()
func all_controls(node: Node) -> Array:
	var result=[]
	for child in node.get_children(): result.append(child); result.append_array(all_controls(child))
	return result
func check_icons(node: Node) -> void:
	for b in all_controls(node):
		if b is Button and b.has_meta("functional_caption"):
			check(b.size.is_equal_approx(Vector2(48,48)),"Icon has a true circular 48px target: "+b.accessibility_name+" "+str(b.size))
			check(b.text.is_empty() and not b.accessibility_name.is_empty(),"Icon retains accessible name without invisible text width")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); await settle()
	h.test_mode=true; h.preferences.path="user://hierarchy-qa.cfg"
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.fullscreen=false; h.preferences.reduced_motion=true
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://hierarchy-qa.json"; c.model.flags={"lifted":true,"tag":true,"filed":true}
	c.show("room"); await settle(); h.show_settings(); await settle()
	check_icons(h.overlay)
	var back=h.find_button(h.overlay,"返回")
	check(back!=null and back.get("symbol")=="back","Settings return is an original vector icon")
	await shot("04-settings-windows")
	await click(back)
	check(c.view=="room" and h.page=="rain_room","Return icon keeps its original callback")
	h.preferences.mobile_override=true; h.preferences.apply(root); h.show_settings(); await settle()
	check(h.display_settings.quality_button!=null,"Mobile settings retain quality control")
	await shot("05-settings-mobile-layout")
	await click(h.find_button(h.overlay,"返回"),true)
	check(h.page=="rain_room","Touch activates return icon")
	h.preferences.mobile_override=false; h.preferences.apply(root)
	for i in range(5): c.model.climax.listen(i); c.model.climax.remember(i,i)
	c.show("climax"); await settle()
	var s=c.climax_screen
	check_icons(s.ui)
	var descriptions=all_controls(s.ui).filter(func(n): return n is Label and n.position.y==375)
	check(descriptions.is_empty(),"Five recording descriptions are not all displayed at once")
	await click(s.recording_cards[2],true)
	check(s.selected==2,"Whole card selects recording with touch")
	descriptions=all_controls(s.ui).filter(func(n): return n is Label and n.position.y==375)
	check(descriptions.size()==1 and descriptions[0].text.contains(s.S.SOUNDS[2]),"Selected recording exposes exact original description")
	var play=s.ui.get_node("RecordingPreview0")
	await click(play)
	check(s.selected==2 and s.inspected_recording==0,"Audition preserves selection and exposes auditioned clue")
	descriptions=all_controls(s.ui).filter(func(n): return n is Label and n.position.y==375)
	check(descriptions.size()==1 and descriptions[0].text.contains(s.S.SOUNDS[0]),"Inspection line follows audition instead of stale selection")
	await shot("06-recording-hierarchy-1080p")
	var photos=s.ui.get_children().filter(func(n): return n is Button and n.has_meta("photo_slot"))
	check(photos.size()==3,"Exactly one continuous target per photo")
	check(photos[0].size==Vector2(344,158),"Photo and its caption share one matching placement surface")
	await click(photos[0],true)
	check(c.model.climax.slots[0]==2,"Photo body accepts selected recording with touch")
	c.model.climax.stage="resolved"; c.model.climax.choice=0; c.model.tutorials.erase("tag"); c.model.flags.erase("next_hint")
	c.show("ending"); await settle()
	var tags=h.overlay.get_children().filter(func(n): return n is Button and n.get_meta("tutorial_target","")=="tag_flip")
	check(tags.size()==1 and tags[0].get_rect()==Rect2(764,283,318,151),"Tag action is on visible paper, with one actual target")
	check(c.tutorial.holes==[tags[0].get_rect()],"Guide follows tag geometry rather than an empty fixed rectangle")
	check(not c.tutorial.holes[0].has_point(Vector2(900,570)),"Old void button has no highlighted interaction")
	await shot("07-tag-guide-1080p")
	await click(tags[0],true); await create_timer(.9).timeout
	check(c.tag_back and c.model.has("next_hint"),"Touching actual tag flips it and records clue")
	check(not c.tutorial.active,"Tag lesson finishes after real interaction")
	await shot("08-tag-back-1080p")
	for resolution in [Vector2i(1440,1080),Vector2i(2400,1080)]:
		h.preferences.set_resolution(resolution); h.preferences.apply(root); c.show("climax"); await settle()
		check_icons(c.climax_screen.ui)
		await shot("hierarchy-%dx%d"%[resolution.x,resolution.y])
	print("UI_HIERARCHY_OK: ",checks," checks, ",failures," failures")
	h.audio.shutdown(); h.queue_free(); h=null; c=null; await settle(); quit(1 if failures else 0)
