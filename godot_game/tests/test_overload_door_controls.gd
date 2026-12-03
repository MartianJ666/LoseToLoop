extends SceneTree

var h: Control
var c: RefCounted
var checks=0
var failures=0
var screens=0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)

func settle() -> void:
	for i in range(4): await process_frame

func find(screen: Control, value: String) -> Button:
	for b in screen.ui.get_children():
		if b is Button and b.text==value: return b
	return null

func audit(screen: Control, id: String) -> void:
	await settle()
	screens+=1
	var buttons=[]
	for b in screen.ui.get_children():
		if not b is Button: continue
		check(Rect2(0,0,1280,720).encloses(b.get_rect()),id+": button bounds / "+b.text)
		check(b.size.x>=44 and b.size.y>=44,id+": minimum touch area / "+b.text)
		if b.text.is_empty(): continue
		var card=screen.state.stage=="needle" and screen==c.door_screen and b.position.y<500
		if not card:
			check(b.size.x<=240 and b.size.y==44,id+": compact functional control / "+b.text)
		buttons.append(b)
	for i in range(buttons.size()):
		for j in range(i+1,buttons.size()):
			check(not buttons[i].get_rect().intersects(buttons[j].get_rect()),id+": controls do not overlap")

func run() -> void:
	check(DisplayServer.get_name()=="headless","Run only with --headless and isolated APPDATA")
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://overload-door-controls.json"
	c.model.flags={"tag":true,"filed":true,"intro_seen":true}
	for stage in ["unwrap","rings","routing","etch"]: c.model.tutorials["overload_"+stage]=1
	for stage in ["order","spacing","needle","door"]: c.model.tutorials["door_"+stage]=1
	c.show("overload")
	var overload=c.overload_screen
	overload.set_process(false)
	for locale in ["zh","en"]:
		Localization.set_language(locale)
		for stage in overload.T.STAGES:
			overload.state.stage=stage; overload.state.beat=0; overload.state.seal_step=0
			overload.paused=false; overload.lesson_open=false; overload.hint=""; overload.route_choice=-1; overload.note_open=false
			overload.rebuild()
			await audit(overload,locale+"/overload/"+stage)
			if stage=="rings":
				var arrows=[]
				for b in overload.controls:
					if b.text in ["←","→"]:
						arrows.append(b); check(b.size==Vector2(48,44),"Ring arrow 48x44")
				var labels=[]
				for label in overload.ui.get_children():
					if label is Label and label.position.x==78 and label.size==Vector2(96,44): labels.append(label)
				check(labels.size()==3,"All ring labels remain present")
				for i in range(labels.size()):
					check(labels[i].vertical_alignment==VERTICAL_ALIGNMENT_CENTER,"Ring text vertically centered")
					check(labels[i].get_rect().get_center().y==arrows[i*2].get_rect().get_center().y,"Ring label and arrows share center")
				var note=find(overload,"翻看压痕"); var release=find(overload,"试开盒扣")
				check(note.size==Vector2(192,44) and release.size==note.size and note.position.x==release.position.x,"Ring actions share 192x44 and left edge")
				note.grab_focus(); note.pressed.emit(); await settle()
				check(root.gui_get_focus_owner()==find(overload,"收起照片"),"Ring focus survives caption change")
			if stage=="routing":
				overload.route_choice=0; overload.hint="检测到死循环，请调整该循环上的接点"; overload.rebuild()
				await audit(overload,locale+"/routing/choice")
				var previous: Button=null
				for b in overload.controls:
					if b.text.begins_with("接到"):
						check(not overload.hint_label.get_rect().intersects(b.get_rect()),"Routing hint avoids destination controls")
					if b.text.begins_with("0"):
						check(b.size==Vector2(240,44),"Route list row is 240x44")
						if previous: check(b.position.y-previous.position.y>=46,"Route list pitch >=46")
						previous=b
			if stage=="seal":
				for step in range(4):
					overload.state.seal_step=step; overload.rebuild()
					await audit(overload,locale+"/seal/"+str(step))
			if stage in ["unwrap","rings","routing","etch"]:
				overload.lesson_open=true; overload.rebuild(); await settle()
				var start=find(overload,"开始操作")
				check(start!=null and start.size==Vector2(192,44),"Compact overload lesson action")
				overload.lesson_open=false
	c.model.overload.stage="waiting"; c.show("door")
	var door=c.door_screen
	door.set_process(false)
	for locale in ["zh","en"]:
		Localization.set_language(locale)
		for stage in ["return","order","spacing","needle","recognition"]:
			door.state.stage=stage; door.state.beat=0; door.lesson_open=false; door.rebuild()
			await audit(door,locale+"/door/"+stage)
			if stage=="order":
				for b in door.ui.get_children():
					if b is Button and b.text.is_empty(): check(b.size==Vector2(335,85),"Ordering card hit area preserved")
			if stage=="needle":
				for b in door.ui.get_children():
					if b is Button and b.position.y<500: check(b.size==Vector2(324,78),"Foreground memory card hit area preserved")
			if stage=="spacing":
				var gap_button=find(door,"短  ↻"); var at=gap_button.position
				gap_button.grab_focus(); gap_button.pressed.emit(); await settle()
				check(root.gui_get_focus_owner()!=null and root.gui_get_focus_owner().position==at,"Gap focus survives caption change")
			if stage in ["order","spacing","needle"]:
				door.lesson_open=true; door.rebuild(); await settle()
				var start=find(door,"开始操作")
				check(start.size==Vector2(192,44) and start.has_focus(),"Lesson takes focus")
				for b in door.ui.get_children():
					if b is Button and b!=start: check(b.disabled,"Lesson blocks keyboard activation behind paper")
	print("OVERLOAD_DOOR_CONTROLS: screens=",screens," checks=",checks," failures=",failures)
	c.stop(); h.audio.shutdown(); h.music.set_process(false); h.music.shutdown(); h.rain_active=false; h.rain=null
	await create_timer(.15).timeout
	h.free(); h=null; c.host=null; c=null
	await settle(); quit(1 if failures else 0)
