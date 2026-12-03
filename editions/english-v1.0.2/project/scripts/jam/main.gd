extends Control
const State=preload("res://scripts/jam/state.gd")
const Audio=preload("res://scripts/jam/audio.gd")
const Room=preload("res://scripts/jam/room.gd")
const ExportQA=preload("res://scripts/jam/export_qa.gd")
const FONT=preload("res://assets/fonts/HarmonyOS_Sans_SC_Regular.ttf")
const MEDIUM=preload("res://assets/fonts/HarmonyOS_Sans_SC_Medium.ttf")
const BOLD=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
const INK=Color("#101b20")
const PANEL=Color("#19272c")
const TEXT=Color("#ede3cd")
const DIM=Color("#a8b7b6")
const GOLD=Color("#d8b77b")
const RULE=Color("#56676a")
var model=State.new()
var audio: Node
var copy: Dictionary
var stage: Control
var ui: Control
var world: Control
var modal: Control
var screen="title"
var settings={"master":.9,"music":.85,"effects":.9,"clues":false,"reduced":false,"fullscreen":false}
var settings_path="user://jam_closing_track_settings.cfg"
var save_available=false
var save_finished=false
var feedback=""
var hint_index=0
var old_round=-1
var buttons: Dictionary={}
var save_timer: Timer
var suspended=false
var preview_button: Button
var reference_button: Button
var progress: Label
var waveform: Control
var silent=false

func _ready() -> void:
	name="ClosingTrackDemo"
	copy=JSON.parse_string(FileAccess.get_file_as_string("res://assets/jam/copy_en.json"))
	get_tree().auto_accept_quit=false; get_tree().quit_on_go_back=false
	get_window().title=t("window_title")+" / "+t("demo_badge")
	load_settings()
	if "--demo-test" not in OS.get_cmdline_user_args():
		get_window().min_size=Vector2i(960,540)
		get_window().size=Vector2i(1920,1080)
		get_window().mode=Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
	stage=Control.new(); stage.name="Stage"; stage.size=Vector2(1280,720); stage.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR; add_child(stage)
	world=Room.new(); world.name="ListeningRoom"; world.model=model
	world.position=Vector2(52,142); world.size=Vector2(816,459); stage.add_child(world)
	world.focused.connect(func(index): focus_source(index,false))
	world.activated.connect(func(index): focus_source(index,true))
	world.focus_moved.connect(func(strength): audio.focus_strength=strength if is_instance_valid(audio) else 1.0)
	ui=Control.new(); ui.name="Interface"; ui.size=stage.size; ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; stage.add_child(ui)
	audio=Audio.new(); audio.model=model; add_child(audio)
	apply_audio()
	save_timer=Timer.new(); save_timer.one_shot=true; save_timer.wait_time=.2
	save_timer.timeout.connect(save_settings); add_child(save_timer)
	var probe=State.new(); save_available=probe.load_save(); save_finished=probe.finished
	resized.connect(fit); fit(); rebuild()
	if "--demo-export-qa" in OS.get_cmdline_user_args():
		call_deferred("export_qa")
	elif "--demo-film" in OS.get_cmdline_user_args(): call_deferred("record_film")

func t(key: String) -> String: return str(copy.ui.get(key,key))
func story(id: String) -> String:
	for item in copy.story_beats+copy.ending:
		if item.id==id: return item.text
	return ""
func fit() -> void:
	if not is_instance_valid(stage): return
	var available=get_viewport_rect().size
	var factor=minf(available.x/1280,available.y/720)
	stage.scale=Vector2.ONE*factor; stage.position=(available-stage.size*factor)*.5
	for font in [FONT,MEDIUM,BOLD]: font.oversampling=maxf(1,ceilf(factor))
	queue_redraw()
func _draw() -> void: draw_rect(Rect2(Vector2.ZERO,size),INK)
func clear(parent: Node) -> void:
	for child in parent.get_children(): parent.remove_child(child); child.queue_free()
func plate(parent: Control,rect: Rect2,color: Color=PANEL,border: Color=RULE,radius: int=8) -> Panel:
	var p=Panel.new(); p.position=rect.position; p.size=rect.size
	var style=StyleBoxFlat.new(); style.bg_color=color; style.border_color=border
	style.set_border_width_all(1); style.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel",style); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(p); return p
func label(parent: Control,value: String,rect: Rect2,px: int=18,color: Color=TEXT,strong: bool=false) -> Label:
	var l=Label.new(); l.text=value; l.position=rect.position; l.size=rect.size
	l.add_theme_font_override("font",BOLD if strong else FONT); l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color); l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.clip_text=true
	l.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR; l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l); return l
func button(parent: Control,key: String,rect: Rect2,action: Callable,primary: bool=false,selected: bool=false) -> Button:
	var b=Button.new(); b.name="Action_"+key; b.text=t(key); b.position=rect.position; b.size=rect.size
	b.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	b.clip_text=true; b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",MEDIUM); b.add_theme_font_size_override("font_size",18)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var color=GOLD if primary else Color("#33464a") if selected else PANEL
		var style=StyleBoxFlat.new(); style.bg_color=color.lightened(.06) if state=="hover" else color.darkened(.1) if state=="pressed" else color
		style.border_color=GOLD if selected or state=="focus" else RULE
		style.set_border_width_all(1); style.set_corner_radius_all(8)
		style.content_margin_left=10; style.content_margin_right=10
		b.add_theme_stylebox_override(state,style)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: b.add_theme_color_override(state,INK if primary else TEXT)
	b.add_theme_color_override("font_disabled_color",Color("#77898b"))
	b.pressed.connect(action); parent.add_child(b)
	if parent==ui: buttons[key]=b
	return b

func rebuild() -> void:
	clear(ui); buttons.clear(); preview_button=null; reference_button=null
	world.model=model; audio.model=model
	world.interactive=screen=="game" and model.phase=="room" and not is_instance_valid(modal)
	world.reduced_motion=settings.reduced; world.selected=model.focus
	world.outside=screen=="game" and model.phase in ["ending","finished"] and model.ending_step>=3
	world.lights=not (screen=="game" and model.phase in ["ending","finished"] and model.ending_step>=1)
	label(ui,t("brand").to_upper(),Rect2(54,18,500,24),14,DIM)
	label(ui,copy.title,Rect2(52,44,760,54),38,TEXT,true)
	label(ui,t("demo_badge"),Rect2(1070,25,158,30),16,GOLD)
	if screen=="title": build_title(); return
	if model.phase=="intro": build_intro(); return
	if model.phase in ["ending","finished"]: build_ending(); return
	build_game()

func build_title() -> void:
	audio.set_enabled(false); world.interactive=false
	plate(ui,Rect2(876,142,352,459))
	label(ui,copy.tagline,Rect2(902,174,300,96),23,TEXT)
	button(ui,"start",Rect2(902,304,300,48),func():
		if save_available: restart_prompt()
		else: new_game(),true)
	var continue_button=button(ui,"review" if save_finished else "continue",Rect2(902,368,300,44),continue_game)
	continue_button.disabled=not save_available
	button(ui,"settings",Rect2(902,430,300,44),show_settings)
	button(ui,"quit",Rect2(902,492,300,44),quit_game)
	label(ui,t("controls_help"),Rect2(54,622,780,60),18,DIM)
	label(ui,t("original_demo_audio"),Rect2(54,688,1150,22),14,DIM)

func new_game() -> void:
	model=State.new(); model.save(); save_available=true; save_finished=false; feedback=""; screen="game"; hint_index=0
	audio.model=model; audio.set_enabled(false); rebuild()
func continue_game() -> void:
	if not model.load_save(): new_game(); return
	if model.finished: model.phase="room"; model.round_index=1; model.selected=[1,0,1]; model.kept=[1,0,1]
	screen="game"; feedback=""; audio.model=model
	audio.set_enabled(model.phase in ["room","ending"]); rebuild()
func restart_prompt() -> void:
	var p=open_modal("restart_title",Rect2(350,190,580,310))
	label(p,t("restart_body"),Rect2(32,83,516,84),22)
	button(p,"cancel",Rect2(32,218,245,46),close_modal)
	button(p,"restart_confirm",Rect2(303,218,245,46),func(): close_modal(); new_game(),true)
func build_intro() -> void:
	model.remember(story(["intro_01","intro_02","intro_03","intro_04"][model.intro_step])); model.save()
	plate(ui,Rect2(876,142,352,459))
	label(ui,t("note_title"),Rect2(902,166,300,40),25,TEXT,true)
	label(ui,story(["intro_01","intro_02","intro_03","intro_04"][model.intro_step]),Rect2(902,230,300,190),25)
	button(ui,"continue",Rect2(902,502,300,46),advance,true)
	if model.intro_step>0: button(ui,"back",Rect2(902,432,140,42),undo)
	label(ui,t("controls_help"),Rect2(54,622,780,58),18,DIM)
	footer()
func build_game() -> void:
	audio.set_enabled(true)
	label(ui,t("round_rain" if model.round_index==0 else "round_quiet"),Rect2(54,105,510,29),18,GOLD)
	if settings.clues:
		label(ui,t("reference_label")+": "+t("env_rain" if model.round_index==0 else "env_quiet")+" / "+t("rhythm_long_short"),Rect2(410,104,458,28),12,DIM)
	reference_button=button(ui,"play_reference",Rect2(932,83,296,44),play_reference)
	plate(ui,Rect2(892,142,336,459))
	for i in range(3):
		var index=i
		button(ui,model.SOURCES[i],Rect2(908+i*101,157,96,38),func(): focus_source(index,true),false,model.focus==i)
	label(ui,t(model.SOURCES[model.focus]),Rect2(916,207,288,41),27,TEXT,true)
	var kept_prompt=t("take_prompt")
	if int(model.kept[model.focus])>=0: kept_prompt=t("kept_label")+": "+t("track_a" if int(model.kept[model.focus])==0 else "track_b")
	label(ui,kept_prompt,Rect2(916,254,288,57),17,DIM)
	for take in range(2):
		var selected_take=take
		button(ui,"track_a" if take==0 else "track_b",Rect2(916+take*148,322,140,44),func():
			model.choose(model.focus,selected_take); audio.preview=true; audio.audition(); feedback=""; rebuild(),false,int(model.selected[model.focus])==take)
	preview_button=button(ui,"listen",Rect2(916,382,140,44),func(): audio.audition())
	button(ui,"compare",Rect2(1064,382,140,44),func(): audio.compare()).disabled=model.kept.all(func(value): return int(value)<0)
	if model.complete():
		label(ui,story("stage1_match" if model.round_index==0 else "stage2_match"),Rect2(916,437,288,84),18,TEXT)
	elif bool(settings.clues):
		var feature=model.features(model.focus)
		label(ui,t("env_rain" if feature[0]=="rain" else "env_quiet"),Rect2(916,439,288,27),16,GOLD)
		label(ui,t("rhythm_long_short" if feature[1]=="A" else "rhythm_short_long"),Rect2(916,470,288,27),16,GOLD)
	else:
		label(ui,t("focus_prompt"),Rect2(916,442,288,58),17,DIM)
	var already=int(model.kept[model.focus])==int(model.selected[model.focus])
	var keep_button=button(ui,"reconsider" if already else "keep",Rect2(916,535,288,46),func():
		if already: model.release(model.focus); notify(copy.feedback.take_released,true)
		else:
			model.keep(model.focus); notify(copy.feedback[model.mismatch(model.focus)],true)
			audio.preview=false
			if model.complete(): notify(copy.feedback.stage_solved)
		audio.sync(); rebuild(),not already)
	if model.complete():
		model.remember(story("stage1_match" if model.round_index==0 else "stage2_match")); model.save()
		keep_button.hide()
		button(ui,"continue_to_quiet" if model.round_index==0 else "leave_shop",Rect2(916,535,288,46),advance,true)
		button(ui,"reconsider",Rect2(1104,211,100,36),func(): model.release(model.focus); audio.sync(); feedback=""; rebuild())
	for i in range(3):
		var at=world.position+world.point(i)+Vector2(-69,34)
		plate(ui,Rect2(at,Vector2(138,29)),Color(.05,.1,.12,.85),Color(RULE,.6),14)
		var item=label(ui,t(model.SOURCES[i]),Rect2(at,Vector2(138,29)),16,TEXT)
		item.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var kept_text=t("kept_count")
	if kept_text.contains("%d"): kept_text=kept_text%model.match_count()
	label(ui,kept_text,Rect2(52,610,330,30),18,GOLD)
	label(ui,t("guide_stage1" if model.round_index==0 else "guide_stage2"),Rect2(410,610,818,32),18,DIM)
	if not model.complete() and not feedback.is_empty():
		plate(ui,Rect2(78,522,760,54),Color("#13262c"),RULE)
		label(ui,feedback,Rect2(98,529,718,40),18,TEXT)
	footer()
func footer() -> void:
	button(ui,"undo",Rect2(52,661,86,40),undo).disabled=model.undo_stack.is_empty()
	button(ui,"redo",Rect2(150,661,86,40),redo).disabled=model.redo_stack.is_empty()
	button(ui,"review",Rect2(248,661,146,40),show_review)
	button(ui,"help",Rect2(414,661,84,40),show_help)
	button(ui,"settings",Rect2(510,661,114,40),show_settings)
	button(ui,"back_to_title",Rect2(1078,661,150,40),to_title)
func focus_source(index: int, play: bool) -> void:
	if screen!="game" or model.phase!="room" or is_instance_valid(modal): return
	if model.focus==index and not play: return
	model.focus=index; audio.preview=true
	audio.solo.stop()
	if play or not audio.reference.playing: audio.audition()
	rebuild()
func play_reference() -> void:
	audio.play_reference(); model.remember(t("reference_label")+": "+t("round_rain" if model.round_index==0 else "round_quiet")); model.save()
func notify(value: String,context: bool=false) -> void:
	feedback=value
	var entry=t(model.SOURCES[model.focus])+" / "+t("track_a" if int(model.selected[model.focus])==0 else "track_b")+": "+value if context else value
	model.remember(entry); model.save()
func advance() -> void:
	var old_phase=model.phase
	if not model.advance(): return
	feedback=""; hint_index=0; audio.sync()
	if model.phase=="room":
		audio.preview=true
		if old_phase=="room": notify(story("stage2_intro"))
	elif model.phase=="ending":
		if old_phase=="room": audio.cue("outro")
		elif model.ending_step==3: audio.cue("bell")
		elif model.ending_step==4: audio.cue("lock")
	if model.phase=="finished": to_title(); return
	rebuild()
func undo() -> void:
	if model.undo():
		audio.sync(); audio.stop_cues(); feedback=""; screen="game"; audio.set_enabled(model.phase in ["room","ending"]); rebuild()
func redo() -> void:
	if model.redo():
		audio.sync(); audio.stop_cues(); feedback=""; screen="game"; audio.set_enabled(model.phase in ["room","ending"]); rebuild()
func build_ending() -> void:
	world.interactive=false
	var lines=["outro_01","outro_02","end_01","end_02","end_03"]
	var id=lines[clampi(model.ending_step,0,4)]
	model.remember(story(id)); model.save()
	plate(ui,Rect2(876,142,352,459))
	label(ui,t("end_title"),Rect2(902,174,300,48),29,TEXT,true)
	label(ui,story(id),Rect2(902,249,300,164),24)
	button(ui,"finish" if model.ending_step==4 else "continue",Rect2(902,502,300,46),advance,true)
	footer()
func to_title() -> void:
	model.save(); save_available=true; save_finished=model.finished; screen="title"; audio.set_enabled(false); audio.stop_cues(); rebuild()

func open_modal(key: String,rect: Rect2=Rect2(330,88,620,544)) -> Panel:
	if is_instance_valid(modal): modal.hide(); modal.queue_free()
	modal=Control.new(); modal.name="Modal"; modal.size=Vector2(1280,720); stage.add_child(modal)
	var shade=ColorRect.new(); shade.size=modal.size; shade.color=Color(0,.02,.03,.82); shade.mouse_filter=Control.MOUSE_FILTER_STOP; modal.add_child(shade)
	var panel=plate(modal,rect,PANEL,RULE,12); panel.mouse_filter=Control.MOUSE_FILTER_STOP
	label(panel,t(key),Rect2(30,22,rect.size.x-60,46),29,TEXT,true)
	world.interactive=false; audio.set_paused(true); return panel
func close_modal() -> void:
	if is_instance_valid(modal): modal.hide(); modal.queue_free(); modal=null
	audio.set_paused(suspended); world.interactive=screen=="game" and model.phase=="room"
func show_help() -> void:
	var panel=open_modal("hint_title",Rect2(330,150,620,390))
	var values=copy.hints["stage1" if model.round_index==0 else "stage2"]
	label(panel,values[mini(hint_index,values.size()-1)],Rect2(30,97,560,126),25)
	model.remember(values[mini(hint_index,values.size()-1)]); model.save(); hint_index+=1
	button(panel,"help",Rect2(30,302,268,46),show_help)
	button(panel,"back",Rect2(322,302,268,46),close_modal,true)
func show_review() -> void:
	var panel=open_modal("review_title")
	var scroll=ScrollContainer.new(); scroll.position=Vector2(30,88); scroll.size=Vector2(560,352)
	panel.add_child(scroll)
	var list=VBoxContainer.new(); list.size_flags_horizontal=Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation",16); scroll.add_child(list)
	var entries=model.journal if not model.journal.is_empty() else [t("review_empty")]
	for entry in entries:
		var text=Label.new(); text.text=entry; text.add_theme_font_override("font",FONT); text.add_theme_font_size_override("font_size",19)
		text.add_theme_color_override("font_color",TEXT); text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal=Control.SIZE_EXPAND_FILL; text.custom_minimum_size=Vector2(520,56); list.add_child(text)
	button(panel,"back",Rect2(30,468,560,46),close_modal,true)
func show_pause() -> void:
	var panel=open_modal("pause_title",Rect2(390,164,500,392))
	button(panel,"resume",Rect2(30,98,440,48),close_modal,true)
	button(panel,"settings",Rect2(30,166,440,44),show_settings)
	button(panel,"back_to_title",Rect2(30,230,440,44),func(): close_modal(); to_title())
	button(panel,"quit",Rect2(30,294,440,44),quit_game)
func show_settings() -> void:
	var panel=open_modal("settings_title",Rect2(330,56,620,608))
	for index in range(3):
		var key=["master","music","effects"][index]
		var caption=["master_volume","music_volume","effects_volume"][index]
		label(panel,t(caption),Rect2(30,94+index*85,300,34),21)
		var amount=label(panel,str(roundi(float(settings[key])*100))+"%",Rect2(492,94+index*85,98,34),19,GOLD)
		amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var slider=HSlider.new(); slider.name="Volume_"+key; slider.position=Vector2(30,131+index*85); slider.size=Vector2(560,32)
		slider.min_value=0; slider.max_value=100; slider.step=1; slider.value=float(settings[key])*100
		for part in ["slider","grabber_area","grabber_area_highlight"]:
			var style=StyleBoxFlat.new(); style.bg_color=GOLD if part!="slider" else RULE
			style.content_margin_top=2; style.content_margin_bottom=2; style.set_corner_radius_all(2)
			slider.add_theme_stylebox_override(part,style)
		slider.value_changed.connect(func(value): settings[key]=value/100.0; amount.text=str(roundi(value))+"%"; apply_audio(); save_timer.start())
		panel.add_child(slider)
	for index in range(3):
		var key=["clues","reduced","fullscreen"][index]
		var caption=["audio_clues","reduced_motion","fullscreen"][index]
		var toggle=CheckButton.new(); toggle.name="Setting_"+key; toggle.text=t(caption); toggle.position=Vector2(30,359+index*48); toggle.size=Vector2(560,42)
		toggle.add_theme_font_override("font",FONT); toggle.add_theme_font_size_override("font_size",20); toggle.add_theme_color_override("font_color",TEXT)
		toggle.button_pressed=bool(settings[key]); panel.add_child(toggle)
		toggle.toggled.connect(func(value):
			settings[key]=value
			if key=="fullscreen": get_window().mode=Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
			world.reduced_motion=settings.reduced; save_settings())
	button(panel,"settings_back",Rect2(30,536,560,44),func(): save_settings(); close_modal(); rebuild(),true)
func apply_audio() -> void:
	if is_instance_valid(audio): audio.master=float(settings.master); audio.music=float(settings.music); audio.effects=float(settings.effects)
	if is_instance_valid(audio) and (audio.music<=0 or audio.master<=0):
		for bank in audio.music_banks:
			for player in bank: player.volume_db=-80
		audio.ending_music.volume_db=-80
	if is_instance_valid(audio) and (audio.effects<=0 or audio.master<=0):
		for player in audio.voices.values(): player.volume_db=-80
		for player in [audio.reference,audio.solo,audio.effect,audio.ambience]: player.volume_db=-80
func save_settings() -> void:
	var cfg=ConfigFile.new()
	for key in settings: cfg.set_value("demo",key,settings[key])
	cfg.save(settings_path)
func load_settings() -> void:
	var cfg=ConfigFile.new()
	if cfg.load(settings_path)!=OK: return
	for key in settings:
		var value=cfg.get_value("demo",key,settings[key])
		if key in ["master","music","effects"]: settings[key]=clampf(float(value),0,1)
		else: settings[key]=bool(value)
func quit_game() -> void:
	if screen=="game": model.save()
	save_settings(); audio.shutdown(); get_tree().quit()
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE:
		if is_instance_valid(modal): close_modal()
		elif screen=="game": show_pause()
		else: show_settings()
		get_viewport().set_input_as_handled()
	elif not is_instance_valid(modal) and screen=="game" and model.phase=="room":
		if event.ctrl_pressed and event.keycode==KEY_Z: undo(); get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode==KEY_Y: redo(); get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_1,KEY_2,KEY_3]: focus_source(event.keycode-KEY_1,true); get_viewport().set_input_as_handled()
func _notification(what: int) -> void:
	if not is_instance_valid(audio): return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		suspended=true; audio.set_paused(true)
		if screen=="game": model.save()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		suspended=false; audio.set_paused(is_instance_valid(modal))
	elif what==NOTIFICATION_WM_CLOSE_REQUEST: quit_game()
func _process(_delta: float) -> void:
	if is_instance_valid(reference_button): reference_button.text=t("reference_active") if audio.reference.playing else t("play_reference")
func export_qa() -> void:
	await get_tree().create_timer(.7).timeout
	var runner=ExportQA.new()
	await runner.run(self)
func record_film() -> void:
	await get_tree().create_timer(.7).timeout
	var runner=ExportQA.new()
	await runner.film(self)
