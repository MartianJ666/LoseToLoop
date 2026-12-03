extends SceneTree
func _initialize() -> void:
	root.size=Vector2i(1920,1080)
	root.content_scale_size=Vector2i(1920,1080)
	var image=TextureRect.new()
	image.texture=load("res://assets/art/native/room.png")
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.size=Vector2(1920,1080)
	root.add_child(image)
