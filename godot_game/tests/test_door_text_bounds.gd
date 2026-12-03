extends "res://tests/test_ui_hierarchy.gd"

const Door=preload("res://scripts/ui/door_chapter.gd")
const StoryLabel=preload("res://scripts/ui/story_label.gd")
const CAPTURES="E:/LoseToLoop/playtest/player-audit-2026-10-16/text-fix/"
var audited_labels=0

func audit_text(screen: Control, id: String) -> void:
	await settle()
	for node in screen.ui.get_children():
		if not node is StoryLabel or node.text.is_empty(): continue
		node.refresh()
		audited_labels+=1
		check(node.get_rect().end.x<=1280.5,id+": label right edge / "+node.text)
		check(node.reading.get_content_width()<=node.size.x+1,id+": rendered width / "+node.text)
		check(node.text_height()<=node.size.y+1,id+": all lines visible / "+node.text)
		check(node.reading.get_parsed_text().replace("\n","")==node.text.replace("\n",""),id+": original wording preserved except wrapping")
		for line in node.reading.get_parsed_text().split("\n"):
			if not line.is_empty(): check(not line[0] in preload("res://scripts/ui/chapter_copy.gd").CLOSING,id+": no closing punctuation at line start")
		if node.semantic_role=="guide" and node.position.y==152:
			for other in screen.ui.get_children():
				if other is StoryLabel and other.position.x==90:
					check(not node.get_rect().intersects(other.get_rect()),id+": feedback avoids narrative quote")

func capture_frame(id: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(CAPTURES+id+".png")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(CAPTURES)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); await settle()
	h.test_mode=true; h.preferences.path="user://door-text-bounds.cfg"
	h.preferences.reduced_motion=true; h.preferences.fullscreen=false
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://door-text-bounds.json"
	c.model.flags={"filed":true,"tag":true,"returned":true,"intro_seen":true}
	var overload=c.model.overload
	overload.stage="waiting"; overload.knot=3; overload.photo_seen=true
	overload.rings=[0,2,5]; overload.needle_taken=true; overload.taps=3
	overload.routes=[0,1,1,1,1,1]; overload.pressed_beats=3; overload.seal_step=4
	for stage in ["order","spacing","needle","door"]: c.model.tutorials["door_"+stage]=1
	c.show("door"); await settle()
	var screen=c.door_screen
	for stage in c.model.door.STAGES:
		c.model.door.stage=stage
		var lines=Door.ReturnLines if stage=="return" else Door.RecognitionLines if stage=="recognition" else Door.OutsideLines if stage=="outside" else [""]
		for beat in range(lines.size()):
			c.model.door.beat=beat; screen.notice=""; screen.lesson_open=false; screen.rebuild()
			await audit_text(screen,stage+str(beat))
	for resolution in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2400,1080),Vector2i(3840,2160)]:
		h.preferences.set_resolution(resolution); h.preferences.apply(root); await settle()
		c.model.door.stage="order"; c.model.door.order=c.model.door.ORDER.duplicate()
		screen.check_order()
		check(screen.notice=="从走廊里的孩子开始，再找少年、门口的唱片和雨夜。","Exact reported hint is unchanged")
		await audit_text(screen,"order-error-"+str(resolution)); await capture_frame("order-%dx%d"%[resolution.x,resolution.y])
		c.model.door.stage="spacing"; c.model.door.gaps=[1,1,1,1,1]; screen.check_spacing()
		await audit_text(screen,"spacing-error-"+str(resolution))
		c.model.door.stage="needle"; c.model.door.focus=[false,false,false,false,false,false]; screen.place_needle()
		await audit_text(screen,"needle-error-"+str(resolution))
		for stage in ["order","spacing","needle","door"]:
			c.model.door.stage=stage; screen.notice=""; screen.lesson_open=true; screen.rebuild()
			await audit_text(screen,"lesson-"+stage+str(resolution))
	print("DOOR_TEXT_BOUNDS: checks=",checks," labels=",audited_labels," failures=",failures)
	c.stop(); h.audio.shutdown(); h.music.set_process(false); h.music.shutdown(); h.rain_active=false; h.rain=null
	await create_timer(.15).timeout
	h.free(); h=null; c.host=null; c=null; await settle(); quit(1 if failures else 0)
