extends Control
var host: Control
var scroll: ScrollContainer
var list: VBoxContainer

func _ready() -> void:
	name="SettingsPage"; mouse_filter=Control.MOUSE_FILTER_IGNORE
	scroll=preload("res://scripts/ui/settings_scroll.gd").new(); scroll.host=host; scroll.name="SettingsScroll"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus=true; add_child(scroll)
	var bar=scroll.get_v_scroll_bar(); bar.custom_minimum_size.x=6
	var rail=StyleBoxFlat.new(); rail.bg_color=Color("#222e2b"); bar.add_theme_stylebox_override("scroll",rail)
	for key in ["grabber","grabber_highlight","grabber_pressed"]:
		var grip=StyleBoxFlat.new(); grip.bg_color=Color("#aa9a78"); grip.set_corner_radius_all(3); bar.add_theme_stylebox_override(key,grip)
	list=VBoxContainer.new(); list.name="SettingsList"; list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",20); scroll.add_child(list)
	scroll.scroll_started.connect(func():
		if is_instance_valid(host.display_settings): host.display_settings.close_dropdown(false))

func relayout(bounds: Rect2) -> void:
	position=Vector2(bounds.position.x+108,bounds.position.y+146); size=Vector2(bounds.size.x-216,bounds.size.y-176)
	scroll.size=size
	var width=size.x-18
	for child in list.get_children():
		if child.has_method("relayout"): child.relayout(Rect2(0,0,width,720))
