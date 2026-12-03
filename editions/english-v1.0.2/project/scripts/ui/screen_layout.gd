extends RefCounted
const DESIGN=Vector2(1280,720)

static func frame(screen: Vector2, safe: Rect2) -> Dictionary:
	var area=safe.intersection(Rect2(Vector2.ZERO,screen))
	if area.size.x<1 or area.size.y<1: area=Rect2(Vector2.ZERO,screen)
	var factor=minf(area.size.x/DESIGN.x,area.size.y/DESIGN.y)
	var origin=area.position+(area.size-DESIGN*factor)*.5
	return {"scale":factor,"origin":origin,"bounds":Rect2((area.position-origin)/factor,area.size/factor)}
