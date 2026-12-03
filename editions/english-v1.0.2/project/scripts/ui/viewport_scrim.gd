extends ColorRect
## A modal veil covers the full expanded scene, not only the 1280x720 design box.
var host: Control
func _ready() -> void: _process(0)
func _process(_delta: float) -> void:
	if not is_instance_valid(host) or not is_instance_valid(host.root): return
	var mapping=get_parent().get_global_transform_with_canvas().affine_inverse()*host.root.get_global_transform_with_canvas()
	var area=mapping*host.content_bounds
	position=area.position; size=area.size
