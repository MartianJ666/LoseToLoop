extends Control
var menu: Control
const CENTER=Vector2(986,382)
func _process(_delta: float) -> void: queue_redraw()
func _draw() -> void:
	draw_circle(CENTER+Vector2(8,12),232,Color("#101322"))
	draw_circle(CENTER,228,Color("#455071"))
	draw_circle(CENTER,224,Color("#101322"))
	for radius in range(156,222,12):
		draw_circle(CENTER,radius,Color("#30344c"),false,4,false)
		draw_arc(CENTER,radius,-2.75+menu.angle,-2.15+menu.angle,48,Color("#23596c"),4,false)
	draw_circle(CENTER,148,Color("#173d4c"))
	draw_circle(CENTER,148,Color("#455071"),false,4,false)
	var y=315+menu.selection*68
	draw_line(Vector2(875,y),Vector2(891,y),Color("#fff0b0"),4,false)
	draw_line(Vector2(1081,y),Vector2(1097,y),Color("#fff0b0"),4,false)
	draw_circle(Vector2(986,515),4,Color("#f1c486"))
	var arm=Vector2(1214,181)
	var tip=Vector2(1164,278+menu.selection*50)
	draw_circle(arm,8,Color("#65769a"))
	draw_line(arm,Vector2(1200,251),Color("#cdd8dc"),8,false)
	draw_line(Vector2(1200,251),tip,Color("#cdd8dc"),8,false)
	draw_line(tip,tip+Vector2(-12,12),Color("#f1c486"),12,false)
