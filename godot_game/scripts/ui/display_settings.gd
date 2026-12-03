extends Control
const Choice=preload("res://scripts/ui/settings_choice.gd")
const Row=preload("res://scripts/ui/settings_row.gd")
const Selector=preload("res://scripts/ui/settings_selector.gd")
var rows: Array[Control]=[]
var host: Control
var dropdown: Control
var trigger: Button
var popup_scroll: ScrollContainer
var resolution_button: Button
var quality_button: Button
var aa_button: Button
var safe_slider: HSlider
var safe_value: Label
var mobile_override: bool=false
var actual_label: Label

func mobile() -> bool:
	return OS.has_feature("mobile") or mobile_override

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_PASS
	build()

func capsule(parent: Control, caption: String, box: Rect2, kind: String="dropdown", selected: bool=false) -> Button:
	var b=Choice.new(); b.text=caption; b.position=box.position; b.size=box.size; b.kind=kind; b.active=selected
	b.mouse_filter=Control.MOUSE_FILTER_PASS
	parent.add_child(b)
	return b

func row(caption: String, description: String="") -> Control:
	var panel=Row.new(); panel.caption=caption; panel.description=description
	panel.size=Vector2(1046,104 if not description.is_empty() else 86)
	add_child(panel); rows.append(panel); return panel

func choice(panel: Control, caption: String, kind: String="dropdown", role: String="fill", selected: bool=false) -> Button:
	var b=capsule(panel.slot,caption,Rect2(0,0,390,48),kind,selected)
	b.set_meta("setting_role",role); return b

func selector(panel: Control, choices: Array, current: Variant, action: Callable) -> Button:
	var button=Selector.new(); button.host=host; button.choices=choices; button.current_value=current; button.on_change=action
	button.set_meta("setting_role","fill")
	for entry in choices:
		if entry.value==current: button.text=str(entry.caption)
	panel.slot.add_child(button); return button

func build() -> void:
	if mobile():
		quality_button=choice(row("画质"),["低","中","高"][host.preferences.quality])
		quality_button.tooltip_text="选择画质"; quality_button.pressed.connect(open_quality)
		var safe_row=row("异形屏 UI 适配","0 无边框，数值越大，界面越远离两侧")
		var range_control=preload("res://scripts/ui/settings_range.gd").attach(host,safe_row,"异形屏 UI 适配",host.preferences.safe_margin,"")
		safe_slider=range_control.slider; safe_value=range_control.value
		safe_slider.value_changed.connect(func(value):
			host.preferences.safe_margin=int(value)
			host.preferences.save_settings(); host.fit())
		aa_button=selector(row("抗锯齿"),[{"caption":"像素硬边，文字平滑","value":0}],0,func(_value): pass)
		relayout(Rect2(0,0,1046,720))
		return
	var mode_row=row("显示模式")
	selector(mode_row,[{"caption":"全屏","value":true},{"caption":"窗口","value":false}],host.preferences.fullscreen,set_mode)
	var res=host.preferences.resolution_size
	resolution_button=choice(row("分辨率"),"%d×%d" % [res.x,res.y])
	resolution_button.tooltip_text="选择分辨率"
	resolution_button.pressed.connect(open_resolutions)
	aa_button=selector(row("抗锯齿"),[{"caption":"像素硬边，文字平滑","value":0}],0,func(_value): pass)
	aa_button.tooltip_text="场景保持清晰像素边缘，界面文字独立平滑渲染"
	actual_label=host.label(self,"",Vector2.ZERO,1000,14,Color("#9ca9a2"))
	relayout(Rect2(0,0,1046,720))
	refresh_dimensions()

func refresh_dimensions() -> void:
	if not is_instance_valid(actual_label): return
	if mobile(): return
	var rendered=host.get_viewport().get_texture().get_size()
	var output=host.get_window().size
	actual_label.text=Localization.tr_text("v%s，实际画面 %d×%d，%s %d×%d" % [host.VERSION,int(rendered.x),int(rendered.y),"屏幕输出" if mobile() or host.preferences.fullscreen else "窗口内容",output.x,output.y])

func _process(_delta: float) -> void:
	refresh_dimensions()

func relayout(bounds: Rect2) -> void:
	var y=0.0
	for panel in rows:
		panel.position=Vector2(0,y); panel.size.x=bounds.size.x; panel.arrange(); y+=panel.size.y+12
	if is_instance_valid(actual_label):
		actual_label.position=Vector2(24,y); actual_label.size=Vector2(bounds.size.x-48,38); y+=46
	custom_minimum_size=Vector2(0,y-12); size=Vector2(bounds.size.x,y-12)

func set_mode(value: bool) -> void:
	if mobile() or host.preferences.fullscreen==value: return
	host.preferences.fullscreen=value
	apply_display()

func apply_display() -> void:
	var offset=host.settings_page.scroll.scroll_vertical
	host.preferences.mobile_override=mobile_override
	host.preferences.apply(host.get_window()); host.preferences.save_settings(); host.fit(); host.show_settings(offset)

func close_dropdown(restore_focus: bool=true) -> bool:
	if not is_instance_valid(dropdown): return false
	dropdown.get_parent().remove_child(dropdown); dropdown.queue_free(); dropdown=null
	if is_instance_valid(trigger):
		trigger.opened=false
		if restore_focus: trigger.grab_focus()
	return true

func prepare_popup(button: Button, count: int) -> VBoxContainer:
	close_dropdown(); trigger=button; trigger.opened=true
	# GUI hit testing follows sibling order, so the popup must also be the last overlay child.
	dropdown=Control.new(); dropdown.z_index=20; dropdown.size=Vector2(1280,720); dropdown.mouse_filter=Control.MOUSE_FILTER_IGNORE; host.overlay.add_child(dropdown)
	var shield=Button.new(); shield.position=host.content_bounds.position; shield.size=host.content_bounds.size
	for key in ["normal","hover","pressed","focus"]: shield.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	shield.focus_mode=Control.FOCUS_NONE; shield.pressed.connect(close_dropdown); dropdown.add_child(shield)
	var button_rect=dropdown.get_global_transform_with_canvas().affine_inverse()*button.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,button.size)
	var panel=Panel.new(); panel.size=Vector2(button.size.x,mini(count,5)*50+8)
	panel.position=button_rect.position+Vector2(0,button.size.y+5)
	var bounds: Rect2=host.content_bounds.grow(-18)
	if panel.position.y+panel.size.y>bounds.end.y: panel.position.y=button_rect.position.y-panel.size.y-5
	panel.position.x=clampf(panel.position.x,bounds.position.x,bounds.end.x-panel.size.x)
	panel.position.y=clampf(panel.position.y,bounds.position.y,bounds.end.y-panel.size.y)
	var style=StyleBoxFlat.new(); style.bg_color=Color("#24312d"); style.set_corner_radius_all(8); style.shadow_color=Color(0,0,0,.42); style.shadow_size=14
	panel.add_theme_stylebox_override("panel",style); dropdown.add_child(panel)
	popup_scroll=preload("res://scripts/ui/settings_scroll.gd").new(); popup_scroll.host=host; popup_scroll.modal=true
	popup_scroll.position=Vector2(4,4); popup_scroll.size=panel.size-Vector2(8,8); popup_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(popup_scroll)
	var entries=VBoxContainer.new(); entries.size_flags_horizontal=Control.SIZE_EXPAND_FILL; entries.add_theme_constant_override("separation",0); popup_scroll.add_child(entries)
	return entries

func item(list: VBoxContainer, caption: String, selected: bool, action: Callable, caution: bool=false) -> Button:
	var b=capsule(list,caption,Rect2(0,0,376,50),"item",selected); b.custom_minimum_size=Vector2(100,50); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; b.caution=caution
	b.pressed.connect(action)
	if selected: popup_scroll.call_deferred("ensure_control_visible",b)
	return b

func open_resolutions() -> void:
	if trigger==resolution_button and is_instance_valid(dropdown): close_dropdown(); return
	var options=host.preferences.resolution_choices(host.get_window().current_screen)
	var list=prepare_popup(resolution_button,options.size())
	for res in options:
		item(list,"%d×%d" % [res.x,res.y],res==host.preferences.resolution_size,func():
			host.preferences.set_resolution(res); apply_display())

func open_quality() -> void:
	if trigger==quality_button and is_instance_valid(dropdown): close_dropdown(); return
	var list=prepare_popup(quality_button,3)
	for level in [2,1,0]:
		item(list,["低","中","高"][level],level==host.preferences.quality,func():
			host.preferences.quality=level; apply_display())

func open_antialiasing() -> void:
	if trigger==aa_button and is_instance_valid(dropdown): close_dropdown(); return
	var list=prepare_popup(aa_button,3)
	for level in [2,1,0]:
		item(list,["基础边缘平滑","FXAA 标准","FXAA 精细"][level],level==host.preferences.antialiasing,func():
			host.preferences.antialiasing=level; apply_display())

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(dropdown) and event.is_action_pressed("ui_cancel"):
		close_dropdown(); get_viewport().set_input_as_handled()
