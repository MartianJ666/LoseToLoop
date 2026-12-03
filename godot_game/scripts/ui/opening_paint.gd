extends "res://scripts/rain_art.gd"
# The opening and playable counter share the same geometry and pixel artwork.
# Moving the camera is not a change to the object's on-screen hit area in gameplay.
var beat: int=0
var shot_time: float=0
var handoff: float=0

func _process(_delta: float) -> void:
	time=shot_time
	queue_redraw()

func _draw() -> void:
	if chapter==null: return
	pixel_captions.clear(); caption_transform=Transform2D.IDENTITY
	room()
	# A tiny mark on the label decelerates to rest; the record never moves off its spindle.
	var t=minf(shot_time,4.5)
	var angle=2.6*(t-t*t/9.0) if beat==1 else 0.0
	if beat==1:
		draw_circle(Vector2(301+cos(angle)*23,486+sin(angle)*6),1.8,Color("#685332"))
		draw_line(Vector2(293+cos(angle)*11,484+sin(angle)*3),Vector2(301+cos(angle)*11,484+sin(angle)*3),Color("#967c48"),1.5,false)
	# One lighting grade, with the lamp remaining warm and the window remaining cold.
	draw_rect(chapter.host.content_bounds.grow(1600),Color("#07101a",.16*(1-handoff) if beat==4 else .23))
