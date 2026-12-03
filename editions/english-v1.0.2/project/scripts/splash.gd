extends Control
signal finished
const LOGOS=[preload("res://assets/branding/quastars.png")]
const EnglishWordmark=preload("res://scripts/ui/english_wordmark.gd")
var elapsed: float=0.0
var completed: bool=false

func _ready() -> void:
	size=Vector2(1280,720)
	mouse_filter=Control.MOUSE_FILTER_STOP

func _process(delta: float) -> void:
	elapsed+=delta
	queue_redraw()
	if elapsed>=4.0 and not completed:
		completed=true; finished.emit()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
	if elapsed>=4.0: return
	var index=mini(1,int(elapsed/2.0))
	var t=fmod(elapsed,2.0)
	var opacity=smoothstep(0.0,.4,t)*(1.0-smoothstep(1.6,2.0,t))
	if index==1:
		EnglishWordmark.paint(self,Rect2(size.x*.15,size.y*.35,size.x*.7,size.y*.30),opacity)
		return
	var texture=LOGOS[index]
	var factor=minf(size.x*.7/texture.get_width(),size.y*.7/texture.get_height())
	var target=texture.get_size()*factor
	draw_texture_rect(texture,Rect2((size-target)*.5,target),false,Color(1,1,1,opacity))
