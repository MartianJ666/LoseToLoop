extends Button
const Design=preload("res://scripts/ui/chapter_design.gd")
var symbol: String="help"
var words: bool=false
func _ready() -> void:
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
func present(caption: String,kind: String,show_words: bool) -> void:
	symbol=kind; words=show_words; text=caption if words else ""; tooltip_text=caption
	add_theme_font_override("font",Design.FONT); add_theme_font_size_override("font_size",18)
	add_theme_color_override("font_color",Design.MUTED); add_theme_color_override("font_hover_color",Design.TEXT)
	for state in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(state,StyleBoxEmpty.new())
	preload("res://scripts/ui/button_skin.gd").apply(self)
	queue_redraw()
func _process(_dt: float) -> void: queue_redraw()
func _draw() -> void:
	var ink=Design.TEXT if is_pressed() or (not OS.has_feature("mobile") and (is_hovered() or has_focus())) else Design.MUTED
	var c=size*.5
	if words:
		draw_line(Vector2(12,size.y-7),Vector2(size.x-12,size.y-7),Color(ink,.5),1,true); return
	var atlas=preload("res://scripts/ui/icon_atlas.gd")
	atlas.paint(self,c,"next" if symbol=="skip" else "guide",ink)
	if has_focus() and not OS.has_feature("mobile"): atlas.paint(self,c,"circle_ring",Design.ACCENT,44)
