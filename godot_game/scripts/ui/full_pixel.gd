extends CanvasLayer
var surface: ColorRect
var screen_copy: BackBufferCopy
var pixel_scale: int=2
func _ready() -> void:
	layer=200
	screen_copy=BackBufferCopy.new(); screen_copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(screen_copy)
	surface=ColorRect.new(); surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var effect=ShaderMaterial.new(); effect.shader=preload("res://shaders/full_pixel.gdshader")
	surface.material=effect; add_child(surface)
	_process(0)
func _process(_delta: float) -> void:
	var output=get_viewport().get_visible_rect().size
	pixel_scale=maxi(1,roundi(output.y/360.0))
	surface.size=output
	surface.material.set_shader_parameter("output_size",output)
	surface.material.set_shader_parameter("pixel_scale",float(pixel_scale))
