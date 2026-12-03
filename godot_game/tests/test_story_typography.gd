extends "res://tests/test_ui_hierarchy.gd"
const TYPE_OUT="E:/LoseToLoop/playtest/story-typography-2026-10-16/"
const Type=preload("res://scripts/ui/story_typography.gd")
const Story=preload("res://scripts/ui/story_label.gd")
const Copy=preload("res://scripts/ui/chapter_copy.gd")
var labels_checked=0
var keys_checked=0

func shot(id: String) -> void:
	for i in range(14): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(TYPE_OUT+id+".png")

func audit(id: String) -> void:
	await settle()
	var count=0; var misplaced=[]; var lost=[]
	for n in all_controls(h.root):
		if not n is Story or not n.is_visible_in_tree() or n.text.is_empty(): continue
		labels_checked+=1; count+=1
		n.refresh()
		if n.reading.get_parsed_text()!=n.text: lost.append(n.text)
		if n.text_height()>n.size.y+2: misplaced.append({"text":n.text,"box":n.size,"height":n.text_height()})
		for part in Type.spans(n.text,n.context,n.semantic_role in ["body","guide","clue"]):
			if part.key: keys_checked+=1
	check(lost.is_empty(),id+": formatted display preserves all original characters "+str(lost))
	check(misplaced.is_empty(),id+": no text exceeds its reserved height "+str(misplaced))
	check(count>0,id+": uses shared story typography")
	await shot(id)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(TYPE_OUT)
	check(Type.font_for("body")!=Type.font_for("title") and Type.font_for("meta")!=Type.font_for("body"),"Three real HarmonyOS font weights")
	var source="按住右侧绳头向右拖动，再把绳圈向下拉出，最后把包装纸向上掀开"
	var parts=Type.spans(source,"parcel"); var joined=""; var count=0
	for part in parts:
		joined+=part.text
		if part.key: count+=1
	check(joined==source and count==3,"Emphasis never adds words and has a three-span budget")
	check(Type.spans("还没有发现新东西","overload").filter(func(p): return p.key).is_empty(),"No fabricated clues in ordinary prose")
	var paired=Copy.wrap("点击地面试听声音，与录音一致时再次点击确认前进，并查看连线路径",Type.D.FONT,19,312).split("\n")
	for i in range(1,paired.size()):
		check(not (paired[i-1].ends_with("再") and paired[i].begins_with("次")),"Word wrapping keeps 再次 together")
		check(not (paired[i-1].ends_with("路") and paired[i].begins_with("径")),"Word wrapping keeps 路径 together")
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); await settle()
	h.test_mode=true; h.preferences.path="user://type-qa.cfg"
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.fullscreen=false; h.preferences.reduced_motion=true
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.apply(root); await settle()
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://type-qa.json"
	c.model.flags={"lifted":true}; c.show("parcel"); await audit("01-parcel-guide")
	c.model.flags={"lifted":true,"parcel":true}
	for lesson in ["explore","parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag"]: c.model.tutorials[lesson]=99
	c.show("photo"); c.photo_back=true; c.show("photo"); await audit("02-photo-clue")
	c.show("box"); await audit("03-box")
	c.model.flags.box=true; c.model.flags.score=true; c.show("shelf"); await audit("04-shelf")
	c.model.flags.second=true; c.show("repair"); await audit("05-repair")
	c.model.flags.repaired=true; c.selected_record=2; c.show("player"); await audit("06-player")
	c.model.flags.joined=true; c.show("memory"); await audit("07-memory")
	c.model.flags.tag=true; c.model.flags.filed=true
	for i in range(5): c.model.climax.listen(i); c.model.climax.remember(i,i)
	c.show("climax"); await audit("08-recordings")
	c.climax_screen.selected=2; c.climax_screen.inspected_recording=0; c.climax_screen.rebuild(); await audit("09-recording-detail")
	c.model.overload.stage="rings"; c.model.tutorials["overload_rings"]=1
	c.show("overload"); c.overload_screen.note_open=true; c.overload_screen.rebuild(); await audit("10-ring-clue")
	c.model.overload.stage="awakening"; c.model.overload.beat=3
	c.show("overload"); await audit("11-late-story")
	c.model.mark("score","旧柜里的谱纸标注了通路的最左端和最右端高度")
	c.model.mark("photo_back","照片背面留着门槛和风铃的线索")
	c.show("notes"); await audit("12-notebook")
	var rich=all_controls(h.overlay).filter(func(n): return n is RichTextLabel and n.get_parent() is ScrollContainer)
	check(rich.size()==1 and rich[0].text.contains("[u]") and rich[0].get_parsed_text().contains("最左端"),"Notebook keeps clickable underlined sources and original clue body")
	c.show("box"); c.rewind.read_text("box","先完整听完第一张唱片，敲满 7 个音符后按底扣")
	var ctl=h.overlay.get_children().filter(func(n): return n.has_method("capsule_rect")).back()
	ctl.open_review(); await audit("13-review")
	check(ctl.reading.get_parsed_text().contains(c.rewind.readings[ctl.cursor].text),"Review retains original stored text")
	ctl.close_review()
	c.show("intro"); await settle(); c.opening.capture_mode=true; c.opening.beat=3; c.opening.subtitle.text=c.opening.LINES[3]; c.opening.elapsed=4
	await audit("14-opening")
	for resolution in [Vector2i(1440,1080),Vector2i(2400,1080),Vector2i(3840,2160)]:
		h.preferences.set_resolution(resolution); h.preferences.apply(root)
		c.model.flags={"parcel":true,"lifted":true}; c.model.tutorials.erase("melody"); c.show("box")
		await audit("guide-%dx%d"%[resolution.x,resolution.y])
		check(is_equal_approx(Type.D.FONT.oversampling,Type.D.BODY_FONT.oversampling) and is_equal_approx(Type.D.FONT.oversampling,Type.D.MEDIUM_FONT.oversampling),"All font weights use the same native raster sampling at "+str(resolution))
	check(keys_checked>15,"Visible clue emphasis is present across mainline chapters")
	print("STORY_TYPE_OK checks=",checks," failures=",failures," labels=",labels_checked," highlighted=",keys_checked)
	h.audio.shutdown(); h.queue_free(); h=null; c=null; await settle(); quit(1 if failures else 0)
