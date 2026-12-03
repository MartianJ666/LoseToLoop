extends SceneTree
const Rain=preload("res://scripts/rain_chapter.gd")
const Model=preload("res://scripts/rain_state.gd")
const Action=preload("res://scripts/ui/action_button.gd")
const OUT="E:/LoseToLoop/editions/english-v1.0.2/qa/pages/"
var h: Control
var c: RefCounted
var checks=0
var issues: Array[String]=[]
var cases=0
var context=""

func _initialize() -> void: call_deferred("run")
func verify(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		issues.append(context+": "+why)
func wait(seconds: float=.12) -> void: await create_timer(seconds).timeout

func buttons(node: Node, result: Array[Button]) -> void:
	if node is Button and node.is_visible_in_tree():
		if node is Action and (not node.text.is_empty() or not node.symbol.is_empty()): result.append(node)
	for child in node.get_children(): buttons(child,result)

func scan_text(node: Node) -> void:
	if node is CanvasItem and not node.is_visible_in_tree(): return
	if node is Label or node is Button or node is RichTextLabel:
		var displayed=Localization.tr_text(node.text)
		verify(not Localization.cjk.search(displayed),"Untranslated visible text: "+node.text)
	if node is Control:
		for caption in [node.tooltip_text,node.accessibility_name]:
			if not caption.is_empty():
				verify(not Localization.cjk.search(Localization.tr_text(caption)),"Untranslated tooltip: "+caption)
	if "pixel_captions" in node:
		for caption in node.pixel_captions:
			verify(not Localization.cjk.search(Localization.tr_text(caption.value)),"Untranslated artwork caption: "+caption.value)
	for child in node.get_children(): scan_text(child)

func scan() -> void:
	scan_text(h.root)
	if is_instance_valid(c.guide_card):
		var g=c.guide
		var f=c.feedback
		verify(g.position.y+g.size.y<=88,"Guide leaves header: "+g.text)
		if f.visible:
			verify(f.position.y+f.size.y<=90,"Feedback leaves header: "+f.text)
			verify(g.position.y+g.size.y<=f.position.y,"Header text overlaps: "+g.text)
	var actions: Array[Button]=[]
	buttons(h.overlay,actions)
	var inverse=h.root.get_global_transform_with_canvas().affine_inverse()
	var boxes: Array[Rect2]=[]
	for b in actions:
		var r: Rect2=inverse*b.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,b.size)
		boxes.append(r)
		var title=b.text if not b.text.is_empty() else str(b.get_meta("functional_caption",b.accessibility_name))
		verify(h.content_bounds.grow(1).encloses(r),"Button leaves viewport: "+title+" "+str(r))
		if is_instance_valid(b.caption_label) and b.caption_label.visible:
			var label=b.caption_label
			var font=label.get_theme_font("font")
			var ink=font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_CENTER,maxf(1,b.size.x-18),label.get_theme_font_size("font_size"))
			verify(ink.y<=b.size.y+1,"Caption exceeds button height: "+title)
			verify(label.get_theme_font_size("font_size")>=16,"Caption is squeezed too small: "+title+" / "+label.text+" "+str(b.size))
	for i in actions.size():
		for j in range(i):
			# Layered first-use sheets intentionally cover the underlying controls.
			if actions[i].disabled or actions[j].disabled: continue
			var overlap=boxes[i].intersection(boxes[j])
			verify(overlap.get_area()<4,"Overlapping actions: "+actions[i].text+" / "+actions[j].text+" "+str(overlap))
	for child in h.overlay.get_children():
		if child is Label:
			verify(not child.text.begins_with("已保存，"),"Persistent save footer is still present")
	if c.view=="player" and c.selected_record==2:
		var panel=Rect2(820,196,352,416)
		for i in actions.size():
			if actions[i].text.begins_with("只听") or actions[i].text.begins_with("起点") or actions[i].text=="复原":
				verify(panel.grow(-8).encloses(boxes[i]),"Player action leaves its panel: "+actions[i].text)
	if c.view=="overload" and c.model.overload.stage=="rings":
		var ring_actions=[]
		for b in actions:
			if b.text in ["翻看压痕","试开盒扣"]: ring_actions.append(b)
		verify(ring_actions.size()==2 and ring_actions[0].size.is_equal_approx(ring_actions[1].size),"Copper-ring right actions must have matching sizes")
		for child in c.overload_screen.ui.get_children():
			if child is Label and child.text in ["外环","中环","内环"]:
				verify(child.vertical_alignment==VERTICAL_ALIGNMENT_CENTER,"Ring label is not vertically centered")

func fixture() -> void:
	c.model=Model.new(); c.model.path="user://all-pages-layout.json"
	c.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"shelf":true,"second":true,"loosened":true,"repaired":true,"low":true,"high":true,"joined":true,"returned":true,"tag":true,"filed":true}
	for key in ["explore","parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag","overload_unwrap","overload_rings","overload_routing","overload_etch","door_order","door_spacing","door_needle","door_door"]: c.model.tutorials[key]=99
	c.selected_record=2
	c.history.clear(); c.replaying_departure=false
	c.model.climax.heard=[true,true,true,true,true]; c.model.climax.named=[true,true,true,true,true]

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	await wait(5)
	h.test_mode=true; h.preferences.path="user://all-pages-preferences.cfg"
	h.preferences.fullscreen=false; h.preferences.custom_cursor=false
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.clear(h.overlay)
	c=Rain.new(h); h.rain=c; h.rain_active=true; h.started=true
	var pages=[]
	for view in ["room","parcel","box","cabinet","shelf","repair","player","memory","bell","photo","letter","ledger","notes","file","ending"]: pages.append([view,""])
	for stage in ["collect","align","heartbeat","choose","resolved"]: pages.append(["climax",stage])
	for stage in ["arrival","unwrap","contents","rings","needle","lake","awakening","surge","threshold","retreat","heartbeat","develop","routing","etch","seal","waiting"]: pages.append(["overload",stage])
	for stage in ["return","order","spacing","needle","parcel","recognition","door","outside"]: pages.append(["door",stage])
	for language in ["en"]:
		Localization.set_language(language)
		for resolution in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2608,1200)]:
			h.preferences.set_resolution(resolution); h.preferences.apply(root); h.fit()
			for page in pages:
				fixture()
				if page[0]=="climax": c.model.climax.stage=page[1]
				if page[0]=="overload": c.model.overload.stage=page[1]
				if page[0]=="door": c.model.overload.stage="waiting"; c.model.door.stage=page[1]
				if page[0]=="box": c.model.flags.erase("box")
				if page[0]=="shelf": c.model.flags.erase("shelf"); c.model.flags.erase("second")
				if page[0]=="repair": c.model.flags.erase("repaired")
				if page[0]=="player": c.model.flags.erase("joined")
				context="%s-%dx%d-%s-%s"%[language,resolution.x,resolution.y,page[0],page[1]]
				c.show(page[0]); await wait(); h.fit(); await process_frame
				scan(); cases+=1
				if resolution==Vector2i(1920,1080):
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(OUT+context+".png")
	for extra in ["title","settings","pause","opening","credits"]:
		context="extra-"+extra
		if extra=="title": h.show_title()
		elif extra=="settings": h.show_settings()
		elif extra=="pause":
			c.model.flags.erase("intro_seen"); c.show("intro"); c.opening.toggle_pause()
		elif extra=="opening":
			c.model.flags.erase("intro_seen"); c.show("intro")
		elif extra=="credits":
			c.show("room")
			var credits=load("res://scripts/ui/ending_credits.gd").new(); credits.host=h
			h.overlay.add_child(credits); credits.manual_clock=true; credits.seek(26)
		await wait(.6); scan_text(h.root)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT+context+".png")
		if extra=="settings": verify(h.settings_preferences.language_button==null,"Language selector remains in English-only settings")
	for source_text in Localization.missing:
		verify(false,"Missing translation requested by renderer: "+source_text)
	c.stop(); h.audio.shutdown(); h.music.shutdown(); h.queue_free(); await wait(.2)
	var report={"cases":cases,"checks":checks,"issues":issues}
	var file=FileAccess.open(OUT+"report.json",FileAccess.WRITE); file.store_string(JSON.stringify(report,"  ")); file.close()
	for issue in issues: print("UI_LAYOUT_ISSUE ",issue)
	print("FULL_UI_POLISH: ",cases," cases, ",checks," checks, ",issues.size()," issues")
	quit(1 if not issues.is_empty() else 0)
