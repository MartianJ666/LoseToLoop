extends Control
# One gesture works with desktop mouse and Android's touch-to-mouse emulation.
var chapter: RefCounted
var pressed_at=Vector2.ZERO
var held: bool=false
var item: int=-1

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_PASS

func _gui_input(event: InputEvent) -> void:
	if chapter.busy: accept_event(); return
	if chapter.view=="repair" and event is InputEventMouseMotion: chapter.drag_position=event.position
	if chapter.view=="repair" and not chapter.model.has("loosened"):
		if not chapter.cleaning: return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			held=event.pressed; pressed_at=event.position; chapter.drag_position=event.position
			chapter.dragging=held; accept_event()
		elif event is InputEventMouseMotion and held:
			chapter.drag_position=event.position
			chapter.scrape_glue(pressed_at,event.position); pressed_at=event.position; accept_event()
		return
	if chapter.view=="repair" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		chapter.cancel_piece(); accept_event(); return
	if chapter.view=="repair" and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var hit=chapter.piece_at(event.position)
		if hit>=0: chapter.selected_piece=hit
		if chapter.selected_piece>=0:
			chapter.perform("rotate",func():
				chapter.teach("rotate_piece")
				var piece=chapter.selected_piece
				chapter.model.rotate_piece(piece)
				chapter.track_action("第 %d 片已旋转 %d°" % [piece+1,int(chapter.model.rotations[piece])*60])
				chapter.show("repair"),.35)
		accept_event(); return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_at=event.position; held=true; chapter.held_from=event.position
			if chapter.view=="repair": item=chapter.begin_piece_drag(event.position)
			elif chapter.view=="shelf": item=chapter.book_at(event.position)
			chapter.held_piece=item; chapter.drag_position=event.position
			if chapter.view=="file": item=0 if Rect2(348,124,272,272).has_point(event.position) else -1
		else:
			if not held: return
			held=false; chapter.dragging=false; chapter.held_piece=-1
			chapter.gesture(pressed_at,event.position,item)
			item=-1; queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and held:
		if chapter.view in ["repair","file"] and item>=0:
			chapter.drag_position=event.position
			chapter.dragging=event.position.distance_to(pressed_at)>8
			queue_redraw()
		accept_event()

# Dragged material is drawn by rain_art on the same pixel canvas as its tray.

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		held=false; item=-1
		if chapter: chapter.dragging=false; chapter.held_piece=-1
