extends Control
const VERSION="1.0.2"
var ending_demo_mode=OS.has_feature("ending_demo") or "--ending-demo" in OS.get_cmdline_user_args()
var ending_demo_resolution=Vector2i(1280,720)
const RainChapter=preload("res://scripts/rain_chapter.gd")
var rain: RefCounted
var rain_active: bool=false
const Story=preload("res://scripts/story.gd")
const MemoryFragments=preload("res://scripts/ui/memory_fragments.gd")
const StateModel = preload("res://scripts/state.gd")
const WorldView = preload("res://scripts/world_stage.gd")
const SoundSystem = preload("res://scripts/sound.gd")
const RecordView = preload("res://scripts/record_view.gd")
const AuditionMeter = preload("res://scripts/ui/audition_meter.gd")
const PuzzleLab = preload("res://scripts/puzzle_lab.gd")
const Splash = preload("res://scripts/splash.gd")
const VinylMenu = preload("res://scripts/vinyl_menu.gd")
const Preferences = preload("res://scripts/preferences.gd")
const ActionButton=preload("res://scripts/ui/action_button.gd")
const ObjectHit=preload("res://scripts/ui/object_hit.gd")
const Geometry=preload("res://scripts/scene_geometry.gd")
const PageArt=preload("res://scripts/ui/page_art.gd")
const Carry=preload("res://scripts/ui/scene_carry.gd")
const GameCursor=preload("res://scripts/ui/cursor.gd")
const ScreenLayout=preload("res://scripts/ui/screen_layout.gd")
const AdaptiveFrame=preload("res://scripts/ui/adaptive_frame.gd")
const DisplaySettings=preload("res://scripts/ui/display_settings.gd")
const SettingsFooter=preload("res://scripts/ui/settings_footer.gd")
const LanguageChooser=preload("res://scripts/ui/language_chooser.gd")
const SceneAntialias=preload("res://scripts/ui/scene_antialias.gd")
const FONT = preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
const INK = Color("#e8e0cb")
const DIM = Color("#a8b8bf")
const GOLD = Color("#d3ad73")
const BLUE = Color("#82b5c4")
var state = StateModel.new()
var root: Control
var world: Control
var hud: Control
var spots: Control
var overlay: Control
var audio: Node
var music: Node
var location: String = "counter"
var page: String = "title"
var message_label: Label
var objective_label: Label
var repair_status: Label
var record_view: Control
var commit_button: Button
var playback_button: Button
var audition_meter: Control
var audition_key: String=""
var heard_reads: Dictionary={}
var paused_audition: bool=false
var reveal_objects: bool = false
var playing: bool = false
var listened: float = 0.0
var loop_time: float = 0.0
var record_mode: String = "a"
var selected: Array[String] = []
var step: int = 0
var drawer_sequence: Array[String] = []
var drawer_label: Label
var started: bool = false
var memory_time: float = -1.0
var test_mode: bool = false
var puzzle_lab: Control
var preferences=Preferences.new()
var menu: Control
var transition: Tween
var capture_folder: String=""
var localization_qa: bool=false
var release_smoke: bool=false
var scene_layer: Control
var carry: Control
var game_cursor: Control
var page_art: Control
var reward_layer: Control
var last_click=Vector2(640,360)
var page_serial: int=0
var pending_reward: int=-1
var reward_tween: Tween
var installing_core: bool=false
var filing_record: bool=false
var memory_art: Control
var memory_heading: Label
var memory_caption: Label
var memory_progress: Label
var memory_return: Button
var display_settings: Control
var settings_preferences: Control
var settings_footer: Control
var settings_page: Control
var content_bounds=Rect2(0,0,1280,720)
var safe_viewport_rect=Rect2(0,0,1280,720)
var notebook_scroll: int=0
var replay_serial: int=0
var title_reveal: Tween
var display_recovery: Node

const EVIDENCE=Story.EVIDENCE

func _ready() -> void:
	get_tree().quit_on_go_back=false
	get_tree().auto_accept_quit=false
	localization_qa="--localization-launch-qa" in OS.get_cmdline_user_args()
	release_smoke="--release-smoke" in OS.get_cmdline_user_args()
	# fit owns the clipping rectangle; do not let stale automatic anchors override it.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_window().title="失谐周期 Lose To Loop v"+VERSION
	if OS.has_feature("rebuild_preview"):
		get_window().title+=" 主线重构预览"
		state.save_path="user://rebuild_preview_campaign.json"
		preferences.path="user://rebuild_preview_preferences.cfg"
	var theme = Theme.new()
	# Use the original static face: no synthesized weight or MSDF reconstruction.
	theme.default_font = FONT
	theme.default_font_size = 20
	for type in ["Button","Label","RichTextLabel","OptionButton","CheckButton","CheckBox"]:
		theme.set_color("font_shadow_color",type,Color.TRANSPARENT)
		theme.set_constant("shadow_offset_x",type,0)
		theme.set_constant("shadow_offset_y",type,0)
		theme.set_constant("shadow_outline_size",type,0)
		theme.set_font("font",type,FONT)
		theme.set_font_size("font_size",type,20)
		theme.set_color("font_color",type,INK)
	for key in ["normal","hover","pressed","focus","disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("#182733") if key=="normal" else Color("#304452")
		if key=="disabled": style.bg_color=Color("#17202b")
		style.border_color = GOLD if key=="focus" else Color("#526371")
		style.set_border_width_all(1)
		style.content_margin_left=14
		style.content_margin_right=14
		theme.set_stylebox(key,"Button",style)
	self.theme=theme
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents=true
	var surround=AdaptiveFrame.new(); surround.host=self; add_child(surround)
	root=Control.new()
	root.size=Vector2(1280,720)
	root.clip_contents=false
	add_child(root)
	world=WorldView.new()
	world.size=Vector2(1280,720)
	scene_layer=Control.new(); scene_layer.size=root.size; scene_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(scene_layer)
	scene_layer.add_child(world)
	var scene_aa=SceneAntialias.new(); scene_aa.host=self; scene_layer.add_child(scene_aa)
	spots=Control.new()
	spots.size=root.size
	spots.mouse_filter=Control.MOUSE_FILTER_IGNORE
	scene_layer.add_child(spots)
	hud=Control.new()
	hud.size=root.size
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	overlay=Control.new()
	overlay.size=root.size
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(overlay)
	audio=SoundSystem.new()
	add_child(audio)
	music=preload("res://scripts/music_director.gd").new()
	music.host=self; add_child(music)
	reward_layer=Control.new(); reward_layer.size=root.size; reward_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(reward_layer)
	carry=Carry.new(); add_child(carry); carry.z_index=100
	game_cursor=GameCursor.new(); game_cursor.host=self; add_child(game_cursor); game_cursor.z_index=110
	var safe_frame=preload("res://scripts/ui/safe_frame.gd").new(); safe_frame.host=self; add_child(safe_frame)
	get_viewport().size_changed.connect(fit)
	fit()
	test_mode="--campaign-qa" in OS.get_cmdline_user_args() or "--ui-qa" in OS.get_cmdline_user_args() or "--feedback-qa" in OS.get_cmdline_user_args() or "--display-qa" in OS.get_cmdline_user_args() or "--fullscreen-qa" in OS.get_cmdline_user_args() or "--slots-qa" in OS.get_cmdline_user_args() or "--sharpness-qa" in OS.get_cmdline_user_args() or "--story-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--rain-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--playtest-fix-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--climax-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--overload-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--door-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--opening-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--tutorial-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or "--localization-qa" in OS.get_cmdline_user_args()
	test_mode=test_mode or localization_qa
	test_mode=test_mode or ending_demo_mode
	if OS.has_feature("windows") and not test_mode:
		lock_windows_size()
	if test_mode:
		state.save_path="user://qa_campaign.json"
		preferences.path="user://qa_preferences.cfg"
		preferences.fullscreen=false
		if localization_qa: preferences.load_settings()
	else: preferences.load_settings()
	if preferences.language.is_empty(): preferences.language=preferences.default_language()
	Localization.set_language(preferences.language)
	get_window().title=("Lose To Loop v"+VERSION) if Localization.language=="en" else ("失谐周期 Lose To Loop v"+VERSION)
	if ending_demo_mode:
		state.save_path="user://ending_demo_campaign.json"
		preferences.path="user://ending_demo_preferences.cfg"
		preferences.fullscreen=false; preferences.set_resolution(ending_demo_resolution)
		preferences.rewind_learned=true; preferences.rewind_words_seen=true
	preferences.apply(get_window(),not test_mode)
	display_recovery=preload("res://scripts/display_recovery.gd").new()
	display_recovery.host=self; add_child(display_recovery)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-fullscreen=") and test_mode:
			var requested=arg.trim_prefix("--qa-fullscreen=").split("x")
			preferences.set_resolution(Vector2i(int(requested[0]),int(requested[1])))
			preferences.fullscreen=true; preferences.apply(get_window())
	if not test_mode and preferences.migrated: preferences.save_settings()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): capture_folder=arg.trim_prefix("--capture=")
	if ending_demo_mode:
		call_deferred("show_ending_demo")
		return
	# A new scene/process is a fresh launch, including after swiping away its task.
	# Ordinary background/resume keeps this instance and its current page alive.
	show_splash()
	if "--opening-qa" in OS.get_cmdline_user_args(): call_deferred("run_opening_qa")
	if "--tutorial-qa" in OS.get_cmdline_user_args(): call_deferred("run_tutorial_qa")
	if "--pixel-preview-room" in OS.get_cmdline_user_args(): call_deferred("preview_room")
	if "--campaign-qa" in OS.get_cmdline_user_args(): call_deferred("run_campaign_qa")
	if "--ui-qa" in OS.get_cmdline_user_args(): call_deferred("run_ui_qa")
	if "--feedback-qa" in OS.get_cmdline_user_args(): call_deferred("run_feedback_qa")
	if "--display-qa" in OS.get_cmdline_user_args(): call_deferred("run_display_qa")
	if "--fullscreen-qa" in OS.get_cmdline_user_args(): call_deferred("run_fullscreen_qa")
	if "--slots-qa" in OS.get_cmdline_user_args(): call_deferred("run_slots_qa")
	if "--sharpness-qa" in OS.get_cmdline_user_args(): call_deferred("run_sharpness_qa")
	if "--story-qa" in OS.get_cmdline_user_args(): call_deferred("run_story_qa")
	if "--rain-qa" in OS.get_cmdline_user_args(): call_deferred("run_rain_qa")
	if "--climax-qa" in OS.get_cmdline_user_args(): call_deferred("run_climax_qa")
	if "--climax-preview" in OS.get_cmdline_user_args(): call_deferred("preview_climax")
	if "--overload-preview" in OS.get_cmdline_user_args(): call_deferred("preview_overload")
	if "--overload-qa" in OS.get_cmdline_user_args(): call_deferred("run_overload_qa")
	if "--door-qa" in OS.get_cmdline_user_args(): call_deferred("run_door_qa")
	if "--door-preview" in OS.get_cmdline_user_args(): call_deferred("preview_door")
	if "--preview-smoke" in OS.get_cmdline_user_args(): call_deferred("run_preview_smoke")
	if "--release-smoke" in OS.get_cmdline_user_args(): call_deferred("run_release_smoke")
	if OS.has_feature("android_audit"):
		var audit=preload("res://scripts/mobile_audit.gd").new(); audit.host=self; add_child(audit)

func show_splash() -> void:
	page="splash"
	world.visible=false
	var splash=Splash.new()
	overlay.add_child(splash)
	splash.finished.connect(func():
		splash.queue_free()
		_finish_splash())

func _finish_splash() -> void:
	if (not test_mode or localization_qa) and not release_smoke and not preferences.language_selected:
		clear(overlay)
		var chooser=LanguageChooser.new()
		chooser.suggested_language=preferences.language
		overlay.add_child(chooser)
		chooser.selected.connect(func(code):
			preferences.language=code
			preferences.language_selected=true
			preferences.save_settings()
			Localization.set_language(code)
			chooser.queue_free()
			_finish_splash())
		return
	var opening_save=RainChapter.new(self)
	var opening_qa="--opening-qa" in OS.get_cmdline_user_args()
	if opening_qa or (not test_mode and not release_smoke and not FileAccess.file_exists(opening_save.model.path) and not FileAccess.file_exists(opening_save.model.path+".bak") and not FileAccess.file_exists(state.save_path) and not FileAccess.file_exists(state.save_path+".bak")):
		new_game()
		return
	show_title()
	var curtain=ColorRect.new(); curtain.color=Color.BLACK
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter=Control.MOUSE_FILTER_STOP; curtain.z_index=120; add_child(curtain)
	title_reveal=create_tween()
	title_reveal.tween_property(curtain,"color:a",0.0,.55)
	title_reveal.tween_callback(curtain.queue_free)

func fade_surface(_surface: CanvasItem) -> void:
	# Scene changes are carried by a snapshot reveal, never a bright-to-dark overlay fade.
	world.modulate.a=1
	overlay.modulate.a=1

func dispatch(action: Callable, origin: Vector2=Vector2(-1,-1)) -> void:
	if carry.busy or get_meta("app_suspended",false): return
	if origin.x>=0: last_click=origin
	var previous=page
	var previous_room=location
	var frame: ImageTexture=null
	if not preferences.is_mobile() and not preferences.reduced_motion and DisplayServer.get_name()!="headless":
		var image=get_viewport().get_texture().get_image()
		if image and not image.is_empty(): frame=ImageTexture.create_from_image(image)
	action.call()
	if preferences.is_mobile() and page!="rain_intro" and previous!="rain_intro" and (page!=previous or location!=previous_room):
		carry.slide(overlay,rain.back_transition if rain else false,preferences.reduced_motion)
		if rain: rain.back_transition=false
	if frame and page!="rain_intro" and previous!="rain_intro" and (page!=previous or location!=previous_room):
		var kind=3 if rain_active and (page=="rain_memory" or previous=="rain_memory") else 4 if rain_active and (page=="rain_room" or (rain and rain.back_transition)) else 2 if rain_active else -1
		carry.carry(frame,last_click,location!=previous_room,preferences.reduced_motion,kind)
		if rain: rain.back_transition=false

func await_idle() -> void:
	while is_instance_valid(carry) and carry.busy: await get_tree().process_frame
	while rain_active and rain and rain.busy: await get_tree().process_frame

func frost(parent: Control, rect: Rect2, strength: float=.75) -> Control:
	if preferences.is_mobile() and preferences.quality==0:
		return block(parent,rect,Color(.035,.075,.085,strength*.88))
	var copy=BackBufferCopy.new(); copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT; parent.add_child(copy)
	var pane=ColorRect.new(); pane.position=rect.position; pane.size=rect.size; pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var material=ShaderMaterial.new(); material.shader=preload("res://shaders/frosted.gdshader")
	material.set_shader_parameter("strength",strength); pane.material=material
	parent.add_child(pane)
	return pane

func animate_page(serial: int) -> void:
	# Content arrives with the spatial transition; do not dissolve labels independently.
	if serial!=page_serial: return

func reward(index: int) -> void:
	if page!="room": pending_reward=index; return
	if reward_tween and reward_tween.is_valid(): reward_tween.kill()
	clear(reward_layer)
	var names=["便携录音机","三张透明圆片","唱片封套","旧照片","后室已打开","旧机芯"]
	var notes=Story.REWARD_NOTES
	var pane=Panel.new(); pane.position=Vector2(897,236); pane.size=Vector2(341,232 if index in [3,5] else 95); pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style=StyleBoxFlat.new(); style.bg_color=Color(.035,.075,.085,.93); style.set_corner_radius_all(8); style.border_color=Color(.67,.57,.38,.5); style.set_border_width_all(1)
	pane.add_theme_stylebox_override("panel",style); reward_layer.add_child(pane)
	label(pane,names[index],Vector2(23,14),295,23,GOLD)
	label(pane,notes[index],Vector2(23,54),295,17,DIM)
	if index in [3,5]:
		var art=preload("res://scripts/ui/found_object.gd").new(); art.kind="photo" if index==3 else "core"
		art.position=Vector2(25,100); art.size=Vector2(290,113); pane.add_child(art)
		var inspect=button(pane,"查看旧照片" if index==3 else "查看音乐盒",Rect2(170,174,145,40),show_photo if index==3 else show_musicbox)
		inspect.add_theme_font_size_override("font_size",20)
	if not preferences.reduced_motion:
		pane.modulate.a=0; pane.position.x+=24
		var tween=create_tween(); tween.set_parallel(true)
		tween.tween_property(pane,"modulate:a",1.0,.35)
		tween.tween_property(pane,"position:x",897.0,.5).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	reward_tween=create_tween(); reward_tween.tween_interval(6.0 if index in [3,5] else 3.0); reward_tween.tween_property(pane,"modulate:a",0.0,.6); reward_tween.tween_callback(pane.queue_free)

func dismiss_reward() -> void:
	if reward_tween and reward_tween.is_valid(): reward_tween.kill()
	clear(reward_layer)

func fit() -> void:
	if preferences.sync_mobile_surface(get_window()):
		fit.call_deferred()
		return
	if is_instance_valid(display_settings): display_settings.close_dropdown()
	var screen=get_viewport_rect().size
	# The root clip must track the render viewport after native/DPI size changes.
	size=screen
	var stretch=get_viewport().get_screen_transform()
	stretch.origin=Vector2.ZERO
	var physical=stretch.basis_xform(screen)
	var area=Rect2(Vector2.ZERO,physical)
	if preferences.is_mobile():
		area=preferences.safe_rect(physical,Rect2(DisplayServer.get_display_safe_area()))
	safe_viewport_rect=Rect2(stretch.affine_inverse()*area.position,area.size/stretch.get_scale())
	var layout=ScreenLayout.frame(physical,area)
	# Layout is calculated in display pixels, then mapped into the exact render buffer.
	# This compensates for 16:10 rendering on a 16:9 screen before the final presentation.
	root.scale=Vector2(layout.scale/stretch.get_scale().x,layout.scale/stretch.get_scale().y)
	# Manual Control scaling is not part of the viewport's automatic font scaling.
	# Rasterize at sufficient resolution for the actual buffer, including draw_string.
	# Integer buckets avoid continually rebuilding glyph caches while resizing.
	var font_sampling=maxf(1.0,ceilf(maxf(root.scale.x,root.scale.y)))
	for font in [FONT,preload("res://scripts/ui/chapter_design.gd").BODY_FONT,preload("res://scripts/ui/chapter_design.gd").MEDIUM_FONT]:
		if not is_equal_approx(font.oversampling,font_sampling): font.set_oversampling(font_sampling)
	root.position=stretch.affine_inverse()*layout.origin; content_bounds=layout.bounds

	update_layout()

func pin_children(parent: Control, navigation: bool=false) -> void:
	var extra=content_bounds.size-Vector2(1280,720)
	for child in parent.get_children():
		if not child is Control: continue
		if not child.has_meta("layout_base"): child.set_meta("layout_base",Rect2(child.position,child.size))
		var base: Rect2=child.get_meta("layout_base")
		child.position=base.position; child.size=base.size
		if base.position==Vector2.ZERO and base.size==Vector2(1280,720):
			if child is ColorRect: child.position=content_bounds.position; child.size=content_bounds.size
			continue
		# Chapter artwork, object hit regions and its text share one scene canvas.
		# Moving only the chrome into aspect-ratio gutters detaches it from the room.
		# Full-screen effect surfaces above still follow the safe viewport bounds.
		if page.begins_with("rain_"): continue
		var top=base.position.y<145 or child.has_meta("guide_anchor")
		var bottom=base.position.y>=590 if navigation else base.position.y>=660
		if top: child.position.y-=extra.y*.5
		elif bottom: child.position.y+=extra.y*.5
		if top or bottom:
			if base.position.x==0 and base.size.x==1280:
				child.position.x-=extra.x*.5; child.size.x+=extra.x
			elif bottom and child is Button:
				child.position.x+=extra.x*((base.position.x+base.size.x*.5)/1280.0-.5)
			elif base.position.x<350: child.position.x-=extra.x*.5
			elif base.position.x>700: child.position.x+=extra.x*.5

func update_layout() -> void:
	if not is_instance_valid(root): return
	world.content_bounds=content_bounds
	pin_children(hud,true); pin_children(overlay)
	if page=="settings" and is_instance_valid(settings_page): settings_page.relayout(content_bounds)
	if page=="mechanism" and is_instance_valid(puzzle_lab): pin_children(puzzle_lab.ui)

func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func block(parent: Control, box: Rect2, color: Color) -> ColorRect:
	var item=ColorRect.new()
	item.position=box.position
	item.size=box.size
	item.color=color
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func label(parent: Control, text: String, pos: Vector2, width: float = 900, font_size: int = 20, color: Color = INK) -> Label:
	var item=preload("res://scripts/ui/story_label.gd").new()
	item.configure(preload("res://scripts/ui/story_typography.gd").role_for(font_size),rain.view if rain_active and is_instance_valid(rain) and page.begins_with("rain_") else "")
	item.position=pos
	item.size=Vector2(width,40)
	item.text=text
	item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",color)
	item.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func button(parent: Control, text: String, box: Rect2, action: Callable) -> Button:
	var item=ActionButton.new()
	item.text=text; item.position=box.position; item.size=box.size
	if not preload("res://scripts/ui/control_symbols.gd").kind(text).is_empty():
		preload("res://scripts/ui/control_symbols.gd").configure(item,text,box)
	if parent==hud: item.treatment="nav" if box.position.x<475 else "glass"
	elif text in ["返回","返回店内","静音","开启声音","提示","收起提示","重置机关","回到门口"]: item.treatment="text"
	elif text in ["带回店内","记录片段","尝试关联","次日开店","继续想起","回到雨夜","沿着旋律想起","拆开包裹"]: item.treatment="primary"
	item.pressed.connect(func(): dispatch(action,item.get_global_rect().get_center()))
	parent.add_child(item)
	return item

func toggle(parent: Control, text: String, box: Rect2, checked: bool, action: Callable) -> CheckButton:
	var item=CheckButton.new()
	item.text=text; item.position=box.position; item.size=box.size; item.button_pressed=checked
	for key in ["normal","hover","pressed","focus","disabled"]: item.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	item.set_meta("cursor_kind","select")
	item.toggled.connect(action)
	parent.add_child(item)
	return item

func begin_page(id: String, title: String, subtitle: String = "") -> Control:
	stop_playback()
	dismiss_reward()
	hud.visible=false; spots.visible=false
	var changed=page!=id
	clear(overlay); page=id; page_serial+=1
	var shield=ColorRect.new(); shield.color=Color(.025,.04,.045,.30); shield.size=Vector2(1280,720); overlay.add_child(shield)
	frost(overlay,Rect2(0,0,1280,720),.9)
	page_art=PageArt.new(); page_art.kind=id; page_art.reduced_motion=preferences.reduced_motion; overlay.add_child(page_art)
	var scene_aa=SceneAntialias.new(); scene_aa.host=self; overlay.add_child(scene_aa)
	label(overlay,title,Vector2(108,68),950,32)
	if id!="repair":
		var guidance=label(overlay,subtitle,Vector2(755,113),425,18,DIM)
		guidance.name="PageGuide"; guidance.set_meta("guide_anchor",true)
	button(overlay,"返回",Rect2(1090,66,90,48),close_page)
	if changed: call_deferred("animate_page",page_serial)
	call_deferred("update_layout")
	return overlay

func close_page() -> void:
	if rain_active and rain:
		var previous=page
		rain.show(rain.view if previous in ["settings","credits"] else "room")
		return
	if installing_core or filing_record: return
	page_serial+=1
	stop_playback()
	memory_time=-1
	if not started:
		show_title()
		return
	clear(overlay)
	page="room"
	state.last_room=location
	state.save_game()
	refresh_room()
	if pending_reward>=0:
		var acquired=pending_reward; pending_reward=-1; reward(acquired)

func say(text: String) -> void:
	if is_instance_valid(message_label): message_label.text=text

func discover(flag: String) -> void:
	if state.mark(flag): audio.effect("discover")
	state.save_game()

func show_title() -> void:
	if rain_active and rain: rain.persist(); rain.stop()
	rain_active=false
	call_deferred("update_layout")
	stop_playback()
	dismiss_reward(); pending_reward=-1
	hud.visible=true; spots.visible=true
	memory_time=-1
	started=false
	page="title"
	clear(hud); clear(spots); clear(overlay)
	world.visible=true
	world.show_mechanisms=false
	world.scene_id="counter"
	block(overlay,Rect2(0,0,1280,720),Color(.015,.027,.045,.28))
	block(overlay,Rect2(106,215,3,184),GOLD)
	label(overlay,"失谐周期",Vector2(141,219),600,72)
	label(overlay,"L O S E   T O   L O O P",Vector2(147,319),570,23,BLUE)
	menu=VinylMenu.new()
	var saved=StateModel.new()
	menu.can_continue=saved.load_game(state.save_path)
	var rain_save=preload("res://scripts/rain_state.gd").new()
	if test_mode: rain_save.path="user://qa_rain_chapter.json"
	if ending_demo_mode: rain_save.path="user://ending_demo_story.json"
	var has_rain=rain_save.load_save()
	menu.can_continue=menu.can_continue or has_rain
	if has_rain:
		menu.completed=rain_save.has("story_complete") or rain_save.door.stage=="end"
		menu.save_summary=Localization.tr_text("通关时间")+"  /  "+rain_save.local_completion_time(rain_save.completed_at_unix) if menu.completed else Localization.tr_text(RainChapter.TITLES.get(rain_save.view,"唱片行"))
	menu.chosen.connect(func(index): dispatch(func(): menu_chosen(index),get_viewport().get_mouse_position()))
	overlay.add_child(menu)
	fade_surface(overlay)

func menu_chosen(index: int) -> void:
	match index:
		0:
			var chapter_path="user://qa_rain_chapter.json" if test_mode else preload("res://scripts/rain_state.gd").new().path
			if ending_demo_mode: chapter_path="user://ending_demo_story.json"
			if FileAccess.file_exists(state.save_path) or FileAccess.file_exists(chapter_path):
				menu.open_confirmation(self)
			else: new_game()
		1: continue_game()
		2: show_settings()

func uses_rain_campaign() -> bool:
	if not test_mode: return true
	for arg in OS.get_cmdline_user_args():
		if arg in ["--rain-qa","--opening-qa","--tutorial-qa","--climax-qa","--overload-qa","--door-qa"]:
			return true
	return false

func open_puzzle(index: int) -> void:
	if state.has("puzzle_%d" % index):
		say(["录音机已经带在身上了","圆片取出来了，拿去工作台看看","锁扣打开了，可以检查封套了","照片还放在抽屉上","门边的录音机还转着，后室已经走过了" if state.has("puzzle_5") else "门边的铃声还在，后室可以进去了","机芯已经装回音乐盒了" if state.has("core_installed") else "机芯带回来了，还没装回音乐盒"][index])
		return
	if not state.puzzle_available(index):
		say(state.objective())
		return
	stop_playback(); dismiss_reward(); clear(overlay); clear(hud); clear(spots)
	page="mechanism"
	puzzle_lab=PuzzleLab.new()
	root.add_child(puzzle_lab)
	root.move_child(reward_layer,-1)
	puzzle_lab.completed.connect(func(value):
		if state.complete_puzzle(value):
			var titles=["暗格里的留样","脚步的终点","封套锁扣","抽屉里的照片","留在门边的铃声","带回来的旧机芯"]
			state.observe("puzzle_%d" % value,titles[value],Story.REWARD_NOTES[value],"lab_route" if value==1 else "lab_scene" if value==3 else "")
			state.save_game()
			reward(value))
	puzzle_lab.exit_requested.connect(func():
		root.remove_child(puzzle_lab); puzzle_lab.queue_free(); puzzle_lab=null
		close_page(); fade_surface(world))
	puzzle_lab.setup_story(self,index)

func new_game() -> void:
	if uses_rain_campaign():
		rain=RainChapter.new(self); rain.start(true); return
	stop_playback(); heard_reads.clear()
	state=StateModel.new()
	if test_mode: state.save_path="user://qa_campaign.json"
	started=true
	audio.set_mute(false)
	location="counter"
	close_page()
	state.observe("first_habit","留下来的位置","还没想起是谁，我却先把柜台右边的空位擦了一遍")
	state.save_game(); say("我不记得在等谁，手却先把旁边的空位擦干净了")

func continue_game() -> void:
	var saved_rain=RainChapter.new(self)
	if uses_rain_campaign() and saved_rain.model.load_save():
		rain=saved_rain; rain.start(false); return
	stop_playback(); heard_reads.clear()
	if not state.load_game(): return
	heard_reads=state.auditions.duplicate(true)
	started=true
	audio.set_mute(state.muted)
	location=state.last_room
	close_page()
	if not state.finished and state.can_remember():
		if state.has("memory_returned"): show_keepsake(); return
		if state.has("memory_started"): start_memory(); return
	say("台灯还亮着，东西也都在原来的地方")

func go_room(id: String) -> void:
	if page!="room": close_page()
	location=id
	state.last_room=id
	state.save_game()
	refresh_room()
	fade_surface(world)

func hotspot(text: String, box: Rect2, action: Callable) -> void:
	var polygon=Geometry.polygon(text)
	if polygon.is_empty(): polygon=PackedVector2Array([box.position,box.position+Vector2(box.size.x,0),box.end,box.position+Vector2(0,box.size.y)])
	var bounds=Geometry.bounds(polygon)
	var b=ObjectHit.new(); b.position=bounds.position; b.size=bounds.size
	b.simple_glass=preferences.is_mobile() and preferences.quality==0
	for p in polygon: b.outline.append(p-bounds.position)
	b.caption=text; b.tooltip_text=text; b.reveal=reveal_objects
	b.pressed.connect(func(): dispatch(action,b.get_global_transform()*b.center_point()))
	spots.add_child(b)

func refresh_room() -> void:
	if rain_active and rain: rain.show("room"); return
	call_deferred("update_layout")
	hud.visible=true; spots.visible=true
	clear(hud)
	clear(spots)
	world.scene_id=location
	world.show_mechanisms=true
	world.backroom_open=state.has("puzzle_4")
	world.photo_found=state.has("drawer_open")
	world.day=state.day
	world.personal_motive=true
	frost(hud,Rect2(0,0,350,100),.45)
	var names={"counter":"柜台","workbench":"修复工作台","archive":"档案角","memory":"旧练习室"}
	label(hud,names[location],Vector2(43,27),320,29)
	label(hud,"雨夜，第一日" if state.day==1 else "雨后，第二日",Vector2(45,69),330,15,DIM)
	frost(hud,Rect2(765,22,477,196),.78)
	label(hud,"眼下",Vector2(786,28),420,15,DIM)
	objective_label=label(hud,state.objective(),Vector2(786,57),430,20,GOLD)
	objective_label.size.y=65
	var items=[]
	for pair in [["puzzle_0","录音机"],["puzzle_1","透明圆片"],["puzzle_2","封套"],["puzzle_3","旧照片"],["puzzle_5","机芯"]]:
		if state.has(pair[0]): items.append(pair[1])
	var inventory=button(hud,"随身旧物，%d" % items.size(),Rect2(42,115,207,37),func():
		say("暂时没有带走什么" if items.is_empty() else "带着："+" / ".join(items)))
	inventory.treatment="text"; inventory.add_theme_font_size_override("font_size",20)
	frost(hud,Rect2(0,634,1280,86),.76)
	label(hud,"刚才 / 此刻",Vector2(786,132),430,14,DIM)
	message_label=label(hud,Story.room_line(state,location),Vector2(786,158),430,18)
	message_label.size.y=62
	message_label.set_meta("guide_anchor",true)
	for idx in range(3):
		var id=["counter","workbench","archive"][idx]
		var b=button(hud,names[id],Rect2(30+idx*145,654,137,45),func(): go_room(id))
		b.disabled=location==id
	button(hud,"证据册，%d" % state.evidence.size(),Rect2(482,654,181,45),show_journal)
	button(hud,"观察记录",Rect2(683,654,143,45),show_notebook)
	button(hud,"想一想",Rect2(846,654,117,45),show_hint)
	button(hud,"设置",Rect2(980,654,102,45),show_settings)
	button(hud,"收店" if state.day==1 else "离开",Rect2(1102,654,138,45),close_shop)
	if location=="counter":
		hotspot("无名包裹",Rect2(174,405,285,217),show_parcel)
		hotspot("柜台木板",Rect2(478,250,295,160),func(): open_puzzle(0))
		hotspot("柜台委托",Rect2(888,470,228,149),show_customer)
		hotspot("纸条",Rect2(476,493,205,130),show_letter)
		hotspot("雨窗",Rect2(68,110,354,256),func(): say("雨已经停了，窗上还挂着昨天的水痕" if state.day==2 else "我没听见门铃，纸箱的底却已经湿透了"))
	elif location=="workbench":
		hotspot("圆片锁扣",Rect2(470,200,325,175),func(): open_puzzle(2))
		hotspot("唱机",Rect2(480,412,380,210),func(): show_repair("a"))
		hotspot("封套残页",Rect2(65,463,280,160),show_sleeve)
		hotspot("唱针盒",Rect2(948,458,230,170),show_needles)
	elif location=="archive":
		hotspot("旧地板",Rect2(535,358,250,116),func(): open_puzzle(1))
		hotspot("后室声控门",Rect2(844,108,170,292),func(): open_puzzle(4))
		if state.has("puzzle_4"):
			hotspot("后室升降机",Rect2(1055,167,173,223),func(): open_puzzle(5))
		hotspot("旧抽屉",Rect2(52,408,451,218),show_drawer)
		hotspot("音乐盒",Rect2(858,509,352,150),show_musicbox)
		hotspot("账本",Rect2(542,502,265,141),show_ledger)
		if state.has("drawer_open"):
			hotspot("旧照片",Rect2(283,436,175,96),show_photo)

func show_parcel() -> void:
	begin_page("parcel","没有寄件人的包裹","封口还沾着水，纸箱里有唱片碰在一起的轻响")
	label(overlay,"五张唱片",Vector2(764,216),360,43,GOLD)
	label(overlay,"封套上只写着 01 到 05\n纸箱里没有一张邮寄单",Vector2(766,300),356,25)
	label(overlay,"最里面夹着一张纸\n「空下来的地方，也请听完」",Vector2(766,403),356,25,DIM)
	if not state.has("parcel"):
		button(overlay,"拆开包裹",Rect2(760,536,340,61),func():
			discover("parcel"); show_parcel())
	elif state.finished:
		say_page("第一张已经收好了，第三张的内折还没翻开")
		button(overlay,"看看第三张封套",Rect2(760,536,340,61),show_next_record)
	elif state.has("puzzle_2"):
		say_page("锁扣打开了，读法藏在第一张的内页")
		button(overlay,"看看封套内页",Rect2(760,536,340,61),show_sleeve)
	else:
		say_page("封套的锁扣打不开，柜台后好像收着拆封工具")
		button(overlay,"检查柜台木板",Rect2(760,536,340,61),func(): close_page(); open_puzzle(0))

func show_letter() -> void:
	if not state.has("parcel"):
		begin_page("letter","纸箱下的便笺","像是从里面掉出来的，先把包裹打开吧")
		label(overlay,"纸被压在封口下面\n还只能看见最后一个「完」字",Vector2(260,273),760,30)
		button(overlay,"查看包裹",Rect2(260,486,300,58),show_parcel)
		return
	state.mark("letter_read"); state.save_game()
	begin_page("letter","包裹里的纸条","纸的边缘已经干了，折痕里还留着一点潮气")
	block(overlay,Rect2(248,201,765,314),Color("#b4a58a"))
	label(overlay,"空下来的地方，也请听完",Vector2(307,258),650,36,Color("#3c433d"))
	label(overlay,"不必修好每一种声音\n\n落款被水晕开了，只剩笔尖压出的凹痕",Vector2(309,338),623,25,Color("#596052"))
	label(overlay,"昨天觉得是催促，今天却拿不准了" if state.day==2 else "是让我修唱片，还是只想让我听一遍",Vector2(260,563),780,23,GOLD)

func show_customer() -> void:
	if state.day==2:
		begin_page("customer","委托已经取走了","纸条翻了个面，下面还压着空的唱针袋")
		label(overlay,"「现在能从头听到尾了，谢谢」",Vector2(151,218),966,31,GOLD)
		label(overlay,"里面还有一声咳嗽，麻烦别擦掉\n\n我妈以前总说录得不好\n现在也没有机会再录一次了",Vector2(154,299),930,28)
		label(overlay,"昨天忙着找杂音，没有留意这些",Vector2(154,521),926,23,DIM)
		state.mark("customer_returned"); state.save_game()
		button(overlay,"回到工作台",Rect2(153,575,291,55),func(): go_room("workbench"))
		return
	begin_page("customer","一份留在柜台的委托","顾客把唱片留下，还压了一张字条")
	label(overlay,"「有时候很清楚，有时候又发沙」",Vector2(151,218),966,31,GOLD)
	label(overlay,"转速我查过了，换到另一台唱机也一样\n不过，上次换了一根针，倒是好了一阵",Vector2(154,288),946,26)
	if state.has("needle_box"):
		label(overlay,"换针后，发沙的地方少了很多\n备用细针留在工作台，这张等顾客明天来取",Vector2(153,420),926,25)
		button(overlay,"回到工作台",Rect2(153,545,291,55),func(): go_room("workbench"))
	else:
		button(overlay,"先调整转速",Rect2(153,446,295,58),func(): say_page("转速已经核对过了，再看看别的地方"))
		button(overlay,"检查并更换唱针",Rect2(487,446,337,58),func():
			discover("needle_box"); state.mark("customer_done"); show_customer())

func say_page(value: String) -> void:
	var guidance=overlay.get_node_or_null("PageGuide")
	if guidance:
		guidance.text=value; guidance.add_theme_color_override("font_color",GOLD)
		return
	var old=overlay.get_node_or_null("Feedback")
	if old: overlay.remove_child(old); old.queue_free()
	var feedback=label(overlay,value,Vector2(767,159),410,19,GOLD)
	feedback.size.y=70
	feedback.name="Feedback"
	feedback.set_meta("guide_anchor",true)

func show_sleeve() -> void:
	if not state.has("puzzle_2"):
		say("封套还被夹着，得先打开上方的圆片锁扣")
		return
	discover("sleeve")
	begin_page("sleeve","封套残页","封套内侧的字还能认出来")
	block(overlay,Rect2(209,194,860,348),Color("#bba787"))
	label(overlay,"33⅓",Vector2(263,220),650,70,Color("#3f3b34"))
	label(overlay,"微纹唱片，细针\n\n空下来的地方，也请听完",Vector2(267,327),700,29,Color("#454239"))
	button(overlay,"返回唱机",Rect2(216,573,264,54),func(): show_repair("a"))

func show_needles() -> void:
	begin_page("needles","唱针盒")
	page_art.has_fine_needle=state.has("needle_box")
	if not state.has("needle_box"):
		label(overlay,"只剩一根磨损的粗针\n先看看柜台上的委托吧",Vector2(760,242),373,28)
	else:
		label(overlay,"粗针用来读普通旧唱片\n\n封套上写着微纹唱片\n要用细针",Vector2(760,219),373,27)
		button(overlay,"放上第一张唱片",Rect2(757,505,345,60),func(): show_repair("a"))

func show_repair(mode: String) -> void:
	if not state.has("puzzle_2"):
		say(state.objective())
		return
	if not state.has("parcel"):
		say("先拆开柜台的包裹，唱片还在里面")
		return
	if (mode=="b" or mode=="compare") and state.day<2:
		say("先听完第一张，再来整理第二张")
		return
	record_mode=mode
	begin_page("repair","修复工作台","试听进度和发现会保留。比较成功时自动记入观察")
	audition_key=reading_key()
	var saved: Dictionary=heard_reads.get(audition_key,{})
	listened=float(saved.get("seconds",0.0))
	loop_time=float(saved.get("position",0.0))
	for i in range(3):
		var ids=["a","b","compare"]
		var titles=["01，熟悉的停顿","02，雨中的敲击","两盘比较"]
		var id=ids[i]
		var b=button(overlay,titles[i],Rect2(112+i*354,156,333,46),func(): show_repair(id)); b.treatment="nav"
		b.disabled=i>0 and state.day<2
		b.selected=id==mode
	record_view=RecordView.new()
	record_view.position=Vector2(108,207)
	record_view.scale=Vector2(.85,.85)
	record_view.mode=mode
	record_view.stable=state.record_a_ready()
	record_view.environment=state.environment
	record_view.offset=state.offset
	overlay.add_child(record_view)
	if mode=="a":
		label(overlay,"转速",Vector2(605,226),420,23,GOLD)
		for i in range(2):
			var speed=33 if i==0 else 45
			var b=button(overlay,"33⅓ 转" if i==0 else "45 转",Rect2(605+i*198,269,180,50),func():
				if state.rpm==speed: return
				state.rpm=speed
				audio.action("track_shift")
				state.save_game()
				show_repair("a"))
			b.selected=state.rpm==speed
			b.treatment="nav"
		label(overlay,"唱针",Vector2(605,335),420,23,GOLD)
		for i in range(2):
			var index=i
			var b=button(overlay,"粗针" if i==0 else "细针",Rect2(605+i*198,378,180,50),func():
				if state.needle==index: return
				state.needle=index
				audio.action("needle_mount" if index==1 else "needle_pick")
				state.save_game()
				show_repair("a"))
			b.disabled=i==1 and not state.has("needle_box")
			b.selected=state.needle==i
			b.treatment="nav"
		label(overlay,"封套和唱针盒里，都留着提示",Vector2(607,438),480,19,DIM)
	elif mode=="b":
		label(overlay,"听取重点",Vector2(605,234),440,26,GOLD)
		var original=button(overlay,"原始录音",Rect2(605,293,180,54),func():
			state.environment=false
			audio.action("memory_focus")
			show_repair("b"))
		original.selected=not state.environment
		var environment_button=button(overlay,"环境声",Rect2(812,293,180,54),func():
			state.environment=true
			audio.action("memory_focus")
			show_repair("b"))
		environment_button.selected=state.environment
		label(overlay,"当前：环境声" if state.environment else "当前：原始录音",Vector2(607,365),440,24,BLUE)
		label(overlay,"同一段录音，分开听旋律与周围的声音\n两种试听各自保留，不用从头再来",Vector2(607,427),465,22,DIM)
	else:
		label(overlay,"第二张唱片相对第一张的位置",Vector2(605,236),490,23,GOLD)
		button(overlay,"提前一拍",Rect2(605,294,162,54),func():
			state.offset=maxi(-2,state.offset-1)
			audio.action("track_shift")
			show_repair("compare"))
		label(overlay,"%+d 拍" % state.offset,Vector2(789,299),143,28,BLUE)
		button(overlay,"后移一拍",Rect2(957,294,164,54),func():
			state.offset=mini(2,state.offset+1)
			audio.action("track_shift")
			show_repair("compare"))
		label(overlay,"上面是旋律，暗处是停顿\n把下面的敲击移进空拍，再记下来",Vector2(607,377),490,23,DIM)
	repair_status=label(overlay,"落下唱针，听听它留下的空白",Vector2(757,103),420,17)
	repair_status.set_meta("guide_anchor",true)
	audition_meter=AuditionMeter.new(); audition_meter.position=Vector2(608,548); audition_meter.size=Vector2(480,40); overlay.add_child(audition_meter)
	playback_button=button(overlay,"落下唱针",Rect2(130,596,297,50),toggle_playback)
	playback_button.tooltip_text="落下唱针 / 暂停"
	commit_button=button(overlay,"记录片段",Rect2(608,596,223,50),commit_fragment)
	commit_button.disabled=true
	button(overlay,"恢复原始设置",Rect2(852,596,264,50),func():
		var changed=state.rpm!=45 or state.needle!=0 or state.environment or state.offset!=0
		stop_playback(); heard_reads.clear()
		state.rpm=45
		state.needle=0
		state.environment=false
		state.offset=0
		if changed: audio.action("record_return")
		show_repair(mode))
	update_audition_ui()

func reading_key() -> String:
	if record_mode=="a": return "a:%d:%d:%s" % [state.rpm,state.needle,str(state.record_a_ready())]
	if record_mode=="b": return "b:"+str(state.environment)
	return "compare:%d:%s" % [state.offset,str(state.environment)]

func cache_audition() -> void:
	if not audition_key.is_empty():
		heard_reads[audition_key]={"seconds":listened,"position":loop_time}
		state.auditions=heard_reads.duplicate(true)
		if started: save_progress()

func play_current() -> void:
	var pitch=1.36 if record_mode=="a" and state.rpm!=33 else 1.0
	var name="a_clean" if state.record_a_ready() else "a_noise"
	if record_mode=="b": name="b_rain" if state.environment else "b_original"
	elif record_mode=="compare": name="combo_%d" % state.offset
	audio.play_record(name,pitch,false,minf(loop_time*pitch,5.98))

func toggle_playback() -> void:
	if playing:
		pause_playback()
		return
	if audition_key.is_empty(): audition_key=reading_key()
	if loop_time>=6.0/(1.36 if record_mode=="a" and state.rpm!=33 else 1.0): loop_time=0
	playing=true
	if paused_audition: audio.resume_record()
	else: play_current()
	paused_audition=false
	if is_instance_valid(record_view): record_view.spinning=true
	update_audition_ui()

func pause_playback() -> void:
	playing=false; paused_audition=true
	audio.pause_record()
	cache_audition()
	if is_instance_valid(record_view): record_view.spinning=false
	update_audition_ui()

func stop_playback() -> void:
	cache_audition()
	playing=false; paused_audition=false
	listened=0; loop_time=0; audition_key=""
	if is_instance_valid(audio): audio.stop_record()
	if is_instance_valid(record_view): record_view.spinning=false
	if is_instance_valid(commit_button): commit_button.disabled=true

func update_audition_ui() -> void:
	if page!="repair": return
	if is_instance_valid(playback_button): playback_button.text="暂停试听" if playing else "继续试听" if loop_time>.05 and listened<6 else "再听一遍" if listened>=6 else "落下唱针"
	if is_instance_valid(commit_button):
		var confirmed=state.has({"a":"a_repaired","b":"knock_found","compare":"aligned"}.get(record_mode,""))
		commit_button.disabled=listened<6.0 or confirmed
		commit_button.text="已记入观察" if confirmed else "记录片段"
	if is_instance_valid(audition_meter):
		audition_meter.seconds=listened; audition_meter.playing=playing; audition_meter.complete=listened>=6
	if is_instance_valid(record_view):
		var pitch=1.36 if record_mode=="a" and state.rpm!=33 else 1.0
		record_view.progress=minf(loop_time*pitch,6.0)

func commit_fragment() -> void:
	var result=state.save_fragment(record_mode,listened)
	playing=false; paused_audition=false; audio.stop_record(); cache_audition()
	if is_instance_valid(record_view): record_view.spinning=false
	update_audition_ui()
	repair_status.text=result
	state.save_game()
	if result.begins_with("已记录"):
		var key={"a":"pause","b":"knock","compare":"response"}[record_mode]
		var data=EVIDENCE[key]
		state.observe(key,data[0],data[2],{"a":"a_clean","b":"b_rain","compare":"combo_1"}[record_mode]); state.save_game()
		audio.effect("discover",-10)
		if is_instance_valid(objective_label): objective_label.text=state.objective()

func show_musicbox() -> void:
	if state.has("memory_returned") and not state.finished: show_keepsake(); return
	var subtitle="旧机芯回到了原位，齿轮又开始转了" if state.has("core_installed") else "盒底的刻痕还在，里面却空了一处"
	begin_page("musicbox","旧音乐盒",subtitle)
	page_art.core_progress=1 if state.has("core_installed") else 0
	if state.has("puzzle_5"):
		if state.has("core_installed"):
			label(overlay,"严丝合缝",Vector2(766,217),354,34,GOLD)
			label(overlay,"空位补上了\n取件人的名字却还没想起来\n\n手指搭上发条时\n照片里的琴凳忽然很高",Vector2(768,278),351,25)
			button(overlay,"转动发条",Rect2(765,494,332,58),start_memory)
		else:
			label(overlay,"是同一枚机芯",Vector2(766,217),354,34,GOLD)
			label(overlay,"边上的缺口，刚好能对上\n\n装回去吧\n听听接下来的旋律",Vector2(768,285),351,27)
			button(overlay,"装回旧机芯",Rect2(765,494,332,58),install_musicbox)
		return
	label(overlay,"M，J",Vector2(766,216),356,38,GOLD)
	label(overlay,"机芯取走前，店里留过试听\n录音机还能放出那几秒\n\n同样的停顿\n后面也是这两个音",Vector2(768,282),351,25)
	button(overlay,"听留存的试听",Rect2(168,546,274,55),func(): audio.play_record("a_clean",1.0,false))
	if state.has("box_matched"):
		label(overlay,"连停顿的位置都一样\n已经记进证据册了",Vector2(766,481),351,24,GOLD)
	else:
		button(overlay,"旋律速度相同",Rect2(766,466,330,43),func(): say_page("转速一改，速度就变了，再听听别的地方"))
		button(overlay,"停在同一个地方",Rect2(766,519,330,43),func():
			if state.match_musicbox(1):
				state.save_game()
				audio.effect("discover")
				show_musicbox()
			else: say_page("先修好唱片，记下它的停顿，再来比较"))
		button(overlay,"来自相同年份",Rect2(766,572,330,43),func(): say_page("盒底没写日期，还判断不了年份"))

func install_musicbox() -> void:
	if installing_core or not state.install_core(): return
	state.save_game()
	installing_core=true
	var art=page_art
	for child in overlay.get_children():
		if child is Button: child.disabled=true
	var tween=create_tween()
	tween.tween_property(art,"core_progress",1.0,.2 if preferences.reduced_motion else 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	installing_core=false
	if page=="musicbox": show_musicbox()

func show_drawer() -> void:
	if not state.has("puzzle_3"):
		open_puzzle(3)
		return
	begin_page("drawer","旧抽屉","照着录音做了一遍，卡扣终于松开了")
	label(overlay,"照片夹在几封没寄出去的信里\n下方还有一张架签，写着 M，J\n\n杯子放下、拉开抽屉、摇铃\n是店里以前整理旧物的顺序",Vector2(151,215),970,28)
	button(overlay,"查看旧照片",Rect2(151,433,294,60),show_photo)

func memory_lead() -> void:
	if state.can_remember(): start_memory(); return
	if state.has("puzzle_5"): show_musicbox(); return
	begin_page("memory_lead","留在后室的机芯","同样的盒底刻痕，照片却比眼前的音乐盒完整")
	label(overlay,"照片下面压着的架签\nM，J / 已修复，待装回\n后室，上层\n\n原来的发条还在盒里\n先把那枚机芯找回来",Vector2(790,216),340,25,GOLD)
	button(overlay,"回到档案角",Rect2(788,537,332,60),func(): go_room("archive"))

func show_photo() -> void:
	begin_page("photo","照片与未寄出的信","背面写着「给小满，别急，我等你」")
	label(overlay,"音乐盒压在照片左下角\n连刻痕的缺口都一样\n\n琴凳上是空的\n谁拿着相机\n又是谁没有被拍进去",Vector2(802,210),320,25)
	if state.has("memory_unlocked"):
		button(overlay,"沿着旋律想起",Rect2(153,556,306,59),memory_lead)
	else:
		button(overlay,"放进证据册比较",Rect2(153,556,306,59),show_journal)

func show_ledger(sheet: int=0) -> void:
	begin_page("ledger","旧账本","不是每一件留在店里的东西，都有人再来取")
	state.mark("ledger_%d" % sheet); state.save_game()
	for i in range(3):
		var index=i
		var tab=button(overlay,["维修单","寄存单","后室架签"][i],Rect2(171+i*309,157,292,43),func(): show_ledger(index))
		tab.treatment="nav"; tab.selected=sheet==i
	var ink=Color("#3e4840")
	if sheet==0:
		label(overlay,"音乐盒 / M，J",Vector2(203,229),800,30,ink)
		label(overlay,"机芯拆下送修，原发条留在盒里\n试听留在录音机中，归还时再核对\n\n「不要换掉那根发条\n  停下来也没有关系」",Vector2(205,289),810,25,ink)
		label(overlay,"费用栏没有数字，只画了一条横线",Vector2(205,507),803,20,Color("#677164"))
	elif sheet==1:
		label(overlay,"旧物暂存",Vector2(203,229),800,30,ink)
		label(overlay,"唱片五张 / 音乐盒一只 / 私人信件\n\n原物主已故，暂留店内\n收件人：小满\n取件日期：",Vector2(205,285),810,25,ink)
		label(overlay,"我认得这行字迹，却想不起什么时候写下的",Vector2(205,507),803,20,Color("#677164"))
	else:
		label(overlay,"后室 / 上层架",Vector2(203,229),800,30,ink)
		label(overlay,"M，J 机芯 / 已修复，待装回\n圆片锁扣的备件，收在地板下\n\n门的铃声接收器已经换新\n搬东西时，让录音替你守着门",Vector2(205,285),810,25,ink)
		label(overlay,"取件栏空着，纸却被翻得很薄了",Vector2(205,507),803,20,Color("#677164"))

func show_journal() -> void:
	selected.clear()
	build_journal()

func build_journal() -> void:
	begin_page("journal","证据册","把两件有关的东西放在一起，看看能不能想起什么")
	page_art.keys=state.evidence.duplicate(); page_art.chosen=selected.duplicate()
	var i=0
	for key in state.evidence:
		var data=EVIDENCE.get(key,["旧线索","旧版调查记录",""])
		var k=key
		var bx=118+(i%3)*350
		var by=174+floori(i/3.0)*172
		label(overlay,data[0],Vector2(bx+17,by+12),301,23,GOLD)
		label(overlay,data[1],Vector2(bx+17,by+49),301,17,DIM)
		button(overlay,"取消选择" if key in selected else "选择",Rect2(bx+17,by+93,140,43),func():
			if k in selected: selected.erase(k)
			else:
				if selected.size()==2: selected.pop_front()
				selected.append(k)
			build_journal())
		overlay.get_child(overlay.get_child_count()-1).set_meta("evidence_id",k)
		button(overlay,"查看",Rect2(bx+177,by+93,124,43),func(): show_evidence(k))
		i+=1
	if state.evidence.is_empty(): label(overlay,"还没记下什么，先看看包裹和店里的旧物吧",Vector2(150,238),980,27)
	var desc=""
	if not selected.is_empty():
		var last=selected.back()
		desc=EVIDENCE.get(last,["旧线索"])[0]+"："+Story.evidence_body(state,last)
	label(overlay,desc,Vector2(122,524),814,19)
	button(overlay,"尝试关联",Rect2(962,563,199,61),func():
		if selected.size()!=2: return
		if state.link_evidence(selected[0],selected[1]):
			state.save_game()
			audio.effect("discover")
			memory_lead()
		else: say_page("还对不上，看看照片里的旧物吧"))

func show_hint(detailed: bool=false) -> void:
	state.hints_used+=1
	begin_page("hint","想一想","先不急，再看一眼手里的线索")
	var hint=state.objective()
	if not state.has("parcel"): hint="先拆开左侧的包裹，右侧还有一份委托"
	elif not state.has("needle_box"): hint="顾客核对过转速，问题可能在唱针上\n试试检查并更换唱针"
	elif not state.has("a_repaired"): hint="封套写着 33⅓ 和细针\n照着设置，听完一遍，再记录片段"
	elif not state.has("box_matched"): hint="去档案角看看音乐盒，听留存的试听\n它和唱片在同一个地方停下了"
	elif state.day==1: hint="可以收店了，明天再听第二张"
	elif not state.has("knock_found"): hint="第二张切到环境声\n听完一遍，把两短一长的敲击记下来"
	elif not state.has("aligned"): hint="把第二张后移一拍\n三次敲击刚好会落进第一张的空拍"
	elif not state.has("drawer_open"): hint="对照现场录音，依次操作桌上的杯子、抽屉和铃"
	elif not state.has("memory_unlocked"): hint="把照片和音乐盒放在一起比较\n盒底刻着同样的字母"
	else: hint=state.objective()
	if not state.has("puzzle_2") or (state.has("aligned") and not state.has("puzzle_3")) or (state.has("memory_unlocked") and not state.can_remember()): hint=state.objective()
	if not detailed:
		hint=state.objective()+"\n\n先留意物件的变化，已经确认的发现可以去观察记录里重看"
	label(overlay,hint,Vector2(755,192),425,25,GOLD).set_meta("guide_anchor",true)
	button(overlay,"先去观察",Rect2(756,502,200,54),close_page)
	if not detailed: button(overlay,"更具体一点",Rect2(756,570,260,54),func(): show_hint(true))
	state.save_game()

func show_notebook() -> void:
	begin_page("notebook","观察记录","已经确认的发现留在这里，声音可以重新听")
	var scroll=ScrollContainer.new()
	scroll.position=Vector2(116,180); scroll.size=Vector2(1046,445)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var entries=VBoxContainer.new(); entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	entries.add_theme_constant_override("separation",16); scroll.add_child(entries)
	for id in state.observations:
		var observation: Dictionary=state.observations[id]
		var row=Control.new(); row.custom_minimum_size=Vector2(1010,144); entries.add_child(row)
		frost(row,Rect2(0,0,1010,144),.3)
		label(row,str(observation.get("title","旧观察")),Vector2(20,10),735,24,GOLD)
		label(row,str(observation.get("body","")),Vector2(20,51),730,21,DIM)
		var replay: String=str(observation.get("replay",""))
		if not replay.is_empty():
			button(row,"重新试听",Rect2(800,46,182,50),func(): replay_observation(replay))
	if state.observations.is_empty(): label(entries,"还没有确认的发现，先看看店里的旧物吧",Vector2.ZERO,950,25)
	button(overlay,"查看证据册",Rect2(932,644,230,48),show_journal)

func replay_observation(name: String) -> void:
	audio.stop_record()
	replay_serial+=1
	var playback=replay_serial
	var serial=page_serial
	if name in ["lab_route","lab_scene"]:
		var sounds=preload("res://scripts/puzzle_state.gd").ROUTE if name=="lab_route" else preload("res://scripts/puzzle_state.gd").REPLAY
		for sound in sounds:
			if serial!=page_serial or playback!=replay_serial: return
			audio.play_record("lab_"+sound,1,false)
			await get_tree().create_timer(.85).timeout
	else:
		audio.play_record(name,1.0,false)

func show_evidence(key: String) -> void:
	var data=EVIDENCE.get(key,["旧线索","旧版调查记录",""])
	begin_page("evidence",data[0],data[1])
	if key=="photo":
		var object=preload("res://scripts/ui/found_object.gd").new()
		object.kind="photo"; object.position=Vector2(120,204); object.size=Vector2(570,320); overlay.add_child(object)
	label(overlay,Story.evidence_body(state,key),Vector2(741 if key=="photo" else 174,238),405 if key=="photo" else 865,27)
	var replay={"pause":"a_clean","musicbox":"memory","knock":"b_rain","response":"combo_1"}.get(key,"")
	if replay!="": button(overlay,"重新试听",Rect2(738,472,310,56),func(): replay_observation(replay))
	button(overlay,"回到证据册",Rect2(124,578,275,55),build_journal)

func show_settings(scroll_offset: int=0) -> void:
	begin_page("settings","游戏选项")
	settings_page=preload("res://scripts/ui/settings_page.gd").new(); settings_page.host=self; overlay.add_child(settings_page)
	display_settings=DisplaySettings.new(); display_settings.host=self; display_settings.mobile_override=preferences.mobile_override; settings_page.list.add_child(display_settings)
	settings_preferences=preload("res://scripts/ui/settings_preferences.gd").new()
	settings_preferences.host=self;settings_page.list.add_child(settings_preferences)
	settings_footer=SettingsFooter.new()
	settings_footer.setup(self,
		["保存并返回标题" if started else "返回主界面","重置设置","制作与许可","退出游戏"],
		[_settings_back,_settings_reset,show_credits,_settings_quit])
	settings_page.list.add_child(settings_footer)
	update_layout()
	settings_page.scroll.set_deferred("scroll_vertical",scroll_offset)

func _settings_back() -> void:
	if started: save_progress()
	show_title()

func _settings_reset() -> void:
	var current_language=preferences.language
	var settings_path=preferences.path
	preferences=Preferences.new(); preferences.path=settings_path
	preferences.set_resolution(preferences.native_size(get_window().current_screen)); preferences.fullscreen=true
	preferences.language=current_language; preferences.language_selected=true
	Localization.set_language(current_language)
	state.muted=false; audio.set_mute(false)
	if started: save_progress()
	preferences.apply(get_window()); preferences.save_settings(); show_settings()

func _settings_quit() -> void:
	if started: save_progress()
	get_tree().quit()

func show_credits() -> void:
	begin_page("credits","制作与许可","Lose To Loop / Godot 4.7.2 / "+VERSION)
	var scroll=ScrollContainer.new()
	scroll.position=Vector2(114,166)
	scroll.size=Vector2(1052,458)
	overlay.add_child(scroll)
	var content=RichTextLabel.new()
	content.custom_minimum_size=Vector2(1004,0)
	content.fit_content=true
	content.scroll_active=false
	content.add_theme_font_size_override("normal_font_size",20)
	content.text="试玩版场景与声音由项目脚本原创生成。故事与谜题为本次原型创作。\n\n本游戏使用 HarmonyOS Sans 字体\nCopyright 2021 Huawei Device Co., Ltd.\nHarmonyOS Sans Fonts License Agreement\n引擎：Godot / MIT License\nGodot 其他依赖许可：https://godotengine.org/license/\n\n"
	for license_file in ["Godot-MIT.txt","HarmonyOS-Sans-LICENSE.txt"]:
		content.text+=FileAccess.get_file_as_string("res://licenses/"+license_file).replace(String.chr(0),"")+"\n\n"
	scroll.add_child(content)

func close_shop() -> void:
	if state.day!=1: show_settings(); return
	if not state.can_close(): say(state.objective()); return
	begin_page("close_day",""," ")
	label(overlay,"SIDE  B",Vector2(150,207),1000,20,BLUE)
	label(overlay,"雨停以前",Vector2(146,269),960,66)
	label(overlay,"我在便笺上写下：空白，不删\n关灯前，又把这几个字描了一遍\n\n剩下的，明天再听",Vector2(151,367),920,26,DIM)
	button(overlay,"次日开店",Rect2(151,534,298,59),func():
		state.close_day(); state.save_game(); location="counter"; close_page()
		say("第二张唱片已经晾干，雨声里好像夹着几下敲击"))

func start_memory() -> void:
	if not state.can_remember(): return
	if state.has("memory_returned") and not state.finished: show_keepsake(); return
	state.mark("memory_started"); state.save_game()
	begin_page("memory","那一小段","脸仍然看不清，先看看手边还记得的东西")
	world.scene_id="memory"
	memory_time=0
	memory_art=MemoryFragments.new(); memory_art.reduced_motion=preferences.reduced_motion
	overlay.add_child(memory_art)
	for id in ["keys","stool","hand"]:
		var key: String=id
		var polygon=PackedVector2Array(MemoryFragments.REGIONS[key])
		var bounds=Geometry.bounds(polygon)
		var hit=ObjectHit.new(); hit.position=bounds.position; hit.size=bounds.size
		hit.simple_glass=preferences.is_mobile() and preferences.quality==0
		for point in polygon: hit.outline.append(point-bounds.position)
		hit.caption="查看"+MemoryFragments.LABELS[key]; hit.tooltip_text=hit.caption
		hit.pressed.connect(func(): dispatch(func(): observe_memory(key),hit.get_global_rect().get_center()))
		overlay.add_child(hit)
		var caption=button(overlay,MemoryFragments.LABELS[key],Rect2(MemoryFragments.LABEL_POS[key]-Vector2(3,31),Vector2(112,52)),func(): observe_memory(key))
		caption.treatment="text"; caption.tooltip_text="查看"+MemoryFragments.LABELS[key]
		if state.has("memory_"+key): memory_art.seen.append(key)
	memory_heading=label(overlay,"不必把整张照片想起来",Vector2(967,211),243,28,GOLD)
	memory_caption=label(overlay,"琴键、琴凳，还有那只手\n\n从一个细节开始吧",Vector2(969,300),242,23)
	memory_progress=label(overlay,"",Vector2(968,163),241,17,DIM)
	memory_progress.set_meta("guide_anchor",true)
	memory_return=button(overlay,"回到雨夜",Rect2(964,579,251,58),advance_memory)
	memory_return.disabled=not state.memory_complete()
	update_memory_progress()
	if state.memory_complete(): observe_memory("hand")

func update_memory_progress() -> void:
	memory_progress.text="慢慢看，记住的细节会留着"
	if state.memory_complete(): memory_progress.text="曲子还在等"

func observe_memory(id: String) -> void:
	if page!="memory" or not Story.MEMORY.has(id): return
	state.observe_memory(id); state.save_game()
	state.observe("memory_"+id,Story.MEMORY[id][0],Story.MEMORY[id][1]); state.save_game()
	memory_art.selected=id
	memory_art.action_at=memory_art.clock
	if id not in memory_art.seen: memory_art.seen.append(id)
	memory_heading.text=Story.MEMORY[id][0]
	memory_caption.text=Story.MEMORY[id][1]
	memory_return.disabled=not state.memory_complete()
	update_memory_progress()
	if not preferences.reduced_motion:
		memory_caption.modulate.a=.25
		create_tween().tween_property(memory_caption,"modulate:a",1.0,.3)

func advance_memory() -> void:
	if page!="memory" or not state.memory_complete(): return
	if state.finished: show_ending(); return
	show_keepsake()

func show_keepsake() -> void:
	if not state.memory_complete(): return
	memory_time=-1; world.scene_id="archive"
	begin_page("archive_record","留在今天的便笺","第一张唱片 / 原始录音保留 / 空拍保留")
	page_art.file_progress=0
	page_art.note_name=state.record_name() if state.has("memory_returned") else ""
	if not state.has("memory_returned"):
		label(overlay,"能记起的，还很少",Vector2(766,212),366,32,GOLD)
		label(overlay,"那个人的名字\n还是没有回来\n\n先给这一小段留个名字吧\n下次忘了，还能从这里听起",Vector2(768,277),368,25)
		button(overlay,"写下「等一等」",Rect2(766,505,346,55),func(): name_memory(0))
		button(overlay,"先记作「空拍」",Rect2(766,575,346,55),func(): name_memory(1))
	else:
		label(overlay,"01 / "+state.record_name(),Vector2(766,212),366,34,GOLD)
		label(overlay,"只把今天记得的写下\n没想起来的，先留空\n\n旋律还是原来的旋律\n中间那两拍，没有剪掉",Vector2(768,280),368,25)
		button(overlay,"重新写这张便笺",Rect2(158,580,343,55),func():
			state.flags.erase("memory_returned"); state.save_game(); show_keepsake())
		button(overlay,"把唱片放回封套",Rect2(766,575,346,60),file_record)

func name_memory(choice: int) -> void:
	if not state.remember_as(choice): return
	state.save_game(); show_keepsake()

func file_record() -> void:
	if filing_record or not state.finish_chapter(): return
	state.save_game(); filing_record=true
	var art=page_art
	for child in overlay.get_children():
		if child is Button: child.disabled=true
	var tween=create_tween()
	tween.tween_property(art,"file_progress",1.0,.15 if preferences.reduced_motion else .9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	filing_record=false
	show_ending()

func show_ending() -> void:
	memory_time=-1
	world.scene_id="archive"
	begin_page("ending","第一张，先收好了","Lose To Loop，空下来的地方")
	label(overlay,"01 / "+state.record_name(),Vector2(781,213),370,34,GOLD)
	var unfinished="账本上的「已故」没有被划掉\n那个人的脸，仍然看不清" if state.has("ledger_1") else "照片里的脸仍然看不清\n我没有给那个人补上名字"
	label(overlay,unfinished+"\n\n但这一次\n我把空白也留了下来",Vector2(783,282),365,25)
	label(overlay,"明天如果忘了，就从这里再听",Vector2(159,465),590,24,DIM)
	button(overlay,"翻到第三张封套",Rect2(157,505,354,48),show_next_record)
	button(overlay,"留在店里，再看一看",Rect2(157,574,354,58),func():
		location="archive"
		close_page())
	button(overlay,"保存并返回标题",Rect2(764,574,354,58),show_title)

func show_next_record() -> void:
	if not state.finished: return
	begin_page("next_record","第三张的内折","唱片还潮着，今晚先不落针")
	label(overlay,"03",Vector2(778,209),330,55,GOLD)
	label(overlay,"这张的字迹不一样\n夹在里面的纸，也没有落款",Vector2(780,291),334,26)
	label(overlay,"别把雨声擦掉\n有些东西，要隔着雨才听得见",Vector2(209,420),428,23,Color("#3d4941"))
	if state.has("third_note"):
		label(overlay,"最下面还有一行\n\n「这次，换我等你」",Vector2(780,389),340,27,GOLD)
		button(overlay,"回到第一张唱片",Rect2(777,565,340,59),show_ending)
	else:
		button(overlay,"翻开最后一折",Rect2(777,478,340,59),func():
			state.mark("third_note"); state.save_game(); show_next_record())
	button(overlay,"留在店里",Rect2(164,611,343,53),func(): location="counter"; close_page())

func _process(delta: float) -> void:
	# A fixed content_scale_size can prevent viewport.size_changed from reporting
	# Android's new physical surface. Check it even while the logical size is held.
	if preferences.is_mobile() and preferences.sync_mobile_surface(get_window()): fit.call_deferred()
	if is_instance_valid(world):
		world.reduced_motion=preferences.reduced_motion; world.effects_density=preferences.effects_density()
	if is_instance_valid(page_art): page_art.reduced_motion=preferences.reduced_motion
	if is_instance_valid(scene_layer):
		var drift=Vector2.ZERO
		if page in ["room","title"] and not preferences.reduced_motion and not OS.has_feature("mobile"):
			var mouse=root.get_local_mouse_position()
			drift=((mouse-Vector2(640,360))/Vector2(640,360)).clamp(Vector2(-1,-1),Vector2(1,1))*Vector2(5,3)
		scene_layer.position=scene_layer.position.lerp(drift,1-exp(-delta*5))
	if playing and page=="repair":
		listened=minf(6.0,listened+delta)
		loop_time+=delta
		var pitch=1.36 if record_mode=="a" and state.rpm!=33 else 1.0
		var duration=6.0/pitch
		if is_instance_valid(repair_status):
			if record_mode=="a": repair_status.text="这里停了两拍，旋律还会继续" if state.record_a_ready() and loop_time>3.0 and loop_time<4.5 else "杂音还在，看看转速和唱针" if not state.record_a_ready() else "先别急，听听最后的两个音"
			elif record_mode=="b": repair_status.text="两短一长，有人在敲桌沿" if state.environment and listened>=6 else "留意雨里夹着的敲击"
			else: repair_status.text="刚好对上了，可以记下来" if state.offset==1 and listened>=6 else "让敲击落进旋律空下来的地方"
		if loop_time>=duration:
			loop_time=duration; playing=false; audio.stop_record(); cache_audition()
			if is_instance_valid(record_view): record_view.spinning=false
			var already_recorded=state.has({"a":"a_repaired","b":"knock_found","compare":"aligned"}[record_mode])
			if listened>=6 and is_instance_valid(repair_status): repair_status.text="这段已经留在观察记录里" if already_recorded else "听到最后了，可以记录片段" if record_mode!="a" or state.record_a_ready() else "听完了，但杂音还在，换个读法试试"
			if listened>=6 and not already_recorded and ((record_mode=="b" and state.environment) or (record_mode=="compare" and state.offset==1 and state.has("knock_found"))):
				commit_fragment()
		update_audition_ui()
	if memory_time>=0: memory_time+=delta

func _input(event: InputEvent) -> void:
	if get_meta("credits_active",false):
		if event is InputEventKey and event.is_action_pressed("ui_cancel") and not event.echo:
			var credits=get_meta("active_credits",null)
			if is_instance_valid(credits): credits.request_skip()
			get_viewport().set_input_as_handled()
		return
	if rain_active and rain and rain.controls_teaching: return
	if page=="rain_intro": return
	if rain_active and page.begins_with("rain_") and not carry.busy and not rain.busy and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_TAB:
		rain.toggle_hints(); get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if get_meta("credits_active",false): return
	if page=="rain_intro": return
	if carry.busy: return
	if rain_active and rain and rain.busy: return
	if page=="splash": return
	if installing_core or filing_record: return
	if event.is_action_pressed("ui_cancel"):
		if page=="title" and is_instance_valid(menu) and menu.close_confirmation():
			get_viewport().set_input_as_handled();return
		if page=="settings" and is_instance_valid(display_settings) and display_settings.close_dropdown():
			get_viewport().set_input_as_handled(); return
		if page=="mechanism" and is_instance_valid(puzzle_lab):
			puzzle_lab.handle_back()
			return
		if rain_active and page.begins_with("rain_") and page!="rain_room":
			dispatch(rain.back); get_viewport().set_input_as_handled(); return
		if page in ["room","rain_room","title"]: dispatch(show_settings)
		elif page=="memory": dispatch(close_page)
		else: dispatch(close_page)

func save_progress() -> void:
	if rain_active and rain: rain.persist()
	else: state.save_game()

func cancel_held_buttons(node: Node) -> void:
	# Disabling cancels BaseButton's pending press without activating its action.
	# Restore availability immediately; keyboard/touch can start a fresh gesture.
	if node is BaseButton and not node.disabled and node.is_pressed():
		node.disabled=true; node.disabled=false
	for child in node.get_children(): cancel_held_buttons(child)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		set_meta("app_suspended",true)
		if is_instance_valid(carry): carry.cancel()
	elif what==NOTIFICATION_APPLICATION_RESUMED: set_meta("app_suspended",false)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and get_meta("credits_active",false):
		var credits=get_meta("active_credits",null)
		if is_instance_valid(credits): credits.request_skip()
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		cancel_held_buttons(self)
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(audio): audio.set_suspended(true)
	elif what==NOTIFICATION_APPLICATION_RESUMED and is_instance_valid(audio): audio.set_suspended(false)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and page=="rain_intro" and rain and is_instance_valid(rain.opening):
		rain.opening.toggle_pause(); return
	if rain_active and rain and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:
		rain.persist()
		if what==NOTIFICATION_WM_CLOSE_REQUEST: rain.stop()
	if page=="mechanism" and is_instance_valid(puzzle_lab):
		if what==NOTIFICATION_WM_GO_BACK_REQUEST: puzzle_lab.handle_back(); return
		if what==NOTIFICATION_APPLICATION_PAUSED: puzzle_lab.suspend(); return
		if what==NOTIFICATION_WM_CLOSE_REQUEST: puzzle_lab.suspend()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if rain_active and rain and rain.close_transient(): return
		if page=="title" and is_instance_valid(menu) and menu.close_confirmation():return
		if rain_active and rain and rain.busy: return
		if page=="settings" and is_instance_valid(display_settings) and display_settings.close_dropdown(): return
		if page=="splash" or installing_core or filing_record or (is_instance_valid(carry) and carry.busy): return
		if rain_active and page.begins_with("rain_") and page!="rain_room": dispatch(rain.back); return
		if page in ["room","rain_room"]: show_settings()
		elif page=="title": show_quit_confirmation()
		elif page=="memory": close_page()
		else: close_page()
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if not rain_active:
			if page=="repair" and playing: pause_playback()
			else: stop_playback()
		if started: save_progress()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if started: save_progress()
		audio.shutdown()
		music.shutdown()
		get_tree().quit()

func show_quit_confirmation() -> void:
	var dialog=ConfirmationDialog.new(); dialog.title="退出游戏"; dialog.dialog_text="进度已保存，要退出游戏吗？"
	dialog.ok_button_text="退出游戏"; dialog.cancel_button_text="留在游戏"
	add_child(dialog); dialog.confirmed.connect(func(): get_tree().quit()); dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(420,180))

func qa_check(condition: bool, description: String = "Unexpected game state") -> void:
	# Assertions are stripped from release exports; these QA checks must remain active.
	if not condition:
		push_error("QA FAILED: "+description)
		get_tree().quit(1)

func find_button(node: Node, text: String) -> Button:
	if node is Button and (node.text==text or node.tooltip_text==text or node.accessibility_name==text or node.get_meta("action_caption","")==text): return node
	for child in node.get_children():
		var found=find_button(child,text)
		if found!=null: return found
	return null

func click_ui(text: String) -> void:
	await await_idle()
	print("CLICK ",text," page=",page)
	var target=find_button(root,text)
	qa_check(target!=null,"Missing UI button: "+text)
	if target==null: return
	qa_check(not target.disabled,"Disabled UI button: "+text)
	if target.disabled: return
	await click_target(target)
	print("AFTER ",text," page=",page)

func run_campaign_qa() -> void:
	await preload("res://scripts/campaign_qa.gd").new().run_campaign(self)

func run_story_qa() -> void:
	await preload("res://scripts/story_qa.gd").new().run(self)

func run_rain_qa() -> void:
	await preload("res://scripts/rain_qa.gd").new().run(self)

func run_climax_qa() -> void:
	await load("res://scripts/climax_qa.gd").new().run(self)

func run_overload_qa() -> void:
	await load("res://scripts/overload_qa.gd").new().run(self)

func run_door_qa() -> void:
	await load("res://scripts/door_qa.gd").new().run(self)

func preview_door() -> void:
	await get_tree().create_timer(4.8).timeout
	rain=RainChapter.new(self); rain_active=true; started=true
	rain.model.path="user://door_preview.json"
	if not rain.model.load_save():
		rain.model.flags={"filed":true,"tag":true,"returned":true,"intro_seen":true}
		rain.model.overload.stage="waiting"
	get_window().title="失谐周期 Lose To Loop 门开了试玩"
	rain.show("door")

func show_ending_demo() -> void:
	get_window().title="失谐周期 Lose To Loop 结尾流程 Demo"
	page="ending_demo"; world.visible=true; world.scene_id="counter"
	hud.visible=false; spots.visible=false
	clear(overlay)
	var launcher=preload("res://scripts/ui/ending_demo_launcher.gd").new()
	launcher.host=self; overlay.add_child(launcher)

func lock_windows_size() -> bool:
	if OS.get_name()!="Windows": return false
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED,true)
	return DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_RESIZE_DISABLED)

func preview_overload() -> void:
	await get_tree().create_timer(4.8).timeout
	rain=RainChapter.new(self); rain_active=true; started=true
	rain.model.path="user://overload_preview.json"
	if not rain.model.load_save():
		rain.model.flags={"filed":true,"tag":true,"returned":true,"intro_seen":true,"lifted":true,"parcel":true}
	get_window().title="失谐周期 Lose To Loop 过载主线试玩"
	rain.show("overload")

func preview_climax() -> void:
	await get_tree().create_timer(4.8).timeout
	rain=RainChapter.new(self); rain_active=true; started=true
	rain.model.path="user://climax_preview.json"
	if not rain.model.load_save():
		rain.model.flags={"tag":true,"returned":true,"intro_seen":true}
	get_window().title="失谐周期 Lose To Loop 主线高潮试玩"
	rain.show("climax")

func run_preview_smoke() -> void:
	await preload("res://scripts/rain_qa.gd").new().run_preview(self)

func run_release_smoke() -> void:
	await preload("res://scripts/rain_qa.gd").new().run_release(self)

func run_ui_qa() -> void:
	await preload("res://scripts/campaign_qa.gd").new().run_ui(self)

func run_display_qa() -> void:
	await preload("res://scripts/display_qa.gd").new().run(self)

func run_fullscreen_qa() -> void:
	await preload("res://scripts/display_qa.gd").new().run_fullscreen(self)

func run_sharpness_qa() -> void:
	await preload("res://scripts/display_qa.gd").new().run_sharpness(self)

func run_slots_qa() -> void:
	await get_tree().create_timer(4.3).timeout
	new_game(); state.mark("puzzle_4"); open_puzzle(5)
	puzzle_lab.snapshot_dir=capture_folder
	await puzzle_lab.qa_solve_current()
	qa_check(state.has("puzzle_5"),"Fullscreen slot mechanism completes")
	audio.shutdown(); print("SLOTS_QA_OK"); get_tree().quit()

func click_target(target: Button) -> void:
	await await_idle()
	var point=target.get_global_transform()*target.center_point() if target.has_method("center_point") else target.get_global_rect().get_center()
	if test_mode and DisplayServer.get_name()!="headless":
		get_window().grab_focus(); get_viewport().warp_mouse(point)
		await get_tree().process_frame
	var motion=InputEventMouseMotion.new()
	motion.position=point
	# Keep a synthetic tap atomic; live OS mouse motion may arrive between frames.
	for pressed in [true,false]:
		get_viewport().push_input(motion.duplicate(),true)
		var event=InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=pressed
		get_viewport().push_input(event,true)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(.15).timeout


func run_feedback_qa() -> void:
	await preload("res://scripts/feedback_qa.gd").new().run(self)

func preview_room() -> void:
	await get_tree().create_timer(5.0).timeout
	if page=="title":
		preferences.interaction_hints=true
		new_game()
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://preview-room.png")
	print("PIXEL_NATIVE_READY")

func run_opening_qa() -> void:
	await preload("res://scripts/opening_qa.gd").new().run(self)

func run_tutorial_qa() -> void:
	await preload("res://scripts/tutorial_qa.gd").new().run(self)
