extends RefCounted
## English wordmark stays vector-sharp; the approved record icon is unchanged.
const ICON=preload("res://assets/art/icon.png")
const FONT=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")

static func paint(canvas: CanvasItem, bounds: Rect2, opacity: float) -> void:
	var side=minf(bounds.size.y,bounds.size.x*.27)
	var center=bounds.get_center()
	var left=bounds.position.x
	canvas.draw_texture_rect(ICON,Rect2(left,center.y-side*.5,side,side),false,Color(1,1,1,opacity))
	var text_left=left+side+bounds.size.x*.045
	var width=bounds.end.x-text_left
	var px=64
	while px>20 and FONT.get_string_size("LOSE TO LOOP",HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	var baseline=center.y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5
	canvas.draw_string(FONT,Vector2(text_left,baseline),"LOSE TO LOOP",HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(1,1,1,opacity))
