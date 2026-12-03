extends Node
## Passive diagnostics in the independent audit export. No puzzle state is changed.
var host: Control
var scan_clock=0.0
var last_pressed=""
var last_page=""

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		print("MOBILE_INPUT ",Time.get_ticks_msec()," ",event.as_text()," device=",event.device," pos=",event.position," down=",event.pressed)

func note(kind: String, button: BaseButton) -> void:
	print("MOBILE_BUTTON ",Time.get_ticks_msec()," ",kind," ",button.accessibility_name if not button.accessibility_name.is_empty() else button.text," page=",host.page)

func watch(node: Node) -> Array[String]:
	var pressed: Array[String]=[]
	if node is BaseButton:
		if not node.has_meta("audit_watch"):
			node.set_meta("audit_watch",true)
			node.button_down.connect(func(): note("down",node))
			node.button_up.connect(func(): note("up",node))
			node.pressed.connect(func(): note("activate",node))
		if node.is_pressed(): pressed.append(node.text if not node.text.is_empty() else str(node.get_meta("functional_caption",node.name)))
	for child in node.get_children(): pressed.append_array(watch(child))
	return pressed

func _process(delta: float) -> void:
	scan_clock+=delta
	if scan_clock<.25: return
	scan_clock=0
	var pressed=str(watch(host.root))
	if pressed!=last_pressed:
		last_pressed=pressed; print("MOBILE_HELD ",Time.get_ticks_msec()," ",pressed," mask=",Input.get_mouse_button_mask())
	if host.page!=last_page:
		last_page=host.page; print("MOBILE_PAGE ",Time.get_ticks_msec()," ",last_page)

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:
		print("MOBILE_LIFECYCLE ",Time.get_ticks_msec()," ",what)
