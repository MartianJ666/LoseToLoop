extends RefCounted
# Original SVG paths are sampled above display resolution. A per-texture filter
# keeps icons smooth without changing the nearest-neighbour scene artwork.
static var cache: Dictionary={}

static func texture(symbol: String) -> Texture2D:
	if not cache.has(symbol):
		var source=load("res://assets/ui/icons/"+symbol+".svg") as Texture2D
		if source==null: return null
		var pixels=source.get_image()
		if pixels.is_compressed(): pixels.decompress()
		pixels.generate_mipmaps()
		var filtered=CanvasTexture.new()
		filtered.diffuse_texture=ImageTexture.create_from_image(pixels)
		filtered.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cache[symbol]=filtered
	return cache[symbol]

static func paint(canvas: CanvasItem, center: Vector2, symbol: String, ink: Color, side: float=32.0) -> void:
	var glyph=texture(symbol)
	if glyph: canvas.draw_texture_rect(glyph,Rect2(center-Vector2.ONE*side*.5,Vector2.ONE*side),false,ink)
