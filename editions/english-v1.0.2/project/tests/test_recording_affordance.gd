extends SceneTree
const OUT="E:/LoseToLoop/playtest/ui-alignment-2026-10-16/"
var h: Control
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(why)
func wait(t: float=.15) -> void: await create_timer(t).timeout
func shot(name: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")
func click(p: Vector2) -> void:
	var position=h.root.get_global_transform_with_canvas()*p
	var motion=InputEventMouseMotion.new(); motion.position=position; root.push_input(motion,true)
	for pressed in [true,false]:
		root.push_input(motion.duplicate(),true)
		var event=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed; event.position=position
		root.push_input(event,true)
	await wait()
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true; h.test_mode=true; h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	h.clear(h.overlay); h.music.shutdown()
	await wait(.5); h.fit()
	h.rain=h.RainChapter.new(h); h.rain_active=true; h.started=true
	var c=h.rain; c.model.flags={"tag":true,"filed":true,"intro_seen":true,"lifted":true}
	c.show("climax"); await wait()
	var s=c.climax_screen
	# Click the empty area near the top of a film, not its caption.
	await click(Vector2(94,437))
	check(c.model.climax.heard[0],"Whole unplayed film auditions")
	check(s.selected==-1 and not c.model.climax.named[0],"Audition does not bypass association")
	await click(Vector2(94,437))
	check(s.naming_id==0,"Whole heard film opens association")
	for control in h.overlay.get_children():
		if control.get_script()==preload("res://scripts/ui/rewind_controls.gd"):
			check(not control.visible,"Rewind controls stay behind the association modal")
	check(s.ui.get_children().back() is Button and s.ui.get_children().back().text=="返回录音","Modal is above navigation")
	await shot("02-association")
	await click(Vector2(170,668))
	check(c.view=="climax" and s.naming_id==0,"Modal scrim blocks underlying return action")
	var escape=InputEventKey.new(); escape.keycode=KEY_ESCAPE; escape.pressed=true; root.push_input(escape,true); await wait()
	check(s.naming_id==-1 and c.view=="climax","Escape closes association before leaving the scene")
	for control in h.overlay.get_children():
		if control.get_script()==preload("res://scripts/ui/rewind_controls.gd"):
			check(control.visible,"Rewind controls return after modal closes")
	# Named fixture covers all long descriptions and source titles.
	for i in range(5): c.model.climax.listen(i); c.model.climax.remember(i,i)
	s.rebuild(); await wait()
	await click(Vector2(94,437))
	check(s.selected==0,"Film edge selects named recording")
	await click(Vector2(640,504))
	check(s.selected==2,"Description area selects another film")
	await click(Vector2(229,560))
	check(s.selected==2 and s.audio.active=="preview","Audition button does not change the selected film")
	await shot("01-recordings-selected")
	# Entire photograph receives the placement, without clicking its lower action.
	await click(Vector2(220,260))
	check(c.model.climax.slots[0]==2 and s.selected==-1,"Photo surface accepts selected recording")
	for item in s.ui.get_children():
		if not item is Label: continue
		var font_size=item.get_theme_font_size("font_size")
		for line in item.text.split("\n"):
			check(s.D.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=item.size.x+1,"Text stays within its film: "+item.text)
		check(item.text.split("\n").size()*s.D.FONT.get_height(font_size)+(item.text.split("\n").size()-1)*2<=item.size.y+1,"Text stays vertically inside film")
	# Tutorial must reveal the real current footer action, never the old empty area.
	c.model.tutorials.erase("tag"); c.model.flags.erase("next_hint"); c.show("ending"); await wait()
	var target: Button
	for item in h.overlay.get_children():
		if item is Button and item.get_meta("tutorial_target","")=="tag_flip": target=item
	check(is_instance_valid(target),"Actual tag action has a tutorial identity")
	check(c.tutorial.holes.size()==1,"Exactly one actual tag target is highlighted")
	check(c.tutorial.holes[0].is_equal_approx(target.get_rect()),"Tutorial rectangle matches the real action")
	check(not c.tutorial.holes[0].has_point(Vector2(900,570)),"Former void target is gone")
	check(c.tutorial.copy.text.replace("\n","").contains(target.text),"Tutorial names the real action")
	await shot("03-tag-tutorial")
	await click(target.get_rect().get_center()); await wait(.8)
	check(c.tag_back and c.model.has("next_hint"),"Highlighted action flips and records the tag")
	check(not c.tutorial.active,"Completing flip ends tutorial")
	for resolution in [Vector2i(1440,1080),Vector2i(2400,1080)]:
		h.preferences.set_resolution(resolution); h.preferences.apply(root); await wait(); h.fit()
		c.model.tutorials.erase("tag"); c.model.flags.erase("next_hint"); c.show("ending"); await wait()
		var rect: Rect2=c.tutorial.holes[0]
		check(root.get_visible_rect().encloses(h.root.get_global_transform_with_canvas()*rect),"Tutorial fits resized screen")
		await shot("tag-%dx%d"%[resolution.x,resolution.y])
		c.show("climax"); await wait(); await shot("films-%dx%d"%[resolution.x,resolution.y])
	h.rain.stop(); h.audio.shutdown(); h.music.shutdown()
	print("RECORDING_AFFORDANCE: ",checks," checks, ",failures," failures")
	h.queue_free(); await wait(.3); quit(1 if failures else 0)
