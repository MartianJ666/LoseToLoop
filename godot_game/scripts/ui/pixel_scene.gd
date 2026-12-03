extends Control
# All scenery is drawn onto an actual 640x360 canvas, then enlarged nearest-neighbor.
# Hit targets and readable interface text remain in the parent scene coordinates.
var source: Control
var host: Control
var viewport: SubViewport
var holder: Control
var picture: TextureRect
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if not is_instance_valid(source):
		set_process(false)
		return
	viewport=SubViewport.new(); viewport.disable_3d=true
	viewport.transparent_bg=true; viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	viewport.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(viewport)
	holder=Control.new(); holder.scale=Vector2.ONE*.5; viewport.add_child(holder)
	holder.add_child(source)
	picture=TextureRect.new(); picture.texture=viewport.get_texture()
	picture.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(picture); _process(0)
	if "pixel_captions" in source:
		var captions=preload("res://scripts/ui/pixel_captions.gd").new(); captions.source=source; add_child(captions)
func _process(_delta: float) -> void:
	if not is_instance_valid(host):
		set_process(false)
		return
	var area: Rect2=host.content_bounds
	viewport.size=Vector2i(ceili(area.size.x/2),ceili(area.size.y/2))
	holder.position=-area.position/2
	picture.position=area.position; picture.size=Vector2(viewport.size)*2
