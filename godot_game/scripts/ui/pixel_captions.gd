extends Control
# Native Labels shape object text once, outside the scaled scene viewport.
const Design=preload("res://scripts/ui/chapter_design.gd")
var source: Control
var pool: Array[Label]=[]
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
func _process(_delta: float) -> void:
	var entries: Array=source.pixel_captions
	while pool.size()<entries.size():
		var item=preload("res://scripts/ui/story_label.gd").new(); item.mouse_filter=Control.MOUSE_FILTER_IGNORE
		item.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		item.add_theme_font_override("font",Design.FONT)
		item.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
		item.add_theme_constant_override("outline_size",0)
		item.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		add_child(item); pool.append(item)
	for i in range(pool.size()):
		var item=pool[i]; item.visible=i<entries.size()
		if not item.visible: continue
		var entry=entries[i]
		# Modulate the entire rich caption, including emphasized runs and shadows.
		item.modulate.a=float(entry.get("opacity",1.0))
		item.position=entry.at-Vector2(0,Design.FONT.get_ascent(entry.font_size))
		item.text=entry.value
		item.configure("body" if entry.value.length()>12 else "meta",source.chapter.view)
		item.add_theme_font_size_override("font_size",entry.font_size)
		item.add_theme_color_override("font_color",entry.color)
		item.ink=entry.color
		var rendered=Localization.tr_text(entry.value)
		var natural_width=Design.FONT.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,entry.font_size).x+8
		var box_width=float(entry.get("width",-1.0))
		var box_height=float(entry.get("height",entry.font_size*1.5))
		if box_height<=0: box_height=entry.font_size*1.5
		item.measured_wrap=box_width>0
		item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if box_width>0 else TextServer.AUTOWRAP_OFF
		item.size=Vector2(box_width if box_width>0 else natural_width,box_height)
		item.clip_text=box_width>0
