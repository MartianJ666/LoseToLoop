extends SceneTree
const Copy=preload("res://scripts/ui/chapter_copy.gd")
var host: Control
var chapter: RefCounted
var count=0
var failed=false
var captures=""
func check(ok: bool,message: String) -> void:
	count+=1
	if not ok: failed=true; push_error("V063_FIX: "+message)
func shot(name: String) -> void:
	await process_frame; await process_frame
	if captures.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(captures+"/"+name+".png")
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): captures=arg.trim_prefix("--capture=")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	host=preload("res://scenes/main.tscn").instantiate(); root.add_child(host); current_scene=host
	await create_timer(.1).timeout
	host.preferences.reduced_motion=true; host.preferences.fullscreen=false
	host.preferences.rewind_learned=true; host.preferences.rewind_words_seen=true
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(host.get_window()); host.fit()
	chapter=preload("res://scripts/rain_chapter.gd").new(host); host.rain=chapter
	chapter.model.path="user://qa_v063_regression.json"
	host.rain_active=true; host.started=true
	chapter.model.flags={"parcel":true,"box":true,"score":true,"shelf":true,"second":true}
	chapter.show("repair"); chapter.reveal_hint()
	check(chapter.view=="notes" and str(chapter.model.event_log.back().text).contains("旧胶"),"Glue hint is visible in the hints notebook")
	chapter.model.flags.loosened=true; chapter.model.clean_seams.fill(true)
	var post_clean_hints=[]
	for i in range(3):
		chapter.show("repair"); chapter.reveal_hint()
		post_clean_hints.append(str(chapter.model.event_log.back().text))
	check(post_clean_hints[0].contains("外形"),"Post-clean hint starts with the piece shape")
	check(post_clean_hints[2].contains("比较"),"Post-clean hint path reaches groove comparison")
	chapter.show("repair")
	check(not chapter.model.objective().contains("处理旧胶"),"Current objective retires cleaning")
	chapter.model.pieces=[0,-1,-1,-1,-1,-1]; chapter.model.rotations=[0,5,0,0,0,0]
	chapter.selected_piece=2
	chapter.cancel_piece()
	check(chapter.selected_piece==-1 and chapter.model.pieces[0]==0,"Cancel preserves installed pieces")
	chapter.selected_piece=1
	var target0=Vector2(420,389)+Vector2.from_angle(-PI/2+PI/6)*110
	var piece1_angle=1*TAU/6-PI/2+chapter.model.rotations[1]*TAU/6+PI/6
	var piece1_point=chapter.tray_center(1)+Vector2.from_angle(piece1_angle)*40
	chapter.gesture(piece1_point,target0,-1)
	check(chapter.model.pieces[0]==1 and chapter.selected_piece==0,"Occupied slot gives displaced piece to player")
	await create_timer(.2).timeout
	chapter.model.rotations[0]=1
	var target1=Vector2(420,389)+Vector2.from_angle(0)*110
	chapter.gesture(Vector2(10,10),target1,-1)
	check(chapter.model.pieces[1]==0 and chapter.selected_piece==-1,"Displaced piece remains placeable")
	check(chapter.model.valid(JSON.parse_string(FileAccess.get_file_as_string(chapter.model.path))),"Exchange never creates duplicate pieces in saves")
	await create_timer(.2).timeout
	chapter.gesture(target1,Vector2(10,10),0)
	check(not chapter.model.pieces.has(0) and chapter.selected_piece==-1,"Dragging installed piece off board returns it to tray")
	chapter.selected_piece=3
	var point=chapter.tray_center(3)+Vector2(0,40)
	chapter.gesture(point,point,3)
	check(chapter.selected_piece==-1,"Clicking selected tray piece cancels")
	chapter.model.pieces=[0,1,2,3,4,5]; chapter.model.rotations=[0,0,0,1,0,0]; chapter.inspected_seam=3
	chapter.show("repair"); await shot("01-seam-inspection")
	var font=chapter.guide.get_theme_font("font")
	for width in [87,160,296]:
		var wrapped=Copy.wrap("给小满。下雨就晚一点，东西给你留着。",font,18,width)
		for line in wrapped.split("\n"):
			check(line.is_empty() or not line[0] in Copy.CLOSING,"Chinese closing punctuation stays off line starts")
		var parcel_guide=Copy.wrap("先点下方亮起的纸包，看看里面是什么",font,18,width)
		var guide_lines=parcel_guide.split("\n")
		check(guide_lines.size()==1 or guide_lines[-1].length()>1,"Guide does not leave one Chinese glyph on the last line")
	chapter.model.flags.joined=true; chapter.model.flags.door=true; chapter.model.route_step=3
	chapter.show("memory"); await shot("02-door-before")
	chapter.model.inspect_memory("hand"); chapter.model.inspect_memory("gap")
	chapter.model.notes.door="记忆的尽头是一扇打开的门。"
	chapter.model.notes.next_hint="旧压痕，三号柜"
	for entry in chapter.model.entered_notes():
		check(entry.title!="物件观察","Legacy and new observations have an explicit source")
		if entry.id=="door": check(entry.view=="memory","Legacy door record returns to its scene")
		if entry.id=="next_hint": check(entry.view=="ending","Tag back has its own source")
	chapter.model.npc_last="yield"; chapter.motion="npc_yield"; chapter.previous_npc="hold"
	for p in [.15,.47,.72,1.0]:
		chapter.phase=p; await shot("03-transfer-"+str(roundi(p*100)))
	chapter.motion=""; chapter.model.flags.memory_exchange=true
	chapter.show("memory"); await shot("04-inside")
	chapter.model.flags.tag=true; chapter.model.flags.returned=true
	# This regression starts after the newly inserted mainline climax.
	for i in range(3):
		var id=chapter.model.Climax.ORDER[i]
		chapter.model.climax.listen(id); chapter.model.climax.remember(id,id); chapter.model.climax.place(id,i)
	chapter.model.climax.splice(); chapter.model.climax.shift_track(1,-2); chapter.model.climax.shift_track(2,3); chapter.model.climax.combine(); chapter.model.climax.reach_heartbeat()
	for i in range(3): chapter.model.climax.tap()
	chapter.model.climax.reveal_finished(); chapter.model.climax.keep(0)
	chapter.show("file"); chapter.gesture(Vector2(484,260),Vector2(1070,570),-1)
	check(not chapter.model.has("filed"),"Drag outside sleeve does not archive")
	chapter.gesture(Vector2(484,260),Vector2(480,470),-1)
	await create_timer(.16).timeout
	check(chapter.model.has("filed") and chapter.view=="ending","Dragging disc into sleeve completes chapter")
	await shot("05-filed")
	chapter.flip_tag(); await create_timer(.16).timeout
	check(chapter.tag_back and chapter.model.has("next_hint"),"Actual flip reveals and records back")
	await shot("06-tag-back")
	chapter.open_source("next_hint","ending")
	check(chapter.tag_back,"Source navigation selects the tag's correct side")
	chapter.show("room"); await shot("07-room-filed")
	chapter.stop(); host.audio.shutdown(); host.music.shutdown(); await create_timer(.15).timeout
	print("V063_FIX_OK: ",count," checks")
	host.rain=null; chapter=null; current_scene=null; host.queue_free(); host=null
	for _frame in range(4): await process_frame
	await create_timer(.2).timeout
	quit(1 if failed else 0)
