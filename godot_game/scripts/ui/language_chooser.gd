extends Control

signal selected(language: String)
var suggested_language="zh"
var panel: Panel
var english: Button
var chinese: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	z_index=130
	var shade=ColorRect.new()
	shade.color=Color(0.015,0.025,0.028,.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	panel=Panel.new()
	panel.size=Vector2(500,340)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#252b29")
	style.border_color=Color("#d3ad73")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	var heading=Label.new()
	heading.text="Choose your language / 选择语言"
	heading.position=Vector2(32,34)
	heading.size=Vector2(436,46)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",24)
	heading.clip_text=true
	heading.add_theme_color_override("font_color",Color("#e8e0cb"))
	panel.add_child(heading)
	var hint=Label.new()
	hint.text="You can change this later in Settings.\n之后可以在“选项设置”中切换。"
	hint.position=Vector2(34,92)
	hint.size=Vector2(432,58)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",17)
	hint.add_theme_color_override("font_color",Color("#9aa8a3"))
	panel.add_child(hint)
	english=_button("English",Vector2(62,174),func(): selected.emit("en"))
	panel.add_child(english)
	chinese=_button("中文",Vector2(62,246),func(): selected.emit("zh"))
	panel.add_child(chinese)
	resized.connect(_layout)
	_layout()
	if suggested_language=="en": english.grab_focus()
	else: chinese.grab_focus()

func _button(caption: String, position: Vector2, action: Callable) -> Button:
	var button=Button.new()
	button.text=caption
	button.position=position
	button.size=Vector2(376,56)
	button.add_theme_font_size_override("font_size",22)
	button.pressed.connect(action)
	return button

func _layout() -> void:
	if not is_instance_valid(panel): return
	# This control lives inside the manually scaled 1280×720 scene canvas.
	# Physical Android viewport pixels would scale the centering offset twice.
	panel.position=((size-panel.size)*.5).round()
	queue_redraw()
