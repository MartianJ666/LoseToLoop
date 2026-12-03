extends Control
const D=preload("res://scripts/ui/chapter_design.gd")
var chapter: RefCounted
var undo_button: Button
var redo_button: Button
var review_button: Button
var modal: Control
var reading: RichTextLabel
var previous: Button
var next: Button
var cursor=-1
var hint_seen=""
var paused_screens: Array=[]
const Icon=preload("res://scripts/ui/rewind_icon_button.gd")
const ORIGIN=Vector2(12,140)
const HEIGHT=48.0
var toggle_button: Button
var capsule: Control
var actions: Control
var reveal=0.0
var motion: Tween
var teaching: Control
var teaching_copy: Label
var teaching_done: Button
var words=false
var panel_width=48.0
var dismissing_pointer=false
var anchor=ORIGIN
var surface: ColorRect
var last_bounds=Rect2()
var pointer_down=false
var dragging_ball=false
var held_for=0.0
var press_at=Vector2.ZERO
var pointer_at=Vector2.ZERO
var grab_offset=Vector2.ZERO
var tap_cancelled=false
var release_type=""
var release_stamp=0

func is_pointer_captured() -> bool:
	return pointer_down

func safe_bounds() -> Rect2:
	return chapter.host.content_bounds.grow(-12)

func restore_anchor() -> void:
	last_bounds=chapter.host.content_bounds
	var area=safe_bounds()
	var saved: Vector2=chapter.host.preferences.rewind_anchor
	anchor=area.position+saved*(area.size-Vector2.ONE*HEIGHT) if saved.x>=0 else ORIGIN
	anchor=anchor.clamp(area.position,area.end-Vector2.ONE*HEIGHT)

func place_capsule() -> void:
	var area=safe_bounds()
	capsule.position=Vector2(clampf(anchor.x,area.position.x,area.end.x-panel_width),clampf(anchor.y,area.position.y,area.end.y-HEIGHT))

func remember_anchor(save_to_disk: bool=false) -> void:
	var area=safe_bounds()
	chapter.host.preferences.rewind_anchor=((anchor-area.position)/(area.size-Vector2.ONE*HEIGHT)).clamp(Vector2.ZERO,Vector2.ONE)
	if save_to_disk: chapter.host.preferences.save_settings()

func start_ball_drag() -> void:
	dragging_ball=true
	anchor=capsule.position
	set_expanded(false,false)
	toggle_button.mouse_default_cursor_shape=Control.CURSOR_DRAG
	surface.material.set_shader_parameter("edge_color",Color(D.ACCENT,.85))

func move_ball(p: Vector2) -> void:
	var area=safe_bounds()
	anchor=(p-grab_offset).clamp(area.position,area.end-Vector2.ONE*HEIGHT)
	place_capsule(); remember_anchor()

func finish_ball_pointer() -> void:
	var moved=dragging_ball
	pointer_down=false; dragging_ball=false
	toggle_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	surface.material.set_shader_parameter("edge_color",Color(D.TEXT,.18))
	if moved: remember_anchor(true)
	elif not tap_cancelled: set_expanded(not chapter.rewind_expanded)

func ball_pointer(event: InputEvent) -> bool:
	if chapter.controls_teaching or is_instance_valid(modal): return false
	var mouse_button=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
	var touch=event is InputEventScreenTouch
	if (touch or event is InputEventScreenDrag) and event.index!=0: return pointer_down
	if mouse_button or touch:
		var kind="touch" if touch else "mouse"
		var p=get_global_transform_with_canvas().affine_inverse()*event.position
		# Android/Windows touch may also emit a mouse event for the same contact.
		if Time.get_ticks_msec()-release_stamp<60 and kind!=release_type:
			return true
		if event.pressed:
			if pointer_down: return true
			if p.distance_to(capsule.position+Vector2.ONE*HEIGHT*.5)>HEIGHT*.5: return false
			toggle_button.grab_focus()
			pointer_down=true; dragging_ball=false; held_for=0; tap_cancelled=false
			press_at=p; pointer_at=p; grab_offset=p-capsule.position
			return true
		if pointer_down:
			if touch and event.canceled: tap_cancelled=true
			finish_ball_pointer(); release_type=kind; release_stamp=Time.get_ticks_msec()
			return true
	elif pointer_down and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		pointer_at=get_global_transform_with_canvas().affine_inverse()*event.position
		if dragging_ball: move_ball(pointer_at)
		elif pointer_at.distance_to(press_at)>14: tap_cancelled=true
		return true
	return false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and pointer_down:
		tap_cancelled=true; finish_ball_pointer()


func capsule_rect() -> Rect2:
	return Rect2(capsule.position if is_instance_valid(capsule) else ORIGIN,Vector2(panel_width,HEIGHT))

func owns_focus(node: Control) -> bool:
	return node!=null and (node==self or is_ancestor_of(node))

func hit_test(p: Vector2) -> bool:
	# The rounded ends do not create rectangular invisible hit areas.
	var r=capsule_rect()
	if not r.has_point(p): return false
	var middle=clampf(p.x,r.position.x+HEIGHT/2,r.end.x-HEIGHT/2)
	return p.distance_to(Vector2(middle,r.get_center().y))<=HEIGHT/2

func action_button(caption: String, kind: String, action: Callable) -> Button:
	var b=Icon.new(); actions.add_child(b); b.present(caption,kind,words)
	b.pressed.connect(action); return b

func set_reveal(value: float) -> void:
	reveal=value
	var expanded_width=360.0 if words else 216.0
	panel_width=lerpf(HEIGHT,expanded_width,reveal)
	capsule.size=Vector2(panel_width,HEIGHT)
	surface.size=capsule.size
	surface.material.set_shader_parameter("rect_size",capsule.size)
	place_capsule()
	actions.position=Vector2(48,0); actions.size=Vector2(expanded_width-52,HEIGHT)
	var x=0.0
	for i in range(3):
		var b=[undo_button,redo_button,review_button][i]
		b.position=Vector2(x,0)
		b.size=Vector2(([80.0,80.0,144.0][i] if words else 52.0),HEIGHT)
		x+=b.size.x
		b.modulate.a=clampf((reveal-.35-i*.1)/.4,0,1)
		b.mouse_filter=Control.MOUSE_FILTER_STOP if reveal>.98 else Control.MOUSE_FILTER_IGNORE
		b.focus_mode=Control.FOCUS_ALL if reveal>.98 else Control.FOCUS_NONE
	actions.visible=reveal>0
	capsule.queue_redraw()
	queue_redraw()

func set_expanded(value: bool, animate: bool=true) -> void:
	if is_instance_valid(modal): return
	if chapter.controls_teaching and not value: return
	chapter.rewind_expanded=value
	if motion and motion.is_valid(): motion.kill()
	if value:
		# Familiarity is permanent, while this first expansion keeps its captions.
		chapter.host.preferences.rewind_words_seen=true
		chapter.host.preferences.save_settings()
	else:
		toggle_button.grab_focus()
	if animate and not chapter.host.preferences.reduced_motion:
		motion=create_tween()
		motion.tween_method(set_reveal,reveal,1.0 if value else 0.0,.42 if value else .3).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT if value else Tween.EASE_IN_OUT)
		if not value: motion.tween_callback(finish_collapse)
	else:
		set_reveal(1.0 if value else 0.0)
		if not value: finish_collapse()
	if value and is_instance_valid(teaching):
		teaching_copy.text="撤销：退回刚才的操作\n重做：恢复刚撤销的操作\n上一步回顾：重看提示和剧情\n\n长按圆球可以拖动，下次展开改用图标。"
		teaching_done.disabled=false

func finish_collapse() -> void:
	words=not chapter.host.preferences.rewind_words_seen
	chapter.rewind_words=words
	for i in range(3):
		[undo_button,redo_button,review_button][i].present(["撤销","重做","上一步回顾"][i],["undo","redo","review"][i],words)
	set_reveal(0.0)

func begin_teaching() -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	if chapter.host.preferences.rewind_learned or chapter.host.carry.busy or chapter.busy or is_instance_valid(teaching): return
	chapter.controls_teaching=true
	if is_instance_valid(chapter.tutorial): chapter.tutorial.refresh()
	teaching=Control.new(); teaching.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(teaching)
	var shade=preload("res://scripts/ui/viewport_scrim.gd").new()
	shade.host=chapter.host; shade.color=Color(0.02,.03,.03,.64); teaching.add_child(shade)
	var card=PanelContainer.new(); card.position=Vector2(400,186); card.size=Vector2(430,284)
	var surface=StyleBoxFlat.new(); surface.bg_color=D.SURFACE; surface.set_corner_radius_all(18)
	surface.shadow_color=Color(0,0,0,.2); surface.shadow_size=16
	card.add_theme_stylebox_override("panel",surface); teaching.add_child(card)
	var heading=Label.new(); heading.text="操作都收在这里"; heading.position=Vector2(424,207); heading.size=Vector2(380,32)
	heading.add_theme_font_override("font",D.FONT); heading.add_theme_font_size_override("font_size",23); heading.add_theme_color_override("font_color",D.TEXT); teaching.add_child(heading)
	teaching_copy=preload("res://scripts/ui/story_label.gd").new(); teaching_copy.position=Vector2(424,253); teaching_copy.size=Vector2(382,154)
	teaching_copy.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	teaching_copy.text="点击三个点，展开操作面板。\n\n里面可以撤销、重做，\n也能回顾之前的提示和剧情。"
	teaching_copy.configure("body"); teaching_copy.add_theme_font_size_override("font_size",18)
	teaching_copy.add_theme_color_override("font_color",D.TEXT); teaching_copy.add_theme_constant_override("line_spacing",5); teaching.add_child(teaching_copy)
	teaching_done=make_button("知道了",Rect2(666,411,140,48),finish_teaching,teaching)
	teaching_done.disabled=false
	# Keep the real capsule above this isolated lesson's full-screen input shield.
	capsule.z_index=2
	move_child(capsule,-1)
	toggle_button.grab_focus()
	if not chapter.host.preferences.reduced_motion:
		teaching.position.y=8; teaching.modulate.a=0
		var entrance=create_tween().set_parallel()
		entrance.tween_property(teaching,"position:y",0.0,.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		entrance.tween_property(teaching,"modulate:a",1.0,.2)
	queue_redraw()

func finish_teaching() -> void:
	chapter.host.preferences.rewind_learned=true; chapter.host.preferences.save_settings()
	chapter.controls_teaching=false
	if is_instance_valid(teaching): teaching.queue_free()
	teaching=null
	set_expanded(false)
	if is_instance_valid(chapter.tutorial):
		chapter.tutorial.refresh()
		if chapter.tutorial.active and chapter.tutorial.words:
			chapter.model.tutorials["_words"]=1; chapter.model.save()
	queue_redraw()

func make_button(text: String, at: Rect2, action: Callable, parent: Control=null) -> Button:
	if parent==null: parent=self
	var b=Button.new(); b.text=text; b.position=at.position; b.size=at.size
	b.add_theme_font_override("font",D.FONT); b.add_theme_font_size_override("font_size",18)
	for key in ["normal","hover","pressed","disabled"]: b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	var focus=StyleBoxFlat.new(); focus.bg_color=Color.TRANSPARENT; focus.border_color=D.ACCENT; focus.border_width_bottom=2
	b.add_theme_stylebox_override("focus",focus)
	b.add_theme_color_override("font_color",D.TEXT); b.add_theme_color_override("font_hover_color",D.ACCENT)
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND; b.pressed.connect(action); parent.add_child(b)
	preload("res://scripts/ui/button_skin.gd").apply(b)
	return b

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE; size=Vector2(1280,720); z_index=80
	words=chapter.rewind_words if chapter.rewind_expanded else not chapter.host.preferences.rewind_words_seen
	chapter.rewind_words=words
	capsule=Control.new(); capsule.position=ORIGIN; capsule.clip_contents=true; capsule.mouse_filter=Control.MOUSE_FILTER_STOP; add_child(capsule)
	restore_anchor()
	surface=ColorRect.new(); surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material=ShaderMaterial.new(); material.shader=preload("res://shaders/capsule_surface.gdshader")
	material.set_shader_parameter("fill_color",Color(D.SURFACE,.98)); material.set_shader_parameter("edge_color",Color(D.TEXT,.18))
	surface.material=material; capsule.add_child(surface)
	actions=Control.new(); actions.mouse_filter=Control.MOUSE_FILTER_IGNORE; capsule.add_child(actions)
	undo_button=action_button("撤销","undo",func(): chapter.rewind.move(chapter,false))
	redo_button=action_button("重做","redo",func(): chapter.rewind.move(chapter,true))
	review_button=action_button("上一步回顾","review",open_review)
	toggle_button=Icon.new(); toggle_button.size=Vector2(HEIGHT,HEIGHT); capsule.add_child(toggle_button)
	toggle_button.present("操作与回顾","more",false)
	toggle_button.pressed.connect(func(): set_expanded(not chapter.rewind_expanded))
	undo_button.tooltip_text="撤销上一次操作，Ctrl+Z"; redo_button.tooltip_text="重做刚撤销的操作，Ctrl+Y"
	set_reveal(1.0 if chapter.rewind_expanded else 0.0)
	begin_teaching.call_deferred()

func _process(_dt: float) -> void:
	visible=not association_open() and not (chapter.view=="door" and chapter.model.door.stage in ["outside","end"])
	if not visible: return
	if chapter.host.content_bounds!=last_bounds and not pointer_down:
		restore_anchor(); place_capsule()
	if pointer_down:
		held_for+=_dt
		if held_for>=.42 and not dragging_ball and not tap_cancelled: start_ball_drag()
	if not chapter.host.preferences.rewind_learned and not chapter.controls_teaching: begin_teaching()
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): chapter.rewind.capture(chapter)
	var blocked=chapter.busy or chapter.host.carry.busy or chapter.controls_teaching or is_instance_valid(modal)
	undo_button.disabled=blocked or chapter.rewind.past.is_empty()
	redo_button.disabled=blocked or chapter.rewind.future.is_empty()
	review_button.disabled=blocked or chapter.rewind.readings.is_empty()
	var screen=chapter.overload_screen if chapter.view=="overload" else chapter.climax_screen if chapter.view=="climax" else null
	if is_instance_valid(screen) and screen.hint!=hint_seen:
		hint_seen=screen.hint; chapter.rewind.read_text(chapter.view,hint_seen)

func open_review() -> void:
	if association_open() or chapter.controls_teaching: return
	if is_instance_valid(modal): return
	chapter.review_active=true
	chapter.stop()
	for screen in [chapter.climax_screen,chapter.overload_screen]:
		if is_instance_valid(screen) and screen.is_inside_tree():
			paused_screens.append({"screen":screen,"paused":screen.paused})
			screen.paused=true
	modal=Control.new(); modal.z_index=4; modal.size=Vector2(1280,720); modal.mouse_filter=Control.MOUSE_FILTER_STOP; add_child(modal)
	var shade=preload("res://scripts/ui/viewport_scrim.gd").new(); shade.host=chapter.host; shade.color=Color(0,0,0,.86); modal.add_child(shade)
	reading=RichTextLabel.new(); reading.mouse_filter=Control.MOUSE_FILTER_PASS; reading.position=Vector2(260,208); reading.size=Vector2(760,342)
	preload("res://scripts/ui/story_typography.gd").configure_rich(reading,24)
	reading.add_theme_font_size_override("normal_font_size",24); reading.add_theme_color_override("default_color",D.TEXT); modal.add_child(reading)
	previous=make_button("上一步",Rect2(260,571,160,54),func(): cursor-=1; refresh_reading(),modal)
	next=make_button("下一步",Rect2(450,571,160,54),func(): cursor+=1; refresh_reading(),modal)
	make_button("回到当前",Rect2(830,571,190,54),close_review,modal)
	cursor=maxi(0,chapter.rewind.readings.size()-1); refresh_reading(); previous.grab_focus()

func refresh_reading() -> void:
	cursor=clampi(cursor,0,chapter.rewind.readings.size()-1)
	var entry=chapter.rewind.readings[cursor]
	reading.bbcode_enabled=true
	var typography=preload("res://scripts/ui/story_typography.gd")
	var title=Localization.tr_text(chapter.TITLES.get(entry.view,entry.view))
	var body=Localization.tr_text(entry.text)
	reading.text="[b]%s  %d / %d[/b]\n\n%s" % [typography.escape(title),cursor+1,chapter.rewind.readings.size(),typography.escape(body)]
	previous.visible=cursor>0; next.visible=cursor<chapter.rewind.readings.size()-1
	previous.disabled=not previous.visible; next.disabled=not next.visible
	reading.scroll_to_line(0)

func close_review() -> void:
	chapter.review_active=false
	for entry in paused_screens:
		if is_instance_valid(entry.screen): entry.screen.paused=entry.paused; entry.screen.queue_redraw()
	paused_screens.clear()
	modal.queue_free(); modal=null; review_button.disabled=chapter.rewind.readings.is_empty()
	if chapter.rewind_expanded: review_button.grab_focus()
	else: toggle_button.grab_focus()

func _input(event: InputEvent) -> void:
	if association_open() or not visible: return
	if ball_pointer(event):
		get_viewport().set_input_as_handled(); return
	if pointer_down and event is InputEventKey:
		if event.pressed and event.keycode==KEY_ESCAPE:
			tap_cancelled=true; finish_ball_pointer()
		get_viewport().set_input_as_handled(); return
	if dismissing_pointer and (event is InputEventMouseButton or event is InputEventScreenTouch):
		get_viewport().set_input_as_handled()
		if not event.pressed: dismissing_pointer=false
		return
	if chapter.controls_teaching:
		if event is InputEventKey and event.pressed:
			if event.keycode==KEY_ESCAPE and chapter.rewind_expanded:
				finish_teaching(); get_viewport().set_input_as_handled()
			elif event.keycode==KEY_TAB:
				if teaching_done.disabled or teaching_done.has_focus(): toggle_button.grab_focus()
				else: teaching_done.grab_focus()
				get_viewport().set_input_as_handled()
			elif event.keycode not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(modal) and chapter.rewind_expanded:
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			set_expanded(false); get_viewport().set_input_as_handled(); return
		if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT or event is InputEventScreenTouch) and event.pressed:
			var p=get_global_transform_with_canvas().affine_inverse()*event.position
			if not hit_test(p):
				set_expanded(false); dismissing_pointer=true; get_viewport().set_input_as_handled(); return

	if event is InputEventKey and event.pressed and not event.echo:
		if is_instance_valid(modal):
			if event.keycode==KEY_ESCAPE: close_review()
			elif event.keycode==KEY_LEFT and cursor>0: cursor-=1; refresh_reading()
			elif event.keycode==KEY_RIGHT and cursor<chapter.rewind.readings.size()-1: cursor+=1; refresh_reading()
			if event.keycode in [KEY_ESCAPE,KEY_LEFT,KEY_RIGHT]: get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:
			get_viewport().set_input_as_handled()
			chapter.rewind.move(chapter,event.keycode==KEY_Y or event.shift_pressed)

func association_open() -> bool:
	return chapter.view=="climax" and is_instance_valid(chapter.climax_screen) and chapter.climax_screen.naming_id>=0
