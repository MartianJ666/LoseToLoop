extends SceneTree

const RewindControls=preload("res://scripts/ui/rewind_controls.gd")
var checks=0
var failures=0

class AuditPreferences extends RefCounted:
	var rewind_anchor=Vector2(-1,-1)
	var rewind_words_seen=true
	var rewind_learned=true
	var reduced_motion=true
	func save_settings() -> void: pass

class AuditHost extends Control:
	var content_bounds=Rect2(0,0,1280,720)
	var preferences=AuditPreferences.new()

class AuditChapter extends RefCounted:
	var host: Control
	var rewind_words=false
	var rewind_expanded=false
	var controls_teaching=false

func _initialize() -> void: call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)

func contact(control: Control, pressed: bool, canceled: bool=false, index: int=0) -> void:
	var event=InputEventScreenTouch.new()
	event.position=control.get_global_transform_with_canvas()*(control.capsule.position+Vector2(24,24))
	event.index=index; event.pressed=pressed; event.canceled=canceled
	control.ball_pointer(event)

func run() -> void:
	var host=AuditHost.new(); root.add_child(host)
	var chapter=AuditChapter.new(); chapter.host=host
	var control=RewindControls.new(); control.chapter=chapter; host.add_child(control); control.set_process(false)
	contact(control,true); contact(control,false,true)
	check(not chapter.rewind_expanded,"Canceled closed-ball touch must not expand controls")
	check(not control.pointer_down and not control.dragging_ball,"Canceled touch releases ball capture")
	control.set_expanded(true,false)
	contact(control,true); contact(control,false,true)
	check(chapter.rewind_expanded,"Canceled expanded-ball touch must not collapse controls")
	control.set_expanded(false,false)
	contact(control,true); contact(control,false)
	check(chapter.rewind_expanded,"An ordinary tap still expands controls")
	contact(control,true); contact(control,false)
	check(not chapter.rewind_expanded,"An ordinary tap still collapses controls")
	contact(control,true); contact(control,false,true,1)
	check(control.pointer_down,"Another finger cannot cancel the active ball touch")
	contact(control,false,true)
	for notification_id in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT,Node.NOTIFICATION_APPLICATION_PAUSED]:
		contact(control,true); control.notification(notification_id)
		check(not control.pointer_down and not chapter.rewind_expanded,"Background notification cancels the ball without toggling")
		contact(control,false)
		check(not chapter.rewind_expanded,"A stale release after backgrounding cannot toggle controls")
	contact(control,true); control.start_ball_drag(); contact(control,false,true)
	check(not control.pointer_down and not control.dragging_ball,"Canceled long-press drag releases capture")
	check(not chapter.rewind_expanded,"Canceled long-press drag leaves controls collapsed")
	var layout=preload("res://scripts/ui/screen_layout.gd")
	for dimensions in [Vector2(1280,720),Vector2(2712,1220),Vector2(2048,1536)]:
		var safe=Rect2(Vector2(40,10),dimensions-Vector2(80,20))
		var frame=layout.frame(dimensions,safe)
		check(safe.grow(.01).encloses(Rect2(frame.origin,layout.DESIGN*frame.scale)),"Safe frame preserves gameplay within cutouts")
	control.free(); host.free(); chapter.host=null
	await process_frame
	print("AUDIT_GROUP4_V101 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
