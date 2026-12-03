extends RefCounted
## Shared chrome for functional controls; object silhouettes keep their own hit art.
const D=preload("res://scripts/ui/chapter_design.gd")
const RADIUS=10

static func touch_ui() -> bool:
	return OS.has_feature("mobile")

static func plate(fill: Color, edge: Color, radius: int=RADIUS) -> StyleBoxFlat:
	var style=StyleBoxFlat.new()
	style.bg_color=fill; style.border_color=edge
	style.set_border_width_all(1); style.set_corner_radius_all(radius)
	style.anti_aliasing=true; style.anti_aliasing_size=1.0
	style.content_margin_left=12; style.content_margin_right=12
	style.content_margin_top=6; style.content_margin_bottom=6
	return style

static func apply(button: Button) -> void:
	button.flat=false
	button.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal",plate(D.SURFACE,Color(D.RULE,.8)))
	button.add_theme_stylebox_override("hover",plate(D.SURFACE if touch_ui() else D.SURFACE.lightened(.06),Color(D.RULE,.8) if touch_ui() else D.ACCENT))
	button.add_theme_stylebox_override("pressed",plate(D.SURFACE.lightened(.1),D.ACCENT))
	button.add_theme_stylebox_override("disabled",plate(Color(D.SURFACE,.45),Color(D.RULE,.3)))
	var focus=plate(Color.TRANSPARENT,D.ACCENT)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new() if touch_ui() else focus)
	button.add_theme_color_override("font_color",D.TEXT)
	button.add_theme_color_override("font_hover_color",D.TEXT)
	button.add_theme_color_override("font_pressed_color",D.TEXT)
	button.add_theme_color_override("font_disabled_color",Color(D.MUTED,.55))
