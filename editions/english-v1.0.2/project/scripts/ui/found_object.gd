extends Control
var kind: String="core"
const IMAGE=preload("res://assets/art/memory.png")

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if kind=="photo":
		var r=Rect2(Vector2(8,6),size-Vector2(16,12))
		var interior=r.grow(-7)
		var fit=minf(interior.size.x/IMAGE.get_width(),interior.size.y/IMAGE.get_height())
		var image_size=IMAGE.get_size()*fit
		draw_rect(r,Color("#c8b896")); draw_texture_rect(IMAGE,Rect2(interior.get_center()-image_size*.5,image_size),false,Color("#cbbf9f"))
		return
	var center=size*Vector2(.36,.52)
	draw_rect(Rect2(10,8,size.x-20,size.y-16),Color("#1a2b2b"))
	for pair in [[Vector2.ZERO,33.0],[Vector2(51,-14),21.0],[Vector2(-33,26),15.0]]:
		var p: Vector2=center+pair[0]; var radius: float=pair[1]
		for i in range(16): draw_line(p+Vector2(radius-2,0).rotated(i*TAU/16),p+Vector2(radius+5,0).rotated(i*TAU/16),Color("#bda474"),4,true)
		draw_circle(p,radius,Color("#8c7955")); draw_circle(p,radius-5,Color("#28403b")); draw_circle(p,3,Color("#d3bc84"))
	draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),Vector2(size.x*.64,size.y*.55),Localization.tr_text("M，J"),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color("#d0ba8f"))
