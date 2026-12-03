extends Control
var host: Control
var copy: BackBufferCopy
var surface: ColorRect
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	copy=BackBufferCopy.new(); copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT; add_child(copy)
	surface=ColorRect.new(); surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var effect=ShaderMaterial.new(); effect.shader=preload("res://shaders/scene_pixel.gdshader")
	surface.material=effect; add_child(surface)
	_process(0)
func _process(_delta: float) -> void:
	visible=false
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT if visible else BackBufferCopy.COPY_MODE_DISABLED
	surface.position=host.content_bounds.position; surface.size=host.content_bounds.size
	var output=host.get_viewport_rect().size
	surface.material.set_shader_parameter("grid_size",Vector2(360.0*output.x/maxf(1,output.y),360))
