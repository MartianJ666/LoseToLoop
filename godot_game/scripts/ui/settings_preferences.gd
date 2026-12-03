extends Control
const Row=preload("res://scripts/ui/settings_row.gd")
const Selector=preload("res://scripts/ui/settings_selector.gd")
var host: Control
var language_button: Button
var rows: Array[Control]=[]
var selectors: Dictionary={}
var volume_rows: Array[Dictionary]=[]
var volume_slider: HSlider
var music_slider: HSlider
var level_music_slider: HSlider
var level_sfx_slider: HSlider
var volume_value: Label
var music_value: Label
var level_music_value: Label
var level_sfx_value: Label
var save_timer: Timer
var settings_dirty=false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_PASS
	save_timer=Timer.new(); save_timer.one_shot=true; save_timer.wait_time=.25
	save_timer.timeout.connect(flush_settings); add_child(save_timer)
	language_button=add_option("语言",[{"caption":"中文","value":"zh"},{"caption":"English","value":"en"}],Localization.language,func(value):
		var offset=host.settings_page.scroll.scroll_vertical
		host.preferences.language=value; host.preferences.language_selected=true; host.preferences.save_settings()
		Localization.set_language(value); host.show_settings(offset))
	language_button.name="LanguageButton"
	add_volume("总音量",host.preferences.volume,func(value): host.preferences.volume=value; host.preferences.apply(host.get_window(),false))
	add_volume("叙事音乐",host.preferences.music_volume,func(value): host.preferences.music_volume=value)
	add_volume("关卡配乐",host.preferences.level_music_volume,func(value): host.preferences.level_music_volume=value)
	add_volume("关卡音效",host.preferences.level_sfx_volume,func(value): host.preferences.level_sfx_volume=value)
	volume_slider=volume_rows[0].slider; volume_value=volume_rows[0].value
	music_slider=volume_rows[1].slider; music_value=volume_rows[1].value
	level_music_slider=volume_rows[2].slider; level_music_value=volume_rows[2].value
	level_sfx_slider=volume_rows[3].slider; level_sfx_value=volume_rows[3].value
	if not host.preferences.is_mobile():
		add_switch("垂直同步",host.preferences.vsync,func(value): host.preferences.vsync=value; host.preferences.apply(host.get_window()))
	add_switch("全部静音",host.audio.muted,func(value):
		host.state.muted=value; host.audio.set_mute(value)
		if host.started: host.save_progress()
		else: host.state.save_game())
	add_switch("减少动态",host.preferences.reduced_motion,func(value): host.preferences.reduced_motion=value)
	if not host.preferences.is_mobile():
		add_switch("自定义指针",host.preferences.custom_cursor,func(value): host.preferences.custom_cursor=value)
	add_switch("可交互物件提示",host.preferences.interaction_hints,func(value): host.preferences.interaction_hints=value)
	relayout(Rect2(0,0,1046,720))

func add_volume(caption: String,value: float,action: Callable) -> void:
	var row=Row.new(); row.caption=caption; row.size=Vector2(1046,86); add_child(row); rows.append(row)
	var range_control=preload("res://scripts/ui/settings_range.gd").attach(host,row,caption,value*100)
	var slider: HSlider=range_control.slider
	var amount: Label=range_control.value
	slider.value_changed.connect(func(number):
		action.call(number/100.0)
		settings_dirty=true; save_timer.start())
	volume_rows.append({"row":row,"label":row.title,"slider":slider,"value":amount})

func flush_settings() -> void:
	if settings_dirty and is_instance_valid(host):
		settings_dirty=false; host.preferences.save_settings()

func _exit_tree() -> void:
	flush_settings()

func add_switch(caption: String,value: bool,action: Callable) -> void:
	add_option(caption,[{"caption":"开启" if Localization.language=="zh" else "On","value":true},{"caption":"关闭" if Localization.language=="zh" else "Off","value":false}],value,func(enabled):
		action.call(enabled); host.preferences.save_settings())

func add_option(caption: String,choices: Array,current: Variant,action: Callable) -> Button:
	var row=Row.new(); row.caption=caption; row.size=Vector2(1046,86); add_child(row); rows.append(row)
	var button=Selector.new(); button.host=host; button.choices=choices; button.current_value=current; button.on_change=action
	button.set_meta("setting_role","fill"); button.accessibility_name=caption
	for entry in choices:
		if entry.value==current: button.text=str(entry.caption)
	row.slot.add_child(button); selectors[caption]=button; return button

func relayout(bounds: Rect2) -> void:
	var y=0.0
	for row in rows:
		row.position=Vector2(0,y); row.size=Vector2(bounds.size.x,86); row.arrange(); y+=98
	custom_minimum_size=Vector2(0,y-12); size=Vector2(bounds.size.x,y-12)
