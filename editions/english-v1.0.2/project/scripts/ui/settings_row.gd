extends Control
const D=preload("res://scripts/ui/chapter_design.gd")
var caption=""
var description=""
var slot: Control
var title: Label
var detail: Label

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_PASS
	title=preload("res://scripts/ui/story_label.gd").new()
	title.text=caption; title.configure("body","settings"); title.clip_text=true
	title.add_theme_font_size_override("font_size",22); title.add_theme_color_override("font_color",D.TEXT)
	title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(title)
	detail=preload("res://scripts/ui/story_label.gd").new()
	detail.text=description; detail.configure("meta","settings"); detail.clip_text=true
	detail.add_theme_font_size_override("font_size",14); detail.add_theme_color_override("font_color",D.MUTED)
	detail.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	detail.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(detail)
	slot=Control.new(); slot.mouse_filter=Control.MOUSE_FILTER_PASS; add_child(slot)
	resized.connect(arrange); arrange()

func arrange() -> void:
	if not is_instance_valid(slot): return
	var right_width=minf(430,size.x*.44)
	slot.position=Vector2(size.x-right_width-24,(size.y-48)*.5); slot.size=Vector2(right_width,48)
	title.position=Vector2(24,(size.y-38)*.5 if description.is_empty() else 13)
	title.size=Vector2(slot.position.x-48,38)
	detail.position=Vector2(24,53); detail.size=Vector2(slot.position.x-48,size.y-59); detail.visible=not description.is_empty()
	for child in slot.get_children():
		if not child is Control: continue
		match child.get_meta("setting_role",""):
			"fill": child.position=Vector2.ZERO; child.size=slot.size
			"switch": child.position=Vector2(slot.size.x-80,0); child.size=Vector2(80,48)
			"slider": child.position=Vector2(0,4); child.size=Vector2(slot.size.x-78,40)
			"value": child.position=Vector2(slot.size.x-64,4); child.size=Vector2(64,40)
			"left": child.position=Vector2.ZERO; child.size=Vector2((slot.size.x-8)*.5,48)
			"right": child.position=Vector2((slot.size.x+8)*.5,0); child.size=Vector2((slot.size.x-8)*.5,48)
	queue_redraw()

func _draw() -> void:
	var plate=StyleBoxFlat.new(); plate.bg_color=Color("#202a29"); plate.set_corner_radius_all(8)
	draw_style_box(plate,Rect2(Vector2.ZERO,size))
