extends SceneTree
const Lessons=preload("res://scripts/ui/puzzle_lessons.gd")
const Action=preload("res://scripts/ui/action_button.gd")
const Hit=preload("res://scripts/ui/object_hit.gd")
var h: Control
var c: RefCounted
var checks=0
var failures=0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func settle() -> void:
	for i in range(6): await process_frame
func action(caption: String) -> Button:
	for item in h.overlay.get_children():
		if item is Button and item.get_script()==Action and (item.text==caption or item.get_meta("functional_caption","")==caption): return item
	return null
func targets(id: String) -> Array:
	return Lessons.target_boxes(c,id)
func audit_actions() -> void:
	for item in h.overlay.get_children():
		if not item is Button or not item.get_meta("compact_action",false): continue
		check(item.size.x>=44 and item.size.x<=240 and item.size.y>=44 and item.size.y<=48,"Compact bounds: "+item.text)
		var slot: Rect2=item.get_meta("source_slot")
		check(item.get_rect().get_center().is_equal_approx(slot.get_center()),"Authored center preserved: "+item.text)
		if item.symbol.is_empty():
			check(is_equal_approx(item.size.y,44),"Text action is 44px high: "+item.text)
			check(item.caption_label.get_rect().is_equal_approx(Rect2(Vector2.ZERO,item.size)),"Caption fills its action: "+item.text)
			check(item.caption_label.horizontal_alignment==HORIZONTAL_ALIGNMENT_CENTER and item.caption_label.vertical_alignment==VERTICAL_ALIGNMENT_CENTER,"Caption centered: "+item.text)
		else: check(item.size==Vector2(48,48),"Symbol keeps its centered 48px area")
	for item in h.overlay.get_children():
		if item is Label: check(not item.text.begins_with("已保存"),"No in-level save status")
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.path="user://rain_compact_preferences.cfg"
	h.preferences.reduced_motion=true; h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.clear(h.overlay)
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://rain_compact_v101.json"
	c.model.flags={"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"shelf":true,"second":true,"loosened":true,"repaired":true}
	c.selected_record=2
	for language in ["zh","en"]:
		Localization.set_language(language)
		c.show("player"); await settle(); audit_actions()
		var panel=Rect2(820,196,352,416)
		var inner=panel.grow(-12)
		var row_y=c.stop_button.get_rect().get_center().y
		var right=[]
		for caption in ["只听深色侧","只听浅色侧","起点 −","起点 +","复原"]:
			var b=action(caption)
			check(is_instance_valid(b),"Player action exists: "+caption)
			if not is_instance_valid(b): continue
			check(inner.encloses(b.get_rect()),"Player action fits panel padding: "+caption)
			check(b.get_theme_font_size("font_size")==18,"Player action uses font18: "+caption)
			check(b.size==Vector2(144 if caption.begins_with("只听") else 96,44),"Player groups use identical fixed dimensions: "+caption)
			right.append(b)
		for i in range(right.size()):
			for j in range(i+1,right.size()): check(not right[i].get_rect().intersects(right[j].get_rect()),"Right panel actions do not overlap")
		for caption in ["减速","加速"]:
			check(is_equal_approx(action(caption).get_rect().get_center().y,row_y),"Speed and play share a row")
			check(action(caption).size==Vector2(96,44),"Speed controls use fixed 96x44")
		check(is_equal_approx(c.speed_readout.get_rect().get_center().y,row_y),"Speed readout shares the action row")
		var expected={"heard_low":1,"heard_high":1,"speed":3,"offset":2}
		for id in expected:
			check(targets(id).size()==expected[id],"Tutorial resolves actual targets: "+id)
		for lesson in Lessons.lessons("sync",c): check(lesson.boxes==targets(lesson.event),"Sync lesson uses current geometry: "+lesson.event)
		for item in h.overlay.get_children():
			if item.get_script()==Hit and item.caption=="翻看维修夹":
				check(item.position==Vector2(857,468) and item.outline==PackedVector2Array([Vector2.ZERO,Vector2(273,0),Vector2(273,70),Vector2(0,70)]),"Physical maintenance hit polygon unchanged")
	# Exercise the real callbacks as well as their rectangles.
	Localization.set_language("zh")
	action("减速").pressed.emit(); check(c.model.speed==0,"Speed lower bound remains zero")
	action("加速").pressed.emit(); check(c.model.speed==5,"Speed action still adjusts one step")
	action("起点 +").pressed.emit(); await settle(); check(c.model.record_offset==1,"Offset action still advances")
	action("起点 −").pressed.emit(); await settle(); check(c.model.record_offset==0,"Offset action still reverses")
	c.model.speed=65; c.model.record_offset=2
	action("复原").pressed.emit(); await settle(); check(c.model.speed==0 and c.model.record_offset==0,"Reset restores speed and offset")
	action("只听深色侧").pressed.emit(); check(c.listening and c.playback_kind=="low","Dark audition remains connected")
	c.stop(); action("只听浅色侧").pressed.emit(); check(c.listening and c.playback_kind=="high","Light audition remains connected")
	c.stop(); c.stop_button.pressed.emit(); check(c.listening and c.playback_kind=="middle","Combined play remains connected")
	c.stop_button.pressed.emit(); check(not c.listening,"Play action stops audition")
	# Other functional rows use the same helper; object geometry is untouched.
	for view in ["photo","shelf","repair","notes","memory"]:
		if view=="shelf": c.model.flags.erase("shelf")
		if view=="repair": c.model.flags.erase("repaired")
		c.show(view); await settle(); audit_actions()
		var id={"photo":"flip_photo","shelf":"flip_book","repair":"rotate_piece"}.get(view,"")
		if not id.is_empty(): check(targets(id).size()==1,"Moved functional tutorial target: "+id)
	c.model.flags.erase("box"); c.show("box"); await settle(); audit_actions()
	check(targets("undo_note").size()==1,"Undo lesson follows compact action")
	c.checkpoint_key="force-save"; c.checkpoint_feedback()
	check(c.checkpoint_key==c.progress_key() and FileAccess.file_exists(c.model.path),"Checkpoint bookkeeping and save remain active")
	audit_actions()
	h.preferences.level_music_volume=0; h.preferences.level_music_restore_volume=0; c.toggle_bgm()
	check(is_equal_approx(h.preferences.level_music_volume,.85),"Music fallback matches new default")
	c.stop(); h.audio.shutdown(); h.music.shutdown(); h.rain=null
	h.free(); c.host=null; c=null
	# Give the audio thread a real mixing interval to release synchronized
	# streams; a handful of uncapped headless frames can finish too quickly.
	await create_timer(.4).timeout
	print("RAIN_COMPACT_V101 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
