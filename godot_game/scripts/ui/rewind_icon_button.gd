extends Button
const D=preload("res://scripts/ui/chapter_design.gd")
var symbol="more"
var hover_amount=0.0
var show_words=false

func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_theme_font_override("font",D.FONT)
	add_theme_font_size_override("font_size",18)
	for key in ["normal","hover","pressed","disabled","focus"]:
		add_theme_stylebox_override(key,StyleBoxEmpty.new())
	add_theme_color_override("font_color",D.TEXT)
	add_theme_color_override("font_hover_color",D.TEXT)
	add_theme_color_override("font_disabled_color",Color(D.MUTED,.38))

func present(caption: String, kind: String, words: bool) -> void:
	symbol=kind; show_words=words; text=caption if words else ""
	add_theme_color_override("font_disabled_color",Color(D.MUTED,.7 if words else .38))
	tooltip_text=caption; accessibility_name=caption
	set_meta("rewind_action",caption)
	queue_redraw()

func _process(dt: float) -> void:
	var active=is_pressed() or (not OS.has_feature("mobile") and (is_hovered() or has_focus()))
	hover_amount=move_toward(hover_amount,1.0 if not disabled and active else 0.0,dt*9)
	queue_redraw()

func _draw() -> void:
	var r=Rect2(Vector2(3,4),size-Vector2(6,8))
	if hover_amount>0:
		var fill=StyleBoxFlat.new(); fill.bg_color=Color(D.TEXT,hover_amount*(.13 if button_pressed else .07))
		fill.set_corner_radius_all(int(r.size.y/2)); draw_style_box(fill,r)
	if has_focus() and not OS.has_feature("mobile"):
		var line=StyleBoxFlat.new(); line.bg_color=Color.TRANSPARENT; line.border_color=Color(D.ACCENT,.8)
		line.set_border_width_all(1); line.set_corner_radius_all(int(r.size.y/2)); draw_style_box(line,r)
	if show_words: return
	preload("res://scripts/ui/icon_atlas.gd").paint(self,size*.5,symbol,Color(D.TEXT,.28 if disabled else 1.0))

func _has_point(point: Vector2) -> bool:
	return point.distance_to(size*.5)<=size.x*.5 if symbol=="more" else Rect2(Vector2.ZERO,size).has_point(point)
