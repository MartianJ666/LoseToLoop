extends "res://scripts/rain_qa.gd"
const Lessons=preload("res://scripts/ui/puzzle_lessons.gd")
var scenarios=[
	["explore","room",[]], ["parcel","parcel",["lifted"]],
	["photo","photo",["lifted","parcel"]], ["melody","box",["lifted","parcel"]],
	["cabinet","cabinet",["parcel","box"]], ["books","shelf",["parcel","box","score"]],
	["clean","repair",["second"]], ["assemble","repair",["second","loosened"]],
	["listen","player",["parcel"]], ["sync","player",["parcel","repaired"]],
	["steps","memory",["joined"]], ["door","memory",["joined","door"]],
	["bell","bell",["returned"]], ["archive","file",["tag"]], ["tag","ending",["filed"]]]

func fixture(row: Array) -> void:
	chapter=preload("res://scripts/rain_chapter.gd").new(host)
	host.rain=chapter; host.rain_active=true; host.started=true
	chapter.model.path="user://tutorial_fixture.json"
	for flag in row[2]: chapter.model.flags[flag]=true
	if row[0]=="archive":
		for i in range(3):
			var id=chapter.model.Climax.ORDER[i]
			chapter.model.climax.listen(id); chapter.model.climax.remember(id,id); chapter.model.climax.place(id,i)
		chapter.model.climax.splice(); chapter.model.climax.shift_track(1,-2); chapter.model.climax.shift_track(2,3); chapter.model.climax.combine(); chapter.model.climax.reach_heartbeat()
		for i in range(3): chapter.model.climax.tap()
		chapter.model.climax.reveal_finished(); chapter.model.climax.keep(0)
	chapter.model.flags["intro_seen"]=true
	chapter.selected_record=2 if row[0]=="sync" else 1
	chapter.show(row[1]); await host.get_tree().process_frame; await host.get_tree().process_frame
	await host.await_idle()

func run(owner: Control) -> void:
	host=owner; touch="--touch" in OS.get_cmdline_user_args()
	Input.use_accumulated_input=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): captures=arg.trim_prefix("--capture=")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	await host.get_tree().create_timer(4.5).timeout
	# The independent capsule lesson has its own test; isolate object tutorials.
	host.preferences.rewind_learned=true
	host.preferences.fullscreen=false; host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(host.get_window()); host.fit()
	for row in scenarios:
		await fixture(row)
		var t=chapter.tutorial
		check(t.active and t.lesson==row[0],"First available interaction has the correct tutorial: "+row[0])
		check(Rect2(0,0,1280,630).encloses(t.card_box),"Instruction card fits without covering bottom navigation: "+row[0])
		for hole in t.holes: check(not t.card_box.intersects(hole),"Instruction does not cover the practice region: "+row[0])
		await shot("lesson-"+row[0])
		var flags=chapter.model.flags.duplicate()
		var path=chapter.model.path
		await point(t.close.position+t.close.size*.5)
		check(not t.active and chapter.model.tutorials[row[0]]==99,"Real skip button closes and persists: "+row[0])
		check(chapter.model.flags==flags,"Skip grants no solution or story progress: "+row[0])
		chapter.show(row[1]); await host.get_tree().process_frame; await host.get_tree().process_frame
		check(not chapter.tutorial.active,"Returning does not repeat the lesson: "+row[0])
		await point(chapter.tutorial.help.position+chapter.tutorial.help.size*.5)
		check(chapter.tutorial.active,"Original vector help icon reopens lesson: "+row[0])
		check(chapter.model.flags==flags,"Reopening a lesson does not change puzzle state: "+row[0])
		check(FileAccess.file_exists(path),"Teaching progress is written to isolated profile")
		# Render each later teaching beat too; narrow slips must stay readable and
		# never cover the work area as the verb changes.
		for index in range(1,Lessons.lessons(row[0],chapter).size()):
			chapter.model.tutorials[row[0]]=index
			if row[0]=="parcel": chapter.model.parcel_step=index
			if row[0]=="clean": chapter.cleaning=true
			if row[0]=="assemble": chapter.selected_piece=0
			if row[0]=="steps": chapter.route_preview=0
			chapter.show(row[1]); await host.get_tree().process_frame; await host.get_tree().process_frame
			t=chapter.tutorial
			check(t.active and t.last_index==index,"Later teaching beat appears: %s/%d"%[row[0],index])
			check(Rect2(0,0,1280,630).encloses(t.card_box),"Later beat fits: %s/%d"%[row[0],index])
			check(not t.close.words,"Toolbar uses drawn icon after initial explanation")
			for hole in t.holes: check(not t.card_box.intersects(hole),"Later instruction leaves practice visible: %s/%d"%[row[0],index])
			await shot("lesson-%s-%d"%[row[0],index])
	# A blocked click cannot operate a different module behind the scrim.
	await fixture(scenarios[0]); await point(Vector2(450,405))
	check(chapter.view=="room" and not chapter.model.has("lifted"),"Outside click cannot enter the cabinet during first object practice")
	await click("拿起湿纸包裹")
	check(chapter.view=="parcel" and chapter.tutorial.active,"Target click reaches the real parcel puzzle")
	await point(Vector2(642,357),Vector2(746,357))
	check(chapter.model.parcel_step==1 and chapter.model.tutorials.parcel==1,"Real cord pull advances teaching and puzzle by exactly one step")
	chapter.persist(); var save_path=chapter.model.path
	var resumed=preload("res://scripts/rain_state.gd").new(); resumed.path=save_path
	check(resumed.load_save() and resumed.tutorials.parcel==1,"Partial tutorial survives save/load")
	chapter.model=resumed; chapter.show("parcel"); await host.get_tree().process_frame; await host.get_tree().process_frame
	check(chapter.tutorial.last_index==1,"Resume asks for the current loop, not the removed cord")
	await point(Vector2(610,343),Vector2(610,450)); await point(Vector2(500,244),Vector2(500,136))
	check(chapter.model.has("parcel") and chapter.model.tutorials.parcel==3,"Actual guided drags open package without an extra continue screen")
	# Interrupted cleaning returns the tool but preserves the teaching stage.
	await fixture(scenarios[6]); await click("拿起清理工具")
	check(chapter.model.tutorials.clean==1,"Taking real tool advances tutorial")
	chapter.cleaning=false; chapter.show("repair"); await host.get_tree().process_frame; await host.get_tree().process_frame
	check(chapter.tutorial.active and chapter.tutorial.allowed(Vector2(900,460)),"Resumed cleanup still lets player retrieve the tool")
	await click("拿起清理工具"); await point(Vector2(420,341),Vector2(420,239))
	check(chapter.model.clean_seams[0] and chapter.model.tutorials.clean==2,"Real cleaning stroke completes lesson without cleaning other seams")
	check(chapter.model.clean_seams.count(true)==1,"Guide does not solve the rest of the cleanup")
	# Old saves with no tutorial field remain loadable; malformed teaching data is rejected.
	var data=JSON.parse_string(FileAccess.get_file_as_string(chapter.model.path)); data.erase("tutorials")
	check(chapter.model.valid(data),"Old v0.6.3 schema migrates without tutorial field")
	data["tutorials"]={"parcel":"wrong"}; check(not chapter.model.valid(data),"Malformed teaching data is rejected")
	data["tutorials"]={"parcel":-1}; check(not chapter.model.valid(data),"Negative stage is rejected")
	data["tutorials"]={"parcel":100}; check(not chapter.model.valid(data),"Out-of-range stage is rejected")
	for dimensions in [Vector2i(1440,1080),Vector2i(2340,1080),Vector2i(1920,1080)]:
		host.preferences.set_resolution(dimensions); host.preferences.apply(host.get_window()); host.fit()
		await fixture(scenarios[7])
		check(host.content_bounds.encloses(chapter.tutorial.card_box),"Small assembly slip stays in scene at %s"%dimensions)
		await shot("aspect-%dx%d"%[dimensions.x,dimensions.y])
	host.preferences.reduced_motion=true; await fixture(scenarios[1])
	check(chapter.tutorial.panel.position==chapter.tutorial.card_box.position,"Reduced motion avoids panel slide")
	await shot("reduced-motion")
	if not captures.is_empty():
		var f=FileAccess.open(captures+"/tutorial-report.json",FileAccess.WRITE)
		f.store_string(JSON.stringify({"checks":checks,"modules":15,"input":"emulated touch" if touch else "engine mouse events","profile":OS.get_user_data_dir()},"  ")); f.close()
	print("TUTORIAL_QA_OK: ",checks," checks, 15 modules, save migration, skip, replay, gestures and aspect ratios")
	host.audio.shutdown(); host.get_tree().quit()
