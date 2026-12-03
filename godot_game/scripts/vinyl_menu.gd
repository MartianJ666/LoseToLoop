extends Control
signal chosen(index: int)
const ITEMS=["开始游戏","继续游戏","游戏选项"]
const CENTER=Vector2(986,382)
var selection: int=0
var angle: float=0.0
var target_angle: float=0.0
var dragging: bool=false
var last_angle: float=0.0
var accumulated: float=0.0
var completed=false
var save_summary=""
var save_caption: Label
var can_continue: bool=false
var buttons: Array=[]
var confirmation: Control
var activation_point: Vector2=Vector2(986,315)

func _ready() -> void:
	size=Vector2(1280,720)
	var art=preload("res://scripts/ui/vinyl_pixel_art.gd").new(); art.menu=self
	var scene=preload("res://scripts/ui/pixel_scene.gd").new(); scene.source=art; scene.host=get_tree().current_scene
	add_child(scene)
	for i in range(3):
		var index=i
		var b=Button.new()
		b.text="回看故事" if i==1 and completed else ITEMS[i]; b.position=Vector2(856,287+i*68); b.size=Vector2(260,56)
		b.set_meta("cursor_kind","select")
		b.add_theme_font_size_override("font_size",20)
		for style in ["normal","hover","pressed","focus","disabled"]: b.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		b.disabled=i==1 and not can_continue
		b.mouse_entered.connect(func(): select(index))
		b.focus_entered.connect(func(): select(index))
		b.pressed.connect(func(): select(index); activate())
		add_child(b); buttons.append(b)
	if completed and not save_summary.is_empty():
		save_caption=Label.new(); save_caption.name="SaveSummary"
		save_caption.text=save_summary.replace("  /  ","\n")
		save_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		save_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		save_caption.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM
		save_caption.clip_text=true
		save_caption.add_theme_font_override("font",preload("res://scripts/ui/chapter_design.gd").BODY_FONT)
		save_caption.add_theme_font_size_override("font_size",14)
		save_caption.add_theme_color_override("font_color",Color("#778079"))
		save_caption.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(save_caption)
		layout_save_caption()
		var fade=save_caption.create_tween()
		fade.tween_interval(5.0)
		fade.tween_property(save_caption,"modulate:a",0.0,.4)
		fade.tween_callback(save_caption.hide)

	update_colors()

func layout_save_caption() -> void:
	if not is_instance_valid(save_caption): return
	var bounds: Rect2=get_tree().current_scene.content_bounds
	save_caption.size=Vector2(minf(620,bounds.size.x-48),46)
	save_caption.position=bounds.end-save_caption.size-Vector2(24,18)

func select(index: int) -> void:
	if index==selection: return
	selection=posmod(index,3); target_angle+=.28
	update_colors()

func update_colors() -> void:
	for i in range(buttons.size()):
		for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
			buttons[i].add_theme_color_override(key,Color("#ead1a0") if selection==i else Color("#a6b4b4"))
	queue_redraw()

func activate() -> void:
	if is_instance_valid(confirmation):return
	if selection==1 and not can_continue: return
	chosen.emit(selection)

func _process(delta: float) -> void:
	layout_save_caption()
	angle=lerpf(angle,target_angle,1-exp(-delta*9))
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if is_instance_valid(confirmation):return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: select(selection+1); accept_event()
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: select(selection-1); accept_event()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			var radius=event.position.distance_to(CENTER)
			if radius>150 and radius<230:
				dragging=true; last_angle=(event.position-CENTER).angle(); accumulated=0; accept_event()
			elif radius<150:
				activation_point=event.position; accept_event(); activate()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_instance_valid(confirmation): return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		activation_point=get_global_transform().affine_inverse()*event.position
	elif event is InputEventScreenTouch and event.pressed:
		activation_point=get_global_transform().affine_inverse()*event.position
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT: dragging=false
	if event is InputEventMouseMotion and dragging:
		var point=get_global_transform().affine_inverse()*event.position
		var next=(point-CENTER).angle()
		var change=wrapf(next-last_angle,-PI,PI)
		accumulated+=change; target_angle+=change; last_angle=next
		if absf(accumulated)>.45:
			select(selection+1 if accumulated>0 else selection-1); accumulated=0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_DOWN,KEY_RIGHT]: select(selection+1); get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_UP,KEY_LEFT]: select(selection-1); get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER,KEY_SPACE]:
			activation_point=buttons[selection].position+buttons[selection].size*.5
			get_viewport().set_input_as_handled(); activate()


func open_confirmation(host: Control) -> void:
	if is_instance_valid(confirmation):return
	dragging=false
	for button in buttons:
		button.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.focus_mode=Control.FOCUS_NONE
	confirmation=preload("res://scripts/ui/restart_balloon_v10.gd").new();confirmation.host=host
	confirmation.save_summary="已通关" if completed else save_summary.get_slice("  /  ",0)
	confirmation.anchor_point=activation_point
	confirmation.cancelled.connect(close_confirmation)
	confirmation.confirmed.connect(func():
		close_confirmation();host.dispatch(host.new_game))
	add_child(confirmation)

func close_confirmation() -> bool:
	if not is_instance_valid(confirmation):return false
	remove_child(confirmation);confirmation.queue_free();confirmation=null
	for button in buttons:
		button.mouse_filter=Control.MOUSE_FILTER_STOP;button.focus_mode=Control.FOCUS_ALL
	buttons[0].grab_focus();return true
