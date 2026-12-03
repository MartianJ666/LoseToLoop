extends "res://tests/test_ui_hierarchy.gd"
const DEST="E:/LoseToLoop/experiments/ending-demo/qa/"
const DS=preload("res://scripts/door_state.gd")
const StoryLabel=preload("res://scripts/ui/story_label.gd")
var bells=0
var labels_audited=0

func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error("FINALE: "+why)

func capture(id: String) -> void:
	await settle()
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(DEST+id+".png")

func audit(node: Node, scope: String) -> void:
	for child in all_controls(node):
		if not child is StoryLabel or not child.is_visible_in_tree(): continue
		child.refresh(); labels_audited+=1
		check(child.text_height()<=child.size.y+1,scope+" text height: "+child.text)
		check(child.reading.get_content_width()<=child.size.x+1,scope+" text width: "+child.text)
		check(child.get_rect().end.x<=1281,scope+" right edge: "+child.text)

func click_text(title: String) -> void:
	var button=h.find_button(h.overlay,title)
	check(button!=null,"Clickable control exists: "+title)
	if button!=null: await click(button)

func finale() -> Control:
	return c.door_screen.ui.get_node("StoryFinale")

func hold_handle(seconds: float) -> void:
	var button=h.find_button(h.overlay,"按住门把")
	check(button!=null,"Physical door handle target exists")
	var at=button.get_global_transform_with_canvas()*(button.size*.5)
	var move=InputEventMouseMotion.new(); move.position=at; root.push_input(move,true)
	var event=InputEventMouseButton.new(); event.button_index=MOUSE_BUTTON_LEFT
	event.position=at; event.pressed=true; root.push_input(event,true)
	await create_timer(seconds).timeout
	var release=event.duplicate(); release.pressed=false; root.push_input(release,true)
	await settle()

func run() -> void:
	DirAccess.make_dir_recursive_absolute(DEST)
	var gate=DS.new(); gate.stage="needle"; gate.focus=[true,false,true,false,false,false]
	check(gate.place_needle() and gate.stage=="parcel","Memory selection leads to parcel resolution")
	check(not gate.accept_parcel(),"Parcel cannot be resolved without evidence")
	for i in range(3): gate.inspect_parcel(i)
	check(gate.accept_parcel() and gate.stage=="recognition","All three sources unlock self-recognition")
	var legacy=gate.data(); legacy.erase("parcel_seen")
	check(DS.valid(legacy),"v0.8.1 saves without the new field remain valid")
	var migrated=DS.new(); migrated.restore(legacy)
	check(migrated.stage=="recognition","Legacy progress is retained")
	legacy.beat=6; migrated.restore(legacy)
	check(migrated.beat==5,"A terminal legacy line cannot index beyond the authored text")
	h=load("res://scenes/main.tscn").instantiate(); h.ending_demo_mode=true
	root.add_child(h); current_scene=h; await settle()
	check(h.state.save_path=="user://ending_demo_campaign.json","Preview has an isolated campaign")
	await capture("00-launcher")
	await click_text("体验结尾"); c=h.rain
	check(c.model.path=="user://ending_demo_story.json","Preview cannot overwrite the official story save")
	check(c.model.door.stage=="parcel","Short preview starts with the parcel")
	check(not h.find_button(h.overlay,"我就是小满").visible,"Confirmation stays hidden before evidence is examined")
	await capture("01-parcel")
	for title in ["查看寄存单","查看包裹里的旧物","查看修复台的记录"]: await click_text(title)
	check(c.model.door.parcel_seen==7,"Real clicks inspect all parcel evidence")
	check(c.rewind.move(c,false),"Parcel inspection supports undo"); await settle()
	check(c.model.door.parcel_seen!=7,"Undo restores the previous evidence state")
	check(c.rewind.move(c,true),"Parcel inspection supports redo"); await settle()
	check(c.model.door.parcel_seen==7,"Redo restores the complete evidence state")
	for dimensions in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2608,1200)]:
		h.preferences.set_resolution(dimensions); h.preferences.apply(root); await settle()
		audit(c.door_screen, "parcel "+str(dimensions))
		await capture("02-parcel-%dx%d"%[dimensions.x,dimensions.y])
	await click_text("我就是小满")
	check(c.model.has("parcel_origin"),"Parcel origin becomes a durable readable clue")
	for i in range(6):
		audit(c.door_screen,"recognition"+str(i)); await click_text("继续")
	check(c.model.door.stage=="door","Recognition leads to the actual shop door")
	if h.find_button(h.overlay,"开始操作"): await click_text("开始操作")
	audit(c.door_screen,"door")
	await capture("03-door")
	await hold_handle(.42)
	check(c.model.door.stage=="door" and c.model.door.door_hold>0 and c.model.door.door_hold<1.5,"Short hold preserves partial physical progress")
	var restored=preload("res://scripts/rain_state.gd").new(); restored.path=c.model.path
	check(restored.load_save() and restored.door.door_hold>0,"Partial door progress survives a save/load")
	c.door_screen.departure_bell.connect(func(): bells+=1)
	await hold_handle(1.6)
	check(c.model.door.stage=="outside","A sustained real press starts departure")
	check(not c.model.has("story_complete"),"Completion is not marked before the protagonist leaves")
	finale().toggle_pause(); var stopped_beat=c.model.door.beat
	await create_timer(.3).timeout
	check(c.model.door.beat==stopped_beat,"Departure can pause")
	audit(c.door_screen,"outside")
	await capture("04-threshold")
	finale().toggle_pause()
	var captures={}
	var deadline=Time.get_ticks_msec()+30000
	while c.model.door.stage=="outside" and Time.get_ticks_msec()<deadline:
		var beat=c.model.door.beat
		if not captures.has(beat):
			captures[beat]=true
			audit(c.door_screen,"outside"+str(beat)); await capture("05-leave-"+str(beat))
		await process_frame
	check(c.model.door.stage=="end" and c.model.has("door_opened") and c.model.has("story_complete"),"Departure reaches a final durable ending")
	check(bells==1,"The physical departure rings exactly once")
	c.door_screen.ring_exit_bell()
	check(bells==1,"UI updates cannot ring the ending bell twice")
	await capture("06-end"); audit(c.door_screen,"end")
	check(h.find_button(h.overlay,"回到唱片行")==null,"Final page does not send the protagonist back into the shop")
	check(restored.load_save() and restored.door.stage=="end" and restored.has("story_complete"),"The completed story resumes after restart")
	c.door_screen.replay_exit()
	check(c.model.door.stage=="outside" and not c.door_screen.exit_bell_played,"Ending can replay with a new single bell")
	c.door_screen.state.stage="end"; c.door_screen.finish_story(); c.door_screen.rebuild()
	var credits=finale().get_node("EndingCredits")
	check(credits!=null,"Departure leads directly into the cinema credits")
	credits.return_to_title(); await settle()
	await create_timer(1.5).timeout
	check(h.page=="title","Final exit returns to the menu")
	if OS.get_name()=="Windows" and DisplayServer.get_name()!="headless":
		check(h.lock_windows_size(),"Windows window blocks native resize and maximize")
	var report={"checks":checks,"failures":failures,"labelsAudited":labels_audited,"bellCount":bells,"status":"passed" if failures==0 else "failed"}
	var out=FileAccess.open(DEST+"report.json",FileAccess.WRITE); out.store_string(JSON.stringify(report,"  ")); out.close()
	print("STORY_FINALE_RESULT ",JSON.stringify(report))
	h.audio.shutdown(); h.music.shutdown(); h.queue_free(); h=null; c=null
	await settle(); quit(1 if failures else 0)
