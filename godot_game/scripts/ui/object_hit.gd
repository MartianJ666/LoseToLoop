extends Button
var outline=PackedVector2Array()
var visual_contours: Array=[]
var keyboard_focus: bool=false
var caption: String=""
var reveal: bool=false
var kind: String="inspect"
var amount: float=0
var simple_glass: bool=true
var discoverable: bool=false
var hint_caption: String=""
var marker_position=Vector2(-1,-1)
var hint_host: Control
var hint_time: float=0.0
var touch_until_msec: int=0
var focus_hint=false
var focus_started=0

func _ready() -> void:
	focus_started=Time.get_ticks_msec()
	for key in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(key,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color","font_hover_pressed_color","font_shadow_color","font_outline_color"]: add_theme_color_override(key,Color.TRANSPARENT)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	set_meta("cursor_kind",kind)
	set_meta("cursor_caption",caption)

func _has_point(point: Vector2) -> bool:
	if Geometry2D.is_point_in_polygon(point,outline): return true
	if Time.get_ticks_msec()>touch_until_msec: return false
	# An expanded touch target must not steal a tap inside another clue.
	# Photo details are close together, so exact silhouettes take precedence.
	var global_point=get_global_transform()*point
	for sibling in get_parent().get_children():
		if sibling==self or not sibling is Button or not "outline" in sibling or not sibling.visible: continue
		var other=sibling.get_global_transform().affine_inverse()*global_point
		if Geometry2D.is_point_in_polygon(other,sibling.outline): return false
	for i in range(outline.size()):
		var a=outline[i]; var edge=outline[(i+1)%outline.size()]-a
		var along=clampf((point-a).dot(edge)/maxf(edge.length_squared(),.001),0,1)
		if point.distance_to(a+edge*along)<=18: return true
	return false

func _process(delta: float) -> void:
	if not is_instance_valid(hint_host) or not hint_host.preferences.reduced_motion: hint_time+=delta
	var mobile=is_instance_valid(hint_host) and hint_host.preferences.is_mobile()
	var active=is_pressed() or (not mobile and (is_hovered() or (has_focus() and keyboard_focus)))
	var target=1.0 if active else 0.0
	amount=lerpf(amount,target,1-exp(-delta*13))
	queue_redraw()

func _draw() -> void:
	if outline.size()<3 or disabled: return
	var focus_age=(Time.get_ticks_msec()-focus_started)/1000.0
	var focus_amount=(1.0-focus_age/3.0)*.65 if focus_hint and focus_age<3.0 else 0.0
	if amount>.005 or focus_amount>.005:
		for contour in visual_contours:
			if contour.size()<3: continue
			var line: PackedVector2Array=contour.duplicate();line.append(line[0])
			draw_polyline(line,Color(.96,.81,.52,maxf(focus_amount,amount*(.85 if is_pressed() else .60))),1.5,true)
	if discoverable and ((is_instance_valid(hint_host) and hint_host.preferences.interaction_hints) or amount>.005):
		var center=center_point()
		var glow=minf(1,.72+.15*sin(hint_time*2)+amount*.15)
		draw_circle(center,8,Color(.02,.06,.07,.88))
		draw_circle(center,6+amount+(1 if is_pressed() else 0),Color(.91,.80,.59,glow),false,2,true)
		draw_circle(center,2,Color("#f4dfac"))
		if not hint_caption.is_empty() and (amount>.25 or focus_amount>.15):
			var font=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
			var rendered=Localization.tr_text(hint_caption)
			var font_size=20
			while font_size>14 and font.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>336:
				font_size-=1
			var width=minf(336,font.get_string_size(rendered,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)
			var box=Rect2(center+Vector2(-width*.5-12,-47),Vector2(width+24,30))
			# Object hit regions are smaller than their scene. Keep the translated
			# bubble within the scene rather than clipping it to the object itself.
			var scene_size=get_parent().size if get_parent() is Control else Vector2(1280,720)
			box.position.x=clampf(box.position.x,12-position.x,maxf(12-position.x,scene_size.x-position.x-box.size.x-12))
			box.position.y=clampf(box.position.y,12-position.y,maxf(12-position.y,scene_size.y-position.y-box.size.y-12))
			var style=StyleBoxFlat.new(); style.bg_color=Color(.025,.07,.08,.94); style.set_corner_radius_all(2)
			draw_style_box(style,box)
			draw_string(font,box.position+Vector2(12,21),rendered,HORIZONTAL_ALIGNMENT_LEFT,width,font_size,Color("#f4dfac"))

func center_point() -> Vector2:
	if marker_position.x>=0 and marker_position.y>=0: return marker_position
	var center=Vector2.ZERO
	for point in outline: center+=point
	center/=maxi(1,outline.size())
	if Geometry2D.is_point_in_polygon(center,outline): return center
	# A concave object (e.g. a stool with an open gap) may have its mean outside it.
	var triangles=Geometry2D.triangulate_polygon(outline)
	var largest: float=-1
	for i in range(0,triangles.size(),3):
		var a=outline[triangles[i]]; var b=outline[triangles[i+1]]; var c=outline[triangles[i+2]]
		var area=absf((b-a).cross(c-a))
		if area>largest: largest=area; center=(a+b+c)/3.0
	return center

func hard_text(font: Font,at: Vector2,value: String,alignment: int=HORIZONTAL_ALIGNMENT_LEFT,width: float=-1,font_size: int=20,color: Color=Color.WHITE) -> void:
	draw_string(font,at,Localization.tr_text(value),alignment,width,font_size,color)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch: touch_until_msec=Time.get_ticks_msec()+1200; keyboard_focus=false
	elif event is InputEventKey or event is InputEventJoypadButton: keyboard_focus=true
	elif event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch: keyboard_focus=false
