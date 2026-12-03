extends Control
# Insert after scene artwork and before text/hit targets. UI glyphs are never filtered.
var host: Control
var copy: BackBufferCopy
var surface: ColorRect

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	copy=BackBufferCopy.new(); copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT; add_child(copy)
	surface=ColorRect.new(); surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader=ShaderMaterial.new(); shader.shader=preload("res://shaders/scene_fxaa.gdshader")
	surface.material=shader; add_child(surface)
	_process(0)

func _process(_delta: float) -> void:
	if not is_instance_valid(host): return
	# Mobile is authored as hard-edged pixel art with independently smoothed native
	# text. Some GLES3 drivers reject the screen-texture canvas program after the
	# engine adds its canvas uniforms, so keep that pass desktop-only.
	var level=0 if host.preferences.is_mobile() else host.preferences.antialiasing
	# Desktop exposes three FXAA levels. Mobile quality changes scene effects
	# density while keeping the authored hard pixel edges and smooth native text.
	visible=level>0
	copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT if visible else BackBufferCopy.COPY_MODE_DISABLED
	surface.position=host.content_bounds.position; surface.size=host.content_bounds.size
	surface.material.set_shader_parameter("quality",float(level))
