extends ScrollContainer
var host: Control
var modal=false
var finger=-1
var start=Vector2.ZERO
var last=Vector2.ZERO
var initial_scroll=0.0
var dragging=false
var velocity=0.0
var last_time=0
var held_slider: HSlider
var editing_slider=false
var slider_initial=0.0
var mouse_slider: HSlider

func _ready() -> void:
	# Handle native touch in viewport coordinates, then convert through the actual
	# scaled canvas. The engine's emulated mouse alone cannot scroll these rows.
	scroll_deadzone=100000
	horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if not modal and is_instance_valid(host.display_settings) and is_instance_valid(host.display_settings.dropdown): return
	if event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			var local=get_global_transform_with_canvas().affine_inverse()*event.position
			if Rect2(Vector2.ZERO,size).has_point(local): mouse_slider=find_slider(self,event.position)
			if is_instance_valid(mouse_slider):
				velocity=0; mouse_slider.grab_focus(); set_slider_value(mouse_slider,event.position); get_viewport().set_input_as_handled()
		elif is_instance_valid(mouse_slider):
			set_slider_value(mouse_slider,event.position); mouse_slider=null; get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and event.device!=-1 and is_instance_valid(mouse_slider):
		set_slider_value(mouse_slider,event.position); get_viewport().set_input_as_handled(); return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device==-1 and is_instance_valid(held_slider) and finger>=0:
		get_viewport().set_input_as_handled(); return
	if event is InputEventScreenTouch:
		var point=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed and finger<0 and Rect2(Vector2.ZERO,size).has_point(point):
			finger=event.index; start=point; last=point; initial_scroll=scroll_vertical
			dragging=false; velocity=0; last_time=Time.get_ticks_msec()
			held_slider=find_slider(self,event.position); editing_slider=false
			# Defer a slider's touch until its direction is known. Vertical swipes
			# must not jump the volume on the initial press.
			if is_instance_valid(held_slider):
				slider_initial=held_slider.value; held_slider.editable=false
				get_viewport().set_input_as_handled()
		elif not event.pressed and event.index==finger:
			if is_instance_valid(held_slider):
				if not dragging and not event.canceled: move_slider(event.position)
				held_slider.set_deferred("editable",true)
				get_viewport().set_input_as_handled()
			if event.canceled:
				velocity=0; host.cancel_held_buttons(self)
			if dragging:
				host.cancel_held_buttons(self); get_viewport().set_input_as_handled(); scroll_ended.emit()
			finger=-1; dragging=false; held_slider=null; editing_slider=false
	elif event is InputEventScreenDrag and event.index==finger:
		var point=get_global_transform_with_canvas().affine_inverse()*event.position
		var displacement=point-start
		if is_instance_valid(held_slider) and not dragging:
			if editing_slider or (absf(displacement.x)>12 and absf(displacement.x)>absf(displacement.y)*1.15):
				editing_slider=true; move_slider(event.position); get_viewport().set_input_as_handled(); return
			if absf(displacement.y)<=12:
				get_viewport().set_input_as_handled(); return
		if not dragging and absf(displacement.y)>12:
			if is_instance_valid(held_slider): held_slider.value=slider_initial
			dragging=true; host.cancel_held_buttons(self); scroll_started.emit()
		if dragging:
			var now=Time.get_ticks_msec()
			velocity=lerpf(velocity,(last.y-point.y)/maxf(.008,(now-last_time)/1000.0),.5)
			scroll_vertical=roundi(initial_scroll+start.y-point.y)
			get_viewport().set_input_as_handled()
		last=point; last_time=Time.get_ticks_msec()

func find_slider(node: Node, point: Vector2) -> HSlider:
	for child in node.get_children():
		if child is HSlider and child.is_visible_in_tree():
			var local=child.get_global_transform_with_canvas().affine_inverse()*point
			if Rect2(Vector2.ZERO,child.size).has_point(local): return child
		var found=find_slider(child,point)
		if found: return found
	return null

func move_slider(point: Vector2) -> void:
	set_slider_value(held_slider,point)

func set_slider_value(slider: HSlider,point: Vector2) -> void:
	var local=slider.get_global_transform_with_canvas().affine_inverse()*point
	var ratio=clampf((local.x-8)/maxf(1,slider.size.x-16),0,1)
	slider.value=slider.min_value+ratio*(slider.max_value-slider.min_value)

func _process(delta: float) -> void:
	if finger>=0 or absf(velocity)<10: return
	var before=scroll_vertical
	scroll_vertical+=roundi(velocity*delta)
	velocity*=exp(-delta*10)
	if scroll_vertical==before: velocity=0

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		if is_instance_valid(held_slider): held_slider.editable=true
		finger=-1; dragging=false; velocity=0; held_slider=null; editing_slider=false; mouse_slider=null
