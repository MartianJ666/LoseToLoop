extends Control
var chapter: RefCounted
var held: bool=false
var start=Vector2.ZERO
var return_tween: Tween
func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_PASS
	set_meta("cursor_kind","grab"); set_meta("cursor_caption","拉动绳结或纸边")
func target() -> Rect2:
	return [Rect2(575,315,143,85),Rect2(565,290,93,122),Rect2(270,224,685,72)][mini(chapter.model.parcel_step,2)]
func update_pull(p: Vector2) -> void:
	var d=p-start; var value=[d.x,d.y,-d.y][mini(chapter.model.parcel_step,2)]
	chapter.parcel_pull=clampf(value/110,0,1)
func _gui_input(event: InputEvent) -> void:
	if chapter.busy: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			held=target().grow(16).has_point(event.position); start=event.position
			if held:
				if return_tween and return_tween.is_running(): return_tween.kill()
				chapter.parcel_pull=0
				accept_event()
		elif held:
			held=false; update_pull(event.position)
			if chapter.parcel_pull>=.72:
				chapter.parcel_drag_finish=chapter.parcel_pull
				chapter.parcel_action()
			else:
				return_tween=create_tween()
				return_tween.tween_property(chapter,"parcel_pull",0.0,.2)
				chapter.speak("还差一点，可以继续拉，也可以用分步操作")
			accept_event()
	elif event is InputEventMouseMotion and held:
		update_pull(event.position); accept_event()
func _draw() -> void: pass

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		held=false
		if chapter and not chapter.busy: chapter.parcel_pull=0
