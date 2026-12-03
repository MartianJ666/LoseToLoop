extends Control
var host: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	z_index=120

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(host) or not host.preferences.is_mobile(): return
	var area: Rect2=host.safe_viewport_rect
	draw_rect(Rect2(0,0,maxf(0,area.position.x),size.y),Color.BLACK)
	draw_rect(Rect2(area.end.x,0,maxf(0,size.x-area.end.x),size.y),Color.BLACK)
