extends Control
const Paint=preload("res://scripts/ui/opening_paint.gd")
const FONT=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
const IconButton=preload("res://scripts/ui/opening_icon_button.gd")
const StoryLabel=preload("res://scripts/ui/story_label.gd")
const Type=preload("res://scripts/ui/story_typography.gd")
const LINES=["雨下了一整晚。","最后一张唱片也转到了尽头。","门铃一直没有响。","柜台下面，却多了一个湿纸包。","可我不记得有人来过。"]
const DURATIONS=[8.0,8.5,7.5,8.0,8.0]
const CENTERS=[Vector2(405,226),Vector2(326,480),Vector2(286,237),Vector2(669,587),Vector2(640,360)]
const WIDTHS=[810.0,700.0,550.0,500.0,1280.0]
const INK=Color("#e9e4d8")
var chapter: RefCounted
var beat: int=0
var elapsed: float=0
var auto_play: bool=true
var paused: bool=false
var changing: bool=false
var ending: bool=false
var fade: float=1
var fade_clock: float=0
var handoff: float=0
var skip_armed: bool=false
var skip_deadline: float=0
var subtitle: Label
var cue: Label
var auto_button: Button
var pause_button: Button
var skip_button: Button
var title_button: Button
var resume_button: Button
var continue_button: Button
var previous_button: Button
var shade: ColorRect
var picture: TextureRect
var frame: Control
var advance_surface: Button
var viewport: SubViewport
var camera: Control
var art: Control
var last_input_msec: int=-1000
var previous_bounds=Rect2()
# QA can freeze the clock at real rendered frames; input and save paths are unchanged.
var capture_mode: bool=false

func _ready() -> void:
	name="OpeningSequence"
	mouse_filter=Control.MOUSE_FILTER_STOP
	beat=chapter.model.opening_beat
	viewport=SubViewport.new(); viewport.disable_3d=true; viewport.transparent_bg=false
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	camera=Control.new(); viewport.add_child(camera)
	art=Paint.new(); art.chapter=chapter; camera.add_child(art)
	picture=TextureRect.new(); picture.texture=viewport.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; picture.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(picture)
	frame=Control.new(); frame.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(frame); frame.draw.connect(draw_frame)
	advance_surface=Button.new(); advance_surface.flat=true; advance_surface.focus_mode=Control.FOCUS_NONE
	for key in ["normal","hover","pressed","focus"]: advance_surface.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	advance_surface.pressed.connect(request_next); add_child(advance_surface)
	# Matte and text are native-resolution UI, outside the low-resolution art viewport.
	shade=ColorRect.new(); shade.color=Color("#050a0e"); shade.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(shade)
	# Opening narration follows the same role and clue-emphasis rules as the rest
	# of the story. Its label still owns opacity animation and input.
	subtitle=StoryLabel.new(); subtitle.name="Narration"; subtitle.text=LINES[beat]
	subtitle.configure(Type.role_for(30),"opening"); subtitle.measured_wrap=true
	subtitle.add_theme_font_size_override("font_size",30)
	subtitle.add_theme_color_override("font_color",INK)
	subtitle.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; subtitle.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	subtitle.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(subtitle)
	cue=Label.new(); cue.text="点击屏幕继续"; cue.add_theme_font_size_override("font_size",16)
	cue.add_theme_font_override("font",preload("res://scripts/ui/chapter_design.gd").MEDIUM_FONT)
	cue.add_theme_color_override("font_color",Color("#929b9d")); cue.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	cue.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(cue)
	auto_button=make_button("自动播放",func(): auto_play=not auto_play; refresh_visuals(),true)
	pause_button=make_button("暂停",toggle_pause,true)
	skip_button=make_button("跳过",request_skip,true)
	title_button=make_button("保存并回标题",func(): chapter.persist(); chapter.host.show_title())
	resume_button=make_button("继续观看",toggle_pause)
	continue_button=make_button("看看柜台",request_next)
	previous_button=make_button("上一步",request_previous)
	title_button.visible=false; resume_button.visible=false; continue_button.visible=false
	apply_layout()
	refresh_visuals()

func make_button(value: String, action: Callable, use_icon: bool=false) -> Button:
	var b=IconButton.new() if use_icon else Button.new(); b.text=value; b.flat=true; b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	if value.length()>4: b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_color_override("font_color",Color("#a8b1b3")); b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_focus_color",INK); b.add_theme_color_override("font_pressed_color",Color("#cba879"))
	for key in ["normal","hover","pressed","disabled"]: b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	var focus=StyleBoxFlat.new(); focus.bg_color=Color.TRANSPARENT; focus.border_color=Color("#cba879")
	focus.border_width_bottom=2; b.add_theme_stylebox_override("focus",focus)
	if not use_icon: preload("res://scripts/ui/button_skin.gd").apply(b)
	b.pressed.connect(action); add_child(b); return b

func apply_layout() -> void:
	var bounds: Rect2=chapter.host.content_bounds
	previous_bounds=bounds
	position=Vector2.ZERO; size=Vector2(1280,720)
	picture.position=bounds.position; picture.size=bounds.size
	advance_surface.position=bounds.position; advance_surface.size=bounds.size
	viewport.size=Vector2i(ceili(bounds.size.x/2),ceili(bounds.size.y/2))
	shade.position=bounds.position; shade.size=bounds.size
	var bottom=bounds.end.y
	subtitle.position=Vector2(bounds.position.x+48,bottom-126); subtitle.size=Vector2(bounds.size.x-96,46)
	cue.position=Vector2(bounds.position.x,bottom-61); cue.size=Vector2(bounds.size.x,30)
	layout_toolbar()
	resume_button.position=Vector2(bounds.get_center().x-156,bounds.get_center().y-10); resume_button.size=Vector2(140,52)
	title_button.position=Vector2(bounds.get_center().x+8,bounds.get_center().y-10); title_button.size=Vector2(174,52)
	continue_button.position=Vector2(bounds.get_center().x-85,bottom-69); continue_button.size=Vector2(170,52)
	previous_button.position=bounds.position+Vector2(34,12); previous_button.size=Vector2(112,48)

func layout_toolbar() -> void:
	var bounds: Rect2=chapter.host.content_bounds
	var width=112.0 if beat==0 else 56.0
	var items=[auto_button,pause_button,skip_button]
	for i in range(3):
		items[i].position=Vector2(bounds.end.x-34-width*(3-i)-8*(2-i),bounds.position.y+12)
		items[i].size=Vector2(width,48)

func refresh_toolbar() -> void:
	var words=beat==0
	auto_button.present("自动播放" if auto_play else "手动翻页","auto" if auto_play else "manual",words,auto_play)
	pause_button.present("继续" if paused else "暂停","play" if paused else "pause",words)
	skip_button.present("再次点击确认跳过" if skip_armed and not words else "确认跳过" if skip_armed else "跳过","confirm" if skip_armed else "skip",words,skip_armed)
	layout_toolbar()

func _process(delta: float) -> void:
	if previous_bounds!=chapter.host.content_bounds: apply_layout()
	if capture_mode:
		refresh_visuals(); return
	if ending:
		handoff=minf(1,handoff+delta/(.25 if chapter.host.preferences.reduced_motion else 1.2))
		refresh_visuals()
		if handoff>=1: finish()
		return
	if paused: return
	if skip_armed:
		skip_deadline-=delta
		if skip_deadline<=0: skip_armed=false
	if changing:
		fade_clock+=delta
		var duration=.16 if chapter.host.preferences.reduced_motion else .62
		fade=clampf(fade_clock/duration,0,1)
		if fade_clock>=duration:
			beat+=1; elapsed=0; changing=false; fade=1
			chapter.model.opening_beat=maxi(beat,chapter.model.opening_beat); chapter.model.save()
			subtitle.text=LINES[beat]
	else:
		elapsed+=delta
		fade=1.0-smoothstep(0,.25 if chapter.host.preferences.reduced_motion else 1.3,elapsed)
		if auto_play and elapsed>=DURATIONS[beat]: begin_next()
	refresh_visuals()

func refresh_visuals() -> void:
	var bounds: Rect2=chapter.host.content_bounds
	var reduced: bool=chapter.host.preferences.reduced_motion
	var u=clampf(elapsed/DURATIONS[beat],0,1)
	var width=float(WIDTHS[beat])
	# Slow moves stop before the line finishes. No handheld noise, bounce or camera hits.
	if not reduced and beat!=4: width*=lerpf(1.025,.975,smoothstep(0,.85,u))
	var zoom=1280.0/width
	var center: Vector2=CENTERS[beat]
	var scale_factor=.5*zoom
	camera.scale=Vector2.ONE*scale_factor
	camera.position=Vector2(viewport.size)*.5-center*scale_factor
	camera.position=camera.position.round()
	art.beat=beat; art.shot_time=elapsed if not reduced else 4.5
	art.handoff=handoff
	art.queue_redraw()
	shade.color.a=fade
	# Caption arrives after the eye has established the shot; whole sentence, no typewriter.
	var reveal=smoothstep(1.55,2.25,elapsed)*(1-fade)
	# StoryLabel can grow to its wrapped minimum; keep the cinematic caption box
	# fixed so a resize cannot push the single line below the viewport.
	subtitle.position=Vector2(chapter.host.content_bounds.position.x+48,chapter.host.content_bounds.end.y-126)
	subtitle.size=Vector2(chapter.host.content_bounds.size.x-96,46)
	subtitle.modulate.a=reveal*(1-handoff)
	cue.modulate.a=smoothstep(2.8,3.3,elapsed)*(1-fade)*(1-handoff)
	cue.visible=not paused and beat==0 and not ending
	continue_button.visible=beat==4 and elapsed>=2.8 and not paused and not ending
	for b in [auto_button,pause_button,skip_button]: b.modulate.a=(1-fade)*(1-handoff); b.disabled=changing or ending
	resume_button.visible=paused; title_button.visible=paused
	previous_button.visible=beat>0 and not ending
	previous_button.disabled=beat==0 or changing or ending
	refresh_toolbar()
	frame.queue_redraw()

func draw_frame() -> void:
	var b: Rect2=chapter.host.content_bounds
	var matte=Color("#050a0e")
	# Fixed reading space. Frame opens on the last shot to reveal the identical playable room.
	var top=68.0*(1-handoff)
	var bottom=168.0*(1-handoff)
	frame.draw_rect(Rect2(b.position,Vector2(b.size.x,top)),matte)
	frame.draw_rect(Rect2(b.position.x,b.end.y-bottom,b.size.x,bottom),matte)
	if paused: frame.draw_rect(b,Color(0,0,0,.65))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		request_next(); accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		request_next(); accept_event()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			toggle_pause(); get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_SPACE,KEY_ENTER] and not get_viewport().gui_get_focus_owner():
			request_next(); get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and not capture_mode and is_instance_valid(pause_button):
		paused=true; refresh_visuals()

func toggle_pause() -> void:
	if ending: return
	paused=not paused
	refresh_visuals()

func request_next() -> void:
	if paused or changing or ending: return
	var now=Time.get_ticks_msec()
	# A touch and its emulated mouse press are one action; double clicks cannot skip a line.
	if now-last_input_msec<260: return
	last_input_msec=now
	if elapsed<2.8:
		elapsed=2.8; fade=0; refresh_visuals(); return
	begin_next()

func request_previous() -> void:
	if beat<=0 or changing or ending: return
	beat-=1; auto_play=false; elapsed=2.8; fade=0
	subtitle.text=LINES[beat]; refresh_visuals()

func begin_next() -> void:
	if beat==4:
		ending=true; handoff=0; chapter.busy=true
	else:
		changing=true; fade_clock=0

func request_skip() -> void:
	if changing or ending: return
	if not skip_armed:
		skip_armed=true; skip_deadline=4; refresh_visuals(); return
	# Skipping brings up the room camera before removing the frame, not a flash cut.
	paused=false; beat=4; elapsed=8; subtitle.text=""; fade=0
	ending=true; handoff=0; chapter.busy=true; refresh_visuals()

func finish() -> void:
	chapter.model.prologue_step=3; chapter.model.opening_beat=4
	chapter.model.view="room"; chapter.model.mark("intro_seen")
	chapter.busy=false
	chapter.show("room")
	# First bring the player back into the same room, then let the interface arrive.
	for node in chapter.host.overlay.get_children():
		if node is Label or node is Button or node==chapter.guide_card:
			node.modulate.a=0
			var tween=chapter.host.create_tween()
			tween.tween_interval(.15)
			tween.tween_property(node,"modulate:a",1.0,.35)
	chapter.speak("")
