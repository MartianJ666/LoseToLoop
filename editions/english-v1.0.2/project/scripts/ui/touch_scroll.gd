extends ScrollContainer
## Drag anywhere on the notebook, including its rich text. A drag is never a link click.
var finger=-1
var pending=false
var dragging=false
var start=Vector2.ZERO
var initial_scroll=0
var source=""

func _ready() -> void:
    mouse_filter=Control.MOUSE_FILTER_PASS
    horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
    scroll_deadzone=12

func _input(event: InputEvent) -> void:
    if not is_visible_in_tree(): return
    var touch=event is InputEventScreenTouch
    var mouse=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
    var motion=event is InputEventScreenDrag or event is InputEventMouseMotion
    if touch or mouse:
        var kind="touch" if touch else "mouse"
        var p=get_global_transform_with_canvas().affine_inverse()*event.position
        if event.pressed:
            if pending or not Rect2(Vector2.ZERO,size).has_point(p): return
            pending=true; dragging=false; start=p; initial_scroll=scroll_vertical; source=kind
            finger=event.index if touch else -1
        elif pending and kind==source and (not touch or event.index==finger):
            if dragging: get_viewport().set_input_as_handled()
            pending=false; dragging=false; finger=-1
    elif motion and pending:
        if (event is InputEventScreenDrag)!=(source=="touch"): return
        if event is InputEventScreenDrag and event.index!=finger: return
        var p=get_global_transform_with_canvas().affine_inverse()*event.position
        if not dragging and absf(p.y-start.y)<12: return
        dragging=true
        scroll_vertical=initial_scroll+roundi(start.y-p.y)
        get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
        pending=false; dragging=false; finger=-1; source=""
