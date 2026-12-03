extends SceneTree
const OUT="E:/LoseToLoop/playtest/v0.9.5/repair-followup/"
const StoryLabel=preload("res://scripts/ui/story_label.gd")
var h: Control
var c: RefCounted
var checks=0
var failures=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func _initialize() -> void: call_deferred("run")
func settle() -> void:
	for i in range(10): await process_frame
func audit(node: Node) -> void:
	for child in node.get_children():
		if child is StoryLabel and child.is_visible_in_tree() and not child.text.is_empty():
			child.refresh()
			check(child.text_height()<=child.size.y+2,"Text fits: "+child.text)
		audit(child)
func shot(id: String) -> void:
	await settle(); audit(h.overlay)
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+id+".png")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true; h.preferences.mobile_override=true
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(root)
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://repair_ui_qa.json"
	c.model.flags={"intro_seen":true,"parcel":true,"box":true,"score":true,"shelf":true,"second":true,"loosened":true}
	c.model.tutorials.assemble=99
	c.rewind.reset(c); c.selected_piece=0; c.drag_position=Vector2(467,285); c.show("repair")
	await shot("01-wrong-direction-preview")
	c.gesture(Vector2(467,285),Vector2(467,285),-1)
	check(c.model.pieces.count(-1)==6 and c.selected_piece==0,"Bad tap keeps piece selected and board empty")
	check(c.report_text.contains("朝向不合"),"Bad tap explains why the piece stayed in hand")
	await shot("02-rejected-with-feedback")
	while c.model.rotations[0]!=0: c.model.rotate_piece(0)
	c.drag_position=Vector2(467,285); c.show("repair")
	await shot("03-correct-direction-preview")
	c.gesture(Vector2(467,285),Vector2(467,285),-1)
	check(c.model.pieces[0]==0 and c.selected_piece==-1,"Matching outline places exactly once and clears selection")
	await shot("04-valid-placement")
	c.model.pieces=[2,1,0,3,4,5]; c.model.rotations=[2,0,4,0,0,0]; c.inspected_seam=0; c.loupe_expanded=true; c.show("repair")
	await shot("05-visible-groove-gap")
	c.model.pieces=[0,1,2,3,4,5]; c.model.rotations=[0,0,0,0,0,0]; c.show("repair")
	await shot("06-continuous-grooves")
	check(c.model.verify_record(),"Physically continuous record completes")
	c.model.flags.filed=true
	c.model.flags.tag=true
	for row in [["climax","collect"],["climax","align"],["door","order"],["door","spacing"],["door","needle"],["overload","routing"]]:
		if row[0]=="climax": c.model.climax.stage=row[1]
		elif row[0]=="door": c.model.door.stage=row[1]; c.model.overload.stage="waiting"
		else: c.model.overload.stage=row[1]; c.model.tutorials["overload_routing"]=1
		c.show(row[0]); await shot("guide-"+row[0]+"-"+row[1])
		c.show("notes"); c.reveal_hint()
		check(c.model.hint_level==1,"New later puzzle starts at goal guidance: "+str(row))
		check(c.model.event_log.back().text==preload("res://scripts/ui/puzzle_briefs.gd").lines(row[0],row[1])[0],"Notebook hint matches active puzzle")
		await shot("notes-"+row[0]+"-"+row[1])
	h.music.shutdown(); c.stop(); h.rain=null; h.free(); c.host=null; c=null
	await settle()
	print("REPAIR_UI_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
