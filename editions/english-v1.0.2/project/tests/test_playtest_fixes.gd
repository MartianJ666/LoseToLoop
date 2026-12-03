extends SceneTree
const State=preload("res://scripts/rain_state.gd")
const Geometry=preload("res://scripts/rain_geometry.gd")
var host: Control
var chapter: RefCounted
var count=0
var failed=false
var captures=""
func check(value: bool,message: String) -> void:
	count+=1
	if not value: push_error("PLAYTEST_FIX: "+message); failed=true
func all_text(node: Node) -> String:
	var result=""
	if node is Label or node is RichTextLabel or node is Button: result+=node.text+"\n"
	for child in node.get_children(): result+=all_text(child)
	return result
func button_exists(value: String) -> bool:
	return host.find_button(host.root,value)!=null
func shot(value: String) -> void:
	await process_frame; await process_frame
	if captures.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(captures+"/"+value+".png")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): captures=arg.trim_prefix("--capture=")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	# Mathematical checks target the rendering/puzzle mismatch, not just flags.
	for phase in range(6):
		for edge in range(6):
			for groove in range(4):
				var angle=Geometry.seam_angle(edge)
				var a=Geometry.groove_radius(165,groove,angle,phase)
				var b=Geometry.groove_radius(165,groove,angle+TAU,phase)
				check(absf(a-b)<.0001,"Every legal groove closes at its actual visible endpoints")
	for id in ["hand","ribbon","threshold"]:
		check(Geometry.PHOTO_IMAGE.encloses(Geometry.photo_detail(id)),"Clue target remains inside the print: "+id)
	check(not Geometry.MEMORY_BELL.intersects(Geometry.MEMORY_GAP),"Bell never triggers the door gap")
	var outline=Geometry.sector_outline(Vector2.ZERO,93,0)
	check(Geometry2D.is_point_in_polygon(Vector2(30,-50),outline),"Selected fragment outlines its material")
	check(not Geometry2D.is_point_in_polygon(Vector2(-50,30),outline),"Selected fragment excludes adjacent empty sectors")
	var s=State.new(); s.path="user://qa_playtest_checks.json"
	s.flags={"parcel":true,"repaired":true,"low":true,"high":true}
	s.knock=[0,1,0,3,4,3,0]
	check(s.recorded_phrase()=="Do → Re → Do → Sol → La → Sol → Do","Input remains readable without correctness hints")
	s.speed=35; s.record_offset=2
	check(s.sync_feedback().contains("间隔偏长"),"Wrong speed explains interval drift")
	s.speed=65; s.record_offset=0
	check(s.sync_feedback().contains("提前开始"),"Correct interval distinguishes phase error")
	s.record_offset=2
	check(s.sync_feedback().contains("都合上"),"Aligned recording confirms both independent conditions")
	s.pieces=[0,1,2,3,4,5]; s.rotations=[0,0,0,0,0,0]
	check(s.first_record_gap()==-1,"Continuous visible ring has no jam point")
	s.rotations[3]=1
	check(s.first_record_gap()==3,"Trial identifies the first physical discontinuity")
	host=preload("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await create_timer(.1).timeout
	host.preferences.reduced_motion=true; host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(host.get_window()); host.fit()
	chapter=preload("res://scripts/rain_chapter.gd").new(host); host.rain=chapter
	chapter.model.path="user://qa_playtest_ui.json"; chapter.model.flags={"lifted":true,"parcel":true,"melody":true}
	host.rain_active=true; host.started=true
	chapter.show("photo")
	await shot("01-photo-front")
	chapter.photo_back=true; chapter.show("photo")
	check(chapter.model.notes.has("photo_back"),"Reading photo back archives its exact clue")
	chapter.show("letter")
	check(chapter.model.notes.has("letter"),"Reading paper archives its exact clue")
	chapter.show("notes")
	check(all_text(host.overlay).contains("照片背面") and all_text(host.overlay).contains("纸条正面"),"Notes identify where each clue came from")
	await shot("02-notebook")
	chapter.photo_back=false; chapter.show("box")
	check(chapter.note_undo_button.disabled and chapter.note_reset_button.disabled,"Empty phrase disables editing")
	chapter.tap_face()
	check(not chapter.note_undo_button.disabled and not chapter.note_reset_button.disabled,"First note enables undo and reset without a scene rebuild")
	chapter.note_undo_button.pressed.emit()
	check(chapter.model.knock.is_empty() and chapter.note_undo_button.disabled,"Undo removes the first note and disables editing again")
	chapter.model.knock=[0,1,0]; chapter.tap_face()
	check(chapter.input_phrase.text==chapter.model.recorded_phrase(),"Live input updates without rebuilding the box")
	check(button_exists("Do") and button_exists("La") and button_exists("Do↑"),"All six faces have shortcuts")
	chapter.model.knock=[0,1,0,3,4,3,0]; chapter.show("box")
	check(chapter.input_phrase.text==chapter.model.recorded_phrase(),"Full seven-note phrase stays visible during retries")
	check(chapter.input_phrase.get_minimum_size().y<80,"Full phrase fits before the undo control")
	await shot("03-box-input")
	chapter.model.flags.box=true; chapter.show("box")
	check(not button_exists("上一面") and not button_exists("下一面") and not button_exists("试开底扣"),"Opened drawer removes old mechanics")
	check(chapter.guide.text.contains("钥匙"),"Opened box points to actual next task")
	await shot("04-box-open")
	chapter.model.flags.score=true; chapter.model.flags.shelf=true; chapter.show("shelf")
	check(not button_exists("把选中的书翻面"),"Completed shelf retires flip control")
	check(chapter.guide.text.contains("背板"),"Completed shelf points to backboard")
	chapter.model.flags.second=true; chapter.cleaning=true; chapter.show("repair")
	for i in range(5):
		var direction=Vector2.from_angle(Geometry.seam_angle(i))
		chapter.scrape_glue(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
		check(chapter.model.clean_seams.count(true)==i+1,"Rendered seam and real scrape align")
		check(chapter.clean_counter.text.contains("%d / 6" % (i+1)),"Counter updates after each accepted gesture")
	await shot("05-five-seams-cleaned")
	chapter.scrape_glue(Vector2(420,389)+Vector2.from_angle(Geometry.seam_angle(5))*48,Vector2(420,389)+Vector2.from_angle(Geometry.seam_angle(5))*150)
	check(chapter.model.has("loosened"),"Six physical seams complete repair stage")
	chapter.model.pieces=[0,1,2,3,4,5]; chapter.model.rotations=[0,0,0,0,0,0]
	chapter.model.verify_record(); chapter.show("repair")
	await shot("06-continuous-record")
	chapter.selected_record=1
	host.find_button(host.root,"放到唱机上").pressed.emit()
	check(chapter.selected_record==2 and chapter.view=="player","Install repaired record selects the second record")
	chapter.model.assist=true; chapter.show("player")
	check(not all_text(host.overlay).contains("第一张，Do"),"Second-record assistant never repeats first-record melody")
	check(not chapter.stop_button.disabled and chapter.stop_button.text!="停止试听","Idle audition keeps its play action available")
	check(is_instance_valid(chapter.speed_readout) and button_exists("加速") and button_exists("减速"),"Speed is readable and precisely adjustable")
	chapter.adjust_speed(65); chapter.model.record_offset=2
	check(chapter.speed_readout.text.contains("65"),"Speed readout tracks live movement")
	chapter.model.flags.low=true; chapter.model.flags.high=true; chapter.show("player")
	await shot("07-sync-control")
	chapter.model.flags.joined=true; chapter.show("player")
	check(button_exists("沿着脚步进入回忆") and chapter.guide.text.contains("回忆"),"Sync success has an explicit onward action")
	await shot("08-sync-complete")
	chapter.model.route_step=0; chapter.show("memory")
	var route=chapter.route_choices().duplicate()
	check(not all_text(host.overlay).contains("湿草 → 实木板 → 空心门槛"),"Audio assistant does not publish route solution")
	await shot("09-route")
	chapter.model.route_step=1; chapter.show("memory")
	check(chapter.route_choices()==route,"Ground materials remain in the same places after moving")
	chapter.model.route_step=3; chapter.model.flags.door=true; chapter.show("memory")
	await shot("10-door")
	chapter.model.npc_last="yield"; chapter.show("memory")
	await shot("11-door-supported")
	chapter.model.flags.memory_exchange=true; chapter.show("memory")
	check(button_exists("回到店里"),"Interior view can return to the shop")
	for caption in ["看那只手","看门缝","看门槛","看风铃","等一等","退后半步","走进门里"]:
		check(not button_exists(caption),"Interior retires doorway hit target: "+caption)
	await shot("12-inside")
	chapter.model.flags.returned=true; chapter.model.flags.tag=true; chapter.show("bell")
	await shot("13-tag")
	chapter.model.climax.stage="resolved"; chapter.model.climax.choice=0
	chapter.model.finish(); chapter.show("ending")
	check(chapter.model.has("filed") and all_text(host.overlay).contains("唱片，已归档"),"Ending is clearly marked")
	await shot("14-ending")
	for dimensions in [Vector2i(1280,720),Vector2i(1440,1080),Vector2i(2560,1600),Vector2i(3840,2160)]:
		host.preferences.set_resolution(dimensions); host.preferences.apply(host.get_window()); host.fit()
		await process_frame; await process_frame
		check(host.size.is_equal_approx(root.get_visible_rect().size),"Root clip covers requested render viewport "+str(dimensions))
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(host.get_window()); host.fit()
	chapter.model.climax.stage="align"; chapter.model.climax.shifts=[0,0,0]; chapter.show("climax")
	var screen=chapter.climax_screen
	var canvas=screen.get_global_transform_with_canvas()
	var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; down.position=canvas*Vector2(500,350)
	var up=InputEventMouseButton.new(); up.button_index=MOUSE_BUTTON_LEFT; up.pressed=false; up.position=canvas*Vector2(648,350)
	screen._input(down); screen._input(up)
	check(chapter.model.climax.shifts[1]==2,"Dragging the second track changes its alignment by two steps")
	check(screen.drag_track==-1,"Track drag releases cleanly")
	chapter.stop(); host.music.shutdown(); host.audio.shutdown()
	# Let the audio mixer release a just-triggered note before tearing down the tree.
	await create_timer(.15).timeout
	print("PLAYTEST_FIX_OK: ",count," checks, captures=",captures)
	host.rain=null; chapter=null; host.free(); host=null
	await process_frame; await process_frame; await create_timer(.2).timeout
	quit(1 if failed else 0)
