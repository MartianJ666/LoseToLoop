extends Control
var host: Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var tint=Color("#142127")
	if host.page in ["splash","rain_intro"]: draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK); return
	if host.page=="mechanism" and is_instance_valid(host.puzzle_lab):
		tint=[Color("#262922"),Color("#16292c"),Color("#162a31"),Color("#302b25"),Color("#14252b"),Color("#1a282c")][host.puzzle_lab.m.stage]
	elif host.location=="archive": tint=Color("#1b2625")
	draw_rect(Rect2(Vector2.ZERO,size),tint)
	for y in range(0,int(size.y),38): draw_line(Vector2(0,y),Vector2(size.x,y),Color(.55,.64,.61,.025),1,true)
	var center=size*Vector2(.77,.47)
	for ring in range(140,950,34): draw_arc(center,ring,-2.8,.8,90,Color(.6,.72,.67,.027),1,true)
