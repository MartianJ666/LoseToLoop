extends Control
var seconds: float=0
var playing: bool=false
var complete: bool=false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var amount=clampf(seconds/6.0,0,1)
	var width=(size.x-7*6)/8
	for i in range(8):
		var box=Rect2(i*(width+6),0,width,5)
		draw_rect(box,Color("#273c41"))
		var fill=clampf(amount*8-i,0,1)
		if fill>0: draw_rect(Rect2(box.position,Vector2(width*fill,5)),Color("#d5b57b") if complete else Color("#84babe"))
	var caption="已听完，可以记录片段" if complete else "听到最后再记录，这一段约 6 秒" if seconds<.05 else "试听 %d%%，暂停后可以接着听" % roundi(amount*100)
	caption=Localization.tr_text(caption)
	var color=Color("#dec38c") if complete else Color("#afc4c4")
	var font=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
	var font_size=20
	while font_size>13 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>size.x:
		font_size-=1
	draw_string(font,Vector2(0,30),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
