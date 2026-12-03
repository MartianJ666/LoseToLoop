extends Control
var chapter: RefCounted
var dragging=false
var start_speed: float=0
func _ready() -> void:
	position=Vector2(498,478); size=Vector2(252,56)
	focus_mode=Control.FOCUS_ALL
	mouse_default_cursor_shape=Control.CURSOR_HSIZE
	set_meta("cursor_kind","drag"); set_meta("cursor_caption","拖动转速拨杆，方向键每次调一格")
func _gui_input(event: InputEvent) -> void:
	if chapter.busy: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging=true; start_speed=chapter.model.speed; grab_focus(); move_lever(event.position)
		else:
			if not dragging: return
			finish_drag()
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		move_lever(event.position); accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		chapter.adjust_speed(chapter.model.speed+(5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -5))
		chapter.track_action("转速调整为 %d" % chapter.model.speed)
		chapter.model.save(); accept_event()
	elif event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT]:
		chapter.adjust_speed(chapter.model.speed+(5 if event.keycode==KEY_RIGHT else -5))
		chapter.track_action("转速调整为 %d" % chapter.model.speed)
		chapter.model.save(); accept_event()
func move_lever(p: Vector2) -> void:
	chapter.adjust_speed(clampf((p.x-10)/232.0,0,1)*100)
func finish_drag() -> void:
	dragging=false
	if not is_equal_approx(start_speed,chapter.model.speed): chapter.track_action("转速从 %d 调到 %d" % [start_speed,chapter.model.speed])
	chapter.model.save()
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and dragging:
		finish_drag()
func _draw() -> void:
	if has_focus(): draw_rect(Rect2(4,12,244,36),Color("#d3a367"),false,1)
