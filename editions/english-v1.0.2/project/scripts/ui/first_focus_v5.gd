extends Control
var chapter: RefCounted
var elapsed: float=0
func _ready() -> void: mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(dt: float) -> void:
	elapsed+=dt; queue_redraw()
func _draw() -> void:
	if chapter.view!="room" or chapter.model.has("lifted") or chapter.busy: return
	var pulse=0.0 if chapter.host.preferences.reduced_motion else sin(elapsed*3.0)
	var r=Rect2(574,596,190,39).grow(2+pulse*2)
	var ink=Color("#f5cf87")
	for p in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
		var sx=1 if p.x<r.get_center().x else -1
		var sy=1 if p.y<r.get_center().y else -1
		draw_line(p,p+Vector2(sx*13,0),ink,2,false)
		draw_line(p,p+Vector2(0,sy*9),ink,2,false)
	var y=586+pulse*3
	draw_colored_polygon(PackedVector2Array([Vector2(662,y-5),Vector2(676,y-5),Vector2(669,y+2)]),ink)
