extends Control
const Design=preload("res://scripts/ui/chapter_design.gd")
var chapter: RefCounted
func _ready() -> void: mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_dt: float) -> void: queue_redraw()
func _draw() -> void:
	if chapter.view=="intro": return
	var bounds: Rect2=chapter.host.content_bounds
	draw_rect(Rect2(bounds.position.x,bounds.position.y,bounds.size.x,146-bounds.position.y),Design.INK)
	draw_rect(Rect2(bounds.position.x,637,bounds.size.x,bounds.end.y-637),Design.INK)
	draw_line(Vector2(70,638),Vector2(1210,638),Color(Design.RULE,.65),1,true)
	draw_arc(Vector2(86,89),15,.2,TAU-.55,48,Design.ACCENT,1.5,true)
	draw_circle(Vector2(86,89),3,Design.ACCENT)
	if chapter.view!="room": draw_line(Vector2(223,46),Vector2(223,121),Color(Design.RULE,.5),1,true)
	var reached=[true,chapter.model.has("parcel"),chapter.model.has("box"),chapter.model.has("shelf"),chapter.model.has("repaired"),chapter.model.has("joined"),chapter.model.has("filed")]
	for i in range(7): draw_circle(Vector2(448+i*13,117),2,Design.ACCENT if reached[i] else Design.RULE)
