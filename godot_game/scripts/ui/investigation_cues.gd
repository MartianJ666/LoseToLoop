extends Control
var chapter: RefCounted
func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(_delta: float) -> void:
	visible=chapter.host.preferences.interaction_hints
	queue_redraw()
func marker(p: Vector2,caption: String) -> void:
	var color=Color("#e4c48d")
	draw_circle(p,7,Color("#13282e")); draw_circle(p,6,color,false,2,false)
	draw_circle(p,2,color)
	if caption.is_empty(): return
	var font=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
	caption=Localization.tr_text(caption)
	var w=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var box=Rect2(p+Vector2(-w*.5-10,14),Vector2(w+20,29))
	box.position.x=clampf(box.position.x,12,maxf(12,size.x-box.size.x-12))
	var s=StyleBoxFlat.new(); s.bg_color=Color(.03,.08,.09,.92); s.set_corner_radius_all(2)
	draw_style_box(s,box); hard_text(font,box.position+Vector2(10,20),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,20,color)
func _draw() -> void:
	if chapter.busy: return
	match chapter.view:
		"box":
			if not chapter.model.has("box"): marker(Vector2(451,458),"")
		"shelf":
			if chapter.model.has("score") and not chapter.model.has("shelf"):
				for i in range(5): marker(Vector2(535+i*114,494),"")
		"repair":
			if chapter.model.has("loosened") and not chapter.model.has("repaired"):
				for i in range(6):
					if chapter.model.pieces.has(i): continue
					var angle=i*TAU/6-PI/2+PI/6+chapter.model.rotations[i]*TAU/3
					marker(chapter.tray_center(i)+Vector2.from_angle(angle)*51,"")

func hard_text(font: Font,at: Vector2,value: String,alignment: int=HORIZONTAL_ALIGNMENT_LEFT,width: float=-1,font_size: int=20,color: Color=Color.WHITE) -> void:
	draw_string(font,at,Localization.tr_text(value),alignment,width,font_size,color)
