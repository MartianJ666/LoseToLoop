extends Button
var kind: String="dropdown"
var active: bool=false
var opened: bool=false
var caution: bool=false

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	set_meta("cursor_kind","select")
	for key in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(key,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_shadow_color","font_outline_color"]: add_theme_color_override(key,Color.TRANSPARENT)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var white=Color("#eee5d2")
	var dark=Color("#1b2422")
	var foreground=white
	var background=Color("#34423c")
	if kind=="segment" and not active:
		background=dark; foreground=Color("#a5acab")
	elif kind=="item":
		background=Color("#4a5a4a") if active else Color("#24312d")
		foreground=white
	elif opened: background=Color("#686e6b"); foreground=white
	if disabled: foreground=Color("#a9b3a9"); background.a=.5
	if not disabled and (is_hovered() or has_focus()): background=background.lightened(.06)
	var style=StyleBoxFlat.new(); style.bg_color=background
	style.set_corner_radius_all(6)
	if has_focus(): style.border_color=Color("#d5b881"); style.set_border_width_all(2)
	draw_style_box(style,Rect2(Vector2.ONE,size-Vector2(2,2)))
	var font=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
	var value=Localization.tr_text(text)
	var font_size=20
	var padding=24 if kind=="segment" else 64
	while font_size>12 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>size.x-padding:
		font_size-=1
	var text_width=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var left=(size.x-text_width)*.5 if kind=="segment" else 24.0
	var baseline=Vector2(left,(size.y-font.get_height(font_size))*.5+font.get_ascent(font_size)).round()
	draw_string(font,baseline,value,HORIZONTAL_ALIGNMENT_LEFT,size.x-padding,font_size,foreground)
	if kind=="dropdown":
		var p=Vector2(size.x-27,size.y*.5)
		var sign=-1 if opened else 1
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-4*sign),p+Vector2(7,-4*sign),p+Vector2(0,5*sign)]),foreground)
	elif kind=="item" and active:
		var p=Vector2(size.x-30,size.y*.5)
		draw_polyline(PackedVector2Array([p+Vector2(-7,0),p+Vector2(-2,5),p+Vector2(8,-6)]),foreground,3,true)
	if caution:
		var p=Vector2(minf(24+text_width+28,size.x-55),size.y*.5)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-11),p+Vector2(-12,10),p+Vector2(12,10)]),foreground)
		draw_line(p+Vector2(0,-5),p+Vector2(0,2),background,2,true); draw_circle(p+Vector2(0,6),1.1,background)

