extends TextureRect
var busy: bool=false
var tween: Tween
var slide_target: Control
var slide_base=Vector2.ZERO

func cancel() -> void:
	if tween and tween.is_valid(): tween.kill()
	if is_instance_valid(slide_target): slide_target.position=slide_base
	slide_target=null; visible=false; busy=false; texture=null; mouse_filter=Control.MOUSE_FILTER_IGNORE

func slide(incoming: Control, backward: bool, reduced: bool) -> void:
	# Mobile scene changes never read pixels back from a potentially lost GL surface.
	cancel()
	if reduced: return
	slide_target=incoming; slide_base=incoming.position
	incoming.position=slide_base+Vector2(-18 if backward else 18,0)
	busy=true
	tween=create_tween()
	tween.tween_property(incoming,"position",slide_base,.24).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): slide_target=null; busy=false)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var shader=ShaderMaterial.new()
	shader.shader=preload("res://shaders/scene_carry.gdshader")
	material=shader
	visible=false

func carry(frame: ImageTexture, origin: Vector2, room_change: bool, reduced: bool, kind_override: int=-1) -> void:
	cancel()
	if reduced:
		visible=false; busy=false; texture=null; mouse_filter=Control.MOUSE_FILTER_IGNORE
		return
	texture=frame
	material.set_shader_parameter("progress",0.0)
	material.set_shader_parameter("origin",origin/get_viewport_rect().size)
	material.set_shader_parameter("viewport_aspect",get_viewport_rect().size.x/maxf(1,get_viewport_rect().size.y))
	material.set_shader_parameter("transition_kind",kind_override if kind_override>=0 else 1 if room_change else 0)
	material.set_shader_parameter("reduced",reduced)
	visible=true; busy=true; mouse_filter=Control.MOUSE_FILTER_STOP
	tween=create_tween()
	tween.tween_method(func(value): material.set_shader_parameter("progress",value),0.0,1.0,.34 if kind_override==3 else .22 if kind_override==4 else .28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): visible=false; busy=false; texture=null; mouse_filter=Control.MOUSE_FILTER_IGNORE)

func _gui_input(_event: InputEvent) -> void:
	accept_event()
