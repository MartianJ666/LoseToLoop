extends SceneTree

var host: Control
const OUT="E:/LoseToLoop/playtest/localization/"

func _initialize() -> void:
	print("LOCALIZATION_TEST_INIT")
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_texture().get_image().save_png(OUT+name+".png")

func collect_missing(node: Node, found: Dictionary) -> void:
	for child in node.get_children():
		if (child is Label or child is Button) and child.is_visible_in_tree() and not child.text.is_empty():
			Localization.tr_text(child.text)
		collect_missing(child,found)

func collect_overflow(node: Node, found: Dictionary) -> void:
	for child in node.get_children():
		if child is CanvasItem and not child.is_visible_in_tree():
			continue
		var has_caption_child=child is Button and child.get_children().any(func(item): return item is Label)
		var native_text_visible=child is Button and child.get_theme_color("font_color").a>0.01
		if child is Button and native_text_visible and not has_caption_child and not child.text.is_empty() and child.size.x>2 and child.size.y>2:
			var rendered=Localization.tr_text(child.text)
			var font=child.get_theme_font("font")
			var font_size=child.get_theme_font_size("font_size")
			var width=maxf(1,child.size.x-18)
			var wrapped=child.autowrap_mode!=TextServer.AUTOWRAP_OFF
			var measured=font.get_multiline_string_size(rendered,HORIZONTAL_ALIGNMENT_CENTER,width,font_size) if wrapped else font.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
			if (not wrapped and measured.x>child.size.x-6) or (wrapped and measured.y>child.size.y-4):
				found[child.get_path()]=[child.text,rendered,child.size,measured]
		elif child is RichTextLabel and not child.scroll_active and child.size.y>2:
			var content_height=child.get_parent().text_height() if child.get_parent().has_method("text_height") else child.get_content_height()
			var tolerance=2 if child.get_parent().has_method("text_height") else 6
			if content_height>child.size.y+tolerance:
				found[child.get_path()]=[child.text,child.size,content_height]
		collect_overflow(child,found)

func collect_text_boxes(node: Node, boxes: Array) -> void:
	for child in node.get_children():
		if child is CanvasItem and not child.is_visible_in_tree():
			continue
		if child is Label and not child.text.is_empty() and child.modulate.a>.02:
			var rendered=Localization.tr_text(child.text)
			if not rendered.strip_edges().is_empty():
				var height=child.size.y
				var width=child.size.x
				var at=child.global_position
				if child.has_method("text_height"):
					height=minf(child.size.y,child.text_height())
					width=minf(width,child.reading.get_content_width())
					at+=child.reading.position
				else:
					var font=child.get_theme_font("font")
					var px=child.get_theme_font_size("font_size")
					var actual=font.get_multiline_string_size(rendered,child.horizontal_alignment,width,px)
					height=minf(height,actual.y)
					width=minf(width,actual.x)
					if child.vertical_alignment==VERTICAL_ALIGNMENT_CENTER: at.y+=(child.size.y-height)*.5
					elif child.vertical_alignment==VERTICAL_ALIGNMENT_BOTTOM: at.y+=child.size.y-height
				if child.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER: at.x+=(child.size.x-width)*.5
				elif child.horizontal_alignment==HORIZONTAL_ALIGNMENT_RIGHT: at.x+=child.size.x-width
				boxes.append({"path":child.get_path(),"text":rendered,"rect":Rect2(at,Vector2(width,height))})
		collect_text_boxes(child,boxes)

func collect_text_overlaps(node: Node, found: Dictionary) -> void:
	var boxes=[]
	collect_text_boxes(node,boxes)
	for left in range(boxes.size()):
		for right in range(left+1,boxes.size()):
			var intersection: Rect2=boxes[left].rect.intersection(boxes[right].rect)
			if intersection.size.x>3 and intersection.size.y>3:
				found[boxes[left].text+" <> "+boxes[right].text]=[boxes[left].path,boxes[right].path,intersection]

func run() -> void:
	print("LOCALIZATION_TEST_RUN")
	var cfg=ConfigFile.new()
	cfg.set_value("settings","language","en")
	cfg.set_value("settings","language_selected",true)
	cfg.save("user://qa_preferences.cfg")
	print("LOCALIZATION_TEST_CONFIG")
	host=load("res://scenes/main.tscn").instantiate()
	host.test_mode=true
	print("LOCALIZATION_TEST_INSTANTIATED")
	root.add_child(host)
	current_scene=host
	host.preferences.language="en"
	host.preferences.language_selected=true
	Localization.set_language("en")
	print("LOCALIZATION_TEST_ADDED")
	await process_frame
	print("LOCALIZATION_TEST_FRAME")
	await create_timer(5.2).timeout
	print("LOCALIZATION_TEST_SPLASH_DONE")
	var overflow={}
	var text_overlaps={}
	var all_missing={}
	await create_timer(.5).timeout
	await shot("01-title-en")
	collect_overflow(host.root,overflow)
	collect_text_overlaps(host.overlay,text_overlaps)
	host.show_settings()
	await create_timer(.5).timeout
	await shot("02-settings-en")
	collect_overflow(host.root,overflow)
	collect_text_overlaps(host.overlay,text_overlaps)
	var language_button=host.settings_preferences.language_button
	assert(language_button!=null,"English language control is missing from Settings")
	language_button.pressed.emit()
	language_button.choose(language_button.choices[0])
	await create_timer(.7).timeout
	assert(Localization.language=="zh","Settings did not switch to Chinese")
	assert(TranslationServer.translate("保存并返回标题")=="保存并返回标题","Native controls fell back to English in Chinese mode")
	await shot("05-settings-zh")
	var chinese_language_button=host.settings_preferences.language_button
	assert(chinese_language_button!=null,"Chinese language control is missing from Settings")
	chinese_language_button.pressed.emit()
	chinese_language_button.choose(chinese_language_button.choices[1])
	await create_timer(.7).timeout
	assert(Localization.language=="en","Settings did not switch back to English")
	assert(TranslationServer.translate("保存并返回标题")=="Save & Return to Title","Native controls did not switch to English")
	var chapter=load("res://scripts/rain_chapter.gd").new(host)
	host.rain=chapter; host.rain_active=true; host.started=true
	host.preferences.rewind_learned=true
	host.preferences.rewind_words_seen=true
	chapter.model.path="user://localization-test.json"
	chapter.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"second":true,"loosened":true,"repaired":true,"joined":true,"tag":true,"returned":true,"door":true,"memory_exchange":true,"filed":true}
	chapter.model.tutorials={"explore":99,"parcel":99,"photo":99,"melody":99,"cabinet":99,"books":99,"clean":99,"assemble":99,"listen":99,"sync":99,"steps":99,"door":99,"bell":99,"archive":99,"tag":99}
	chapter.show("room")
	await create_timer(.5).timeout
	await shot("03-room-en")
	chapter.show("repair")
	await create_timer(.5).timeout
	await shot("04-repair-en")
	for view in ["parcel","photo","box","cabinet","shelf","player","memory","bell","file","ending","notes"]:
		chapter.show(view)
		await create_timer(.28).timeout
		await shot("20-"+view+"-en")
		collect_missing(host.overlay,{})
		collect_overflow(host.root,overflow)
		collect_text_overlaps(host.overlay,text_overlaps)
	chapter.model.climax.stage="collect"
	chapter.show("climax")
	await create_timer(.4).timeout
	await shot("30-climax-en")
	collect_missing(host.overlay,{})
	collect_overflow(host.root,overflow)
	collect_text_overlaps(host.overlay,text_overlaps)
	chapter.model.overload.stage="arrival"
	chapter.show("overload")
	await create_timer(.4).timeout
	await shot("31-overload-en")
	collect_missing(host.overlay,{})
	collect_overflow(host.root,overflow)
	collect_text_overlaps(host.overlay,text_overlaps)
	chapter.model.door.stage="return"
	chapter.model.door.beat=0
	chapter.model.overload.stage="waiting"
	chapter.show("door")
	await create_timer(.4).timeout
	await shot("32-door-en")
	collect_missing(host.overlay,{})
	collect_overflow(host.root,overflow)
	collect_text_overlaps(host.overlay,text_overlaps)
	# Exercise the sub-states that ordinary page-only captures do not reach.
	for language in ["en","zh"]:
		all_missing.merge(Localization.missing)
		Localization.set_language(language)
		host.preferences.language=language
		for lesson in ["overload_rings","overload_routing","door_order","door_spacing","door_needle","door_door"]:
			chapter.model.tutorials[lesson]=99
		for stage in ["collect","align","choose","resolved"]:
			chapter.model.climax.stage=stage
			chapter.model.climax.choice=1 if stage=="resolved" else -1
			chapter.show("climax")
			await create_timer(.25).timeout
			await shot("40-climax-"+stage+"-"+language)
			collect_overflow(host.root,overflow)
			collect_text_overlaps(host.overlay,text_overlaps)
			collect_missing(host.overlay,{})
		chapter.model.climax.stage="collect"
		chapter.show("climax")
		chapter.climax_screen.naming_id=3
		chapter.climax_screen.rebuild()
		await create_timer(.25).timeout
		await shot("40-climax-naming-"+language)
		collect_overflow(host.root,overflow)
		collect_missing(host.overlay,{})
		for stage in ["unwrap","contents","rings","needle","lake","threshold","routing","etch","seal","waiting"]:
			chapter.model.overload.stage=stage
			chapter.show("overload")
			chapter.overload_screen.lesson_open=false
			chapter.overload_screen.paused=false
			chapter.overload_screen.rebuild()
			await create_timer(.25).timeout
			await shot("41-overload-"+stage+"-"+language)
			collect_overflow(host.root,overflow)
			collect_text_overlaps(host.overlay,text_overlaps)
			collect_missing(host.overlay,{})
		chapter.model.overload.stage="rings"
		chapter.show("overload")
		chapter.overload_screen.open_lesson()
		await create_timer(.25).timeout
		await shot("41-overload-guide-"+language)
		collect_overflow(host.root,overflow)
		collect_missing(host.overlay,{})
		for stage in ["order","spacing","needle","recognition","parcel","door","outside"]:
			chapter.model.overload.stage="waiting"
			chapter.model.door.stage=stage
			chapter.model.door.beat=0
			chapter.show("door")
			chapter.door_screen.lesson_open=false
			chapter.door_screen.rebuild()
			await create_timer(.25).timeout
			await shot("42-door-"+stage+"-"+language)
			collect_overflow(host.root,overflow)
			collect_text_overlaps(host.overlay,text_overlaps)
			collect_missing(host.overlay,{})
	all_missing.merge(Localization.missing)
	print("LOCALIZATION_OVERFLOW ",overflow)
	print("LOCALIZATION_TEXT_OVERLAPS ",text_overlaps)
	print("LOCALIZATION_TEST language=",Localization.language," missing=",all_missing)
	chapter.stop(); host.music.set_process(false); host.audio.set_process(false)
	host.music.shutdown(); host.audio.shutdown()
	await create_timer(.15).timeout
	host.free()
	await process_frame; await process_frame
	quit(0 if overflow.is_empty() and text_overlaps.is_empty() and all_missing.is_empty() else 1)
