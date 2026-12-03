extends Control
var host: Control
var point=Vector2.ZERO
var follower=Vector2.ZERO
var pulse: float=1
var mode: String=""
var caption: String=""
var clock: float=0
var radius: float=5
var ui_scale: float=1
var touch_until_msec: int=0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	point=get_viewport().get_mouse_position(); follower=point
	if not OS.has_feature("mobile"): Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)

func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion: point=event.position
	if event is InputEventScreenTouch:
		touch_until_msec=Time.get_ticks_msec()+1800
		visible=false; Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	elif event is InputEventMouseMotion and event.device!=InputEvent.DEVICE_ID_EMULATION:
		touch_until_msec=0
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT: pulse=0

func _process(delta: float) -> void:
	if not is_instance_valid(host): return
	if host.get_meta("credits_active",false):
		visible=false; Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if host.get_meta("credits_skippable",false) else Input.MOUSE_MODE_HIDDEN); return
	if host.preferences.is_mobile():
		visible=false
		return
	clock+=delta; pulse=minf(1,pulse+delta*2.7)
	ui_scale=1.0
	visible=Time.get_ticks_msec()>=touch_until_msec and get_window().has_focus() and host.page!="splash" and host.preferences.custom_cursor and get_viewport_rect().has_point(point)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if visible else Input.MOUSE_MODE_VISIBLE)
	follower=point if host.preferences.reduced_motion else follower.lerp(point,1-exp(-delta*36))
	var hovered=get_viewport().gui_get_hovered_control()
	mode=""; caption=""
	if hovered:
		mode=hovered.get_meta("cursor_kind","")
		caption=hovered.get_meta("cursor_caption","")
		if not hovered.tooltip_text.is_empty() or ("hint_caption" in hovered and not hovered.hint_caption.is_empty()): caption=""
	if host.page=="mechanism" and is_instance_valid(host.puzzle_lab):
		var lab=host.puzzle_lab
		var local=lab.get_global_transform().affine_inverse()*point
		if lab.m.stage==2 and local.distance_to(Vector2(398,364))<203 and local.distance_to(Vector2(398,364))>49: mode="rotate"
		if lab.drag_machine or (lab.m.stage==4 and Rect2(lab.m.machine_pos-Vector2(74,41),Vector2(148,82)).has_point(local)): mode="grab"
		if lab.m.ringing: mode="record"
	radius=lerpf(radius,(13.0 if mode!="" else 5.0)*ui_scale,1-exp(-delta*16))
	queue_redraw()

func _draw() -> void:
	var mapping=host.root.scale if is_instance_valid(host) else Vector2.ONE
	draw_set_transform(Vector2.ZERO,0,mapping)
	var point= self.point/mapping
	var follower= self.follower/mapping
	var color=Color("#e3d0ab") if mode!="" else Color("#c3d1cc")
	draw_circle(point,2*ui_scale,color)
	if mode=="rotate":
		draw_arc(follower,radius,clock*.6,clock*.6+4.7,40,color,1.3,true)
	elif mode=="grab":
		for side in [-1,1]: draw_arc(follower,radius,side*PI/2-.65,side*PI/2+.65,16,color,1.5,true)
	elif mode=="record": draw_circle(follower,radius,Color("#ca886e"),false,1.5,true)
	elif mode=="inspect":
		draw_circle(point-Vector2(2,2),7,color,false,1.2,true)
		draw_line(point+Vector2(3,3),point+Vector2(10,10),color,1.5,true)
	elif mode=="take":
		draw_line(point+Vector2(-7,0),point+Vector2(7,0),color,1.5,true)
		draw_line(point+Vector2(0,-7),point+Vector2(0,7),color,1.5,true)
	else:
		draw_arc(follower,radius,-.35,4.95,40,Color(color,.75),1,true)
		draw_line(point+Vector2(-6,0)*ui_scale,point+Vector2(-3,0)*ui_scale,color,ui_scale,true)
		draw_line(point+Vector2(0,-6)*ui_scale,point+Vector2(0,-3)*ui_scale,color,ui_scale,true)
	if pulse<1: draw_circle(point,(7+pulse*12)*ui_scale,Color(color,(1-pulse)*.25),false,ui_scale,true)
	if caption!="":
		caption=Localization.tr_text(caption)
		var font=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
		var font_size=maxi(9,roundi(17*ui_scale))
		var bounds=get_viewport_rect().size/mapping
		var x=maxf(12*ui_scale,minf(point.x+24*ui_scale,bounds.x-font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x-20*ui_scale))
		var y=clampf(point.y+30*ui_scale,30*ui_scale,bounds.y-20*ui_scale)
		draw_string_outline(font,Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,maxi(1,roundi(4*ui_scale)),Color(.025,.05,.06,.85))
		hard_text(font,Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func hard_text(font: Font,at: Vector2,value: String,alignment: int=HORIZONTAL_ALIGNMENT_LEFT,width: float=-1,font_size: int=20,color: Color=Color.WHITE) -> void:
	draw_string(font,at+Vector2(1,2),value,alignment,width,font_size,Color(.015,.025,.03,color.a*.8))
	draw_string(font,at,value,alignment,width,font_size,color)
