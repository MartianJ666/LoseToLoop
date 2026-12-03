extends Button
const Design=preload("res://scripts/ui/chapter_design.gd")
const Symbols=preload("res://scripts/ui/control_symbols.gd")
const ButtonSkin=preload("res://scripts/ui/button_skin.gd")
var symbol: String=""
var treatment: String="glass"
var accent=Design.ACCENT
var hover_amount: float=0
var press_amount: float=0
var selected: bool=false
var subcaption: String=""
var caption_label: Label
var keyboard_focus: bool=false

func _init() -> void:
	# Captions are fitted by the child label. Native text must not force a wider
	# button before _ready, particularly when English is longer than Chinese.
	clip_text=true

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(key,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_shadow_color","font_outline_color"]: add_theme_color_override(key,Color.TRANSPARENT)
	set_meta("cursor_kind","select")
	caption_label=Label.new(); caption_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	caption_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; caption_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption_label.clip_text=true
	caption_label.add_theme_font_override("font",Design.MEDIUM_FONT)
	caption_label.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(caption_label)
	resized.connect(_sync_caption_rect)
	call_deferred("_sync_caption_rect")
	refresh_caption()
func _process(dt: float) -> void:
	var hover=(not ButtonSkin.touch_ui() and is_hovered()) or (has_focus() and keyboard_focus)
	hover_amount=lerpf(hover_amount,1.0 if hover and not disabled else 0.0,1-exp(-dt*22))
	press_amount=1.0 if is_pressed() else 0.0; queue_redraw()
	refresh_caption()

func refresh_caption() -> void:
	# Transitions can pause processing immediately after a new screen is built.
	# Populate the caption in _ready, before its first visible frame.
	var rendered=Localization.tr_text(text)
	caption_label.visible=symbol.is_empty()
	caption_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if rendered.length()>4 else TextServer.AUTOWRAP_OFF
	var font=Design.FONT if treatment=="primary" else Design.MEDIUM_FONT
	if caption_label.get_theme_font("font")!=font: caption_label.add_theme_font_override("font",font)
	if caption_label.text!=rendered: caption_label.text=rendered
	var font_size=get_theme_font_size("font_size")
	var available=maxf(1,size.x-18)
	while font_size>12 and caption_label.get_theme_font("font").get_multiline_string_size(rendered,HORIZONTAL_ALIGNMENT_CENTER,available,font_size).y>size.y-10:
		font_size-=1
	if caption_label.get_theme_font_size("font_size")!=font_size: caption_label.add_theme_font_size_override("font_size",font_size)
	var ink=Design.PAPER_INK if treatment=="primary" else Design.MUTED if disabled or treatment=="quiet" else accent if selected or hover_amount>.02 else Design.TEXT
	if caption_label.get_theme_color("font_color")!=ink: caption_label.add_theme_color_override("font_color",ink)

func _sync_caption_rect() -> void:
	if not is_instance_valid(caption_label): return
	caption_label.offset_left=0
	caption_label.offset_top=0
	caption_label.offset_right=0
	caption_label.offset_bottom=0
func _draw() -> void:
	if not symbol.is_empty():
		var atlas=preload("res://scripts/ui/icon_atlas.gd")
		atlas.paint(self,size*.5,"circle_fill",Color(Design.TEXT,.025+.055*hover_amount+.04*press_amount),48)
		atlas.paint(self,size*.5,"circle_ring",Color(Design.TEXT,.13+.16*hover_amount),48)
		Symbols.paint(self,size*.5,symbol,Color(Design.MUTED,.4) if disabled else Design.ACCENT if hover_amount>.5 or press_amount>0 else Design.TEXT)
		if has_focus() and keyboard_focus: atlas.paint(self,size*.5,"circle_ring",Design.ACCENT,44)
		return
	var active=selected or hover_amount>.02
	var color=Design.MUTED if disabled else Design.TEXT
	if active and not disabled: color=accent
	var box=Rect2(Vector2.ONE,size-Vector2.ONE*2)
	if treatment=="quiet":
		if active or press_amount>0:
			var plate=ButtonSkin.plate(Color(Design.SURFACE,.35),Color(Design.RULE,.3))
			draw_style_box(plate,box)
	elif treatment=="primary":
		var plate=ButtonSkin.plate(Design.PAPER if active or press_amount>0 else Design.PAPER.darkened(.1),Design.ACCENT)
		draw_style_box(plate,box); color=Design.PAPER_INK
	else:
		var fill=Design.SURFACE.lightened(.06*hover_amount+.1*press_amount)
		var plate=ButtonSkin.plate(fill,accent if selected or press_amount>0 else Color(Design.RULE,.8))
		if disabled: plate.bg_color.a=.45; plate.border_color.a=.3
		draw_style_box(plate,box)
	if has_focus() and keyboard_focus: draw_rect(box.grow(-2),accent,false,1.5,true)
	if selected or hover_amount>.1:
		draw_line(Vector2(size.x*.5-18,size.y-5),Vector2(size.x*.5+18,size.y-5),Color(accent,hover_amount if not selected else 1),1.5,true)

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton: keyboard_focus=true
	elif event is InputEventMouseButton or event is InputEventMouseMotion or event is InputEventScreenTouch: keyboard_focus=false
