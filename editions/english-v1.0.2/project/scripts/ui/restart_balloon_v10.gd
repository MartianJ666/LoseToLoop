extends Control
signal cancelled
signal confirmed
var host: Control
var save_summary=""
var panel: Control
var cancel_button: Button
var confirm_button: Button
var expanded_bounds: Rect2
# Menu-local click anchor: translate the entire panel so its tail tip lands here.
var anchor_point: Vector2=Vector2(986,315)
const TAIL_TIP=Vector2(285,170)
const FONT=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")

class BalloonPanel extends Control:
	func _draw() -> void:
		var tail=PackedVector2Array([Vector2(244,148),Vector2(273,148),Vector2(285,170)])
		var shadow=StyleBoxFlat.new();shadow.bg_color=Color(0,0,0,.24);shadow.set_corner_radius_all(10)
		draw_style_box(shadow,Rect2(Vector2(3,4),size))
		var style=StyleBoxFlat.new();style.bg_color=Color("#fff8dc");style.border_color=Color("#a38b61");style.set_border_width_all(1);style.set_corner_radius_all(10)
		draw_style_box(style,Rect2(Vector2.ZERO,size))
		draw_colored_polygon(tail,Color("#fff8dc"))
		draw_polyline(PackedVector2Array([tail[0],tail[2],tail[1]]),Color("#a38b61"),1,true)

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shield=Button.new();shield.focus_mode=Control.FOCUS_NONE
	shield.position=host.content_bounds.position;shield.size=host.content_bounds.size
	for state in ["normal","hover","pressed","focus"]:shield.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	shield.pressed.connect(func():cancelled.emit());add_child(shield)
	panel=BalloonPanel.new();panel.position=anchor_point-TAIL_TIP;panel.size=Vector2(340,148)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP;panel.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR;add_child(panel)
	text("要从头开始吗？",Vector2(18,13),285,22,Color("#383b34"))
	text(("当前："+save_summary+"\n" if not save_summary.is_empty() else "从头开始，重新调查唱片店\n")+"已有存档会被替换，确定要重玩吗？",Vector2(18,46),310,16,Color("#56594c"))
	var close=choice("×",Rect2(304,7,28,28),func():cancelled.emit(),false,true)
	close.tooltip_text="取消重新开始"
	cancel_button=choice("保留进度",Rect2(18,100,143,34),func():cancelled.emit())
	confirm_button=choice("从头重玩",Rect2(177,100,145,34),func():confirmed.emit(),true)
	cancel_button.grab_focus()

func text(value: String,at: Vector2,width: float,font_size: int,color: Color) -> void:
	var label=preload("res://scripts/ui/story_label.gd").new();label.text=value;label.position=at;label.size=Vector2(width,48)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE;label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",font_size);label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_shadow_color",Color.TRANSPARENT);label.add_theme_constant_override("outline_size",0)
	label.configure("title" if font_size>=23 else "body")
	panel.add_child(label)

func choice(caption: String,box: Rect2,action: Callable,primary: bool=false,close: bool=false) -> Button:
	var button=Button.new();button.text=caption;button.position=box.position;button.size=box.size
	if caption.length()>4: button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_override("font",FONT);button.add_theme_font_size_override("font_size",17 if not close else 22)
	button.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	for state in ["normal","hover","pressed","focus","disabled"]:
		button.add_theme_color_override("font_"+state+"_color",Color("#fff8dc") if primary else Color("#454d43"))
		var style=StyleBoxFlat.new();style.set_corner_radius_all(4)
		style.bg_color=Color("#385b5a") if primary else Color("#f6edce")
		if state in ["hover","focus"]:style.bg_color=style.bg_color.lightened(.08)
		if state=="pressed":style.bg_color=style.bg_color.darkened(.08)
		if close:style.bg_color=Color.TRANSPARENT if state=="normal" else Color("#eee1b9")
		else:style.set_border_width_all(1);style.border_color=Color("#547571") if primary else Color("#b4a27a")
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_color",Color("#fff8dc") if primary else Color("#454d43"))
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND;button.set_meta("cursor_kind","select")
	button.pressed.connect(action);panel.add_child(button);return button

func _process(_delta: float) -> void:
	if expanded_bounds==host.content_bounds:return
	expanded_bounds=host.content_bounds
	var shield=get_child(0) as Control;shield.position=expanded_bounds.position;shield.size=expanded_bounds.size
