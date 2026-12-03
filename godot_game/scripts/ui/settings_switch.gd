extends Button
const FONT=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
func _ready() -> void:
	toggle_mode=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	set_meta("cursor_kind","select")
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_shadow_color","font_outline_color"]:
		add_theme_color_override(key,Color.TRANSPARENT)
	toggled.connect(func(_value):queue_redraw())
	mouse_entered.connect(queue_redraw);mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw);focus_exited.connect(queue_redraw)
func _draw() -> void:
	var style=StyleBoxFlat.new();style.bg_color=Color("#263b3e",.88)
	style.border_color=Color("#738786",.3);style.set_border_width_all(1);style.set_corner_radius_all(4)
	if is_hovered():style.bg_color=Color("#354a4b",.95)
	if has_focus():style.border_color=Color("#d3ad73")
	draw_style_box(style,Rect2(Vector2.ZERO,size))
	var value=Localization.tr_text(text)
	var font_size=17
	while font_size>12 and FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>size.x-82:
		font_size-=1
	var baseline=(size.y-FONT.get_height(font_size))*.5+FONT.get_ascent(font_size)
	draw_string(FONT,Vector2(16,baseline).round(),value,HORIZONTAL_ALIGNMENT_LEFT,size.x-82,font_size,Color("#e8e0cb"))
	var track=Rect2(size.x-58,(size.y-20)*.5,38,20)
	var pill=StyleBoxFlat.new();pill.bg_color=Color("#d3ad73") if button_pressed else Color("#5d6a68")
	pill.set_corner_radius_all(10);draw_style_box(pill,track)
	draw_circle(Vector2(track.end.x-10 if button_pressed else track.position.x+10,track.get_center().y),7,Color("#153033") if button_pressed else Color("#c0c8c3"),true,-1,true)
