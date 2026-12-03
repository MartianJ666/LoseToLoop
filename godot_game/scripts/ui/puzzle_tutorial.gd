extends Control
const Lessons=preload("res://scripts/ui/puzzle_lessons.gd")
const Design=preload("res://scripts/ui/chapter_design.gd")
const Copy=preload("res://scripts/ui/chapter_copy.gd")
const Icon=preload("res://scripts/ui/puzzle_guide_icon.gd")
var chapter: RefCounted
var lesson: String=""
var current: Dictionary={}
var holes: Array=[]
var active: bool=false
var dragging: bool=false
var age: float=0
var panel: Control
var heading: Label
var copy: Label
var aside: Label
var close: Button
var help: Button
var words: bool=false
var card_box=Rect2(854,190,348,230)
var last_index: int=-1
var review_index: int=-1
var previous_step: Button
var next_step: Button
var panel_tween: Tween

func _ready() -> void:
	size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	lesson=Lessons.key(chapter)
	Lessons.reconcile(chapter,lesson)
	panel=Control.new(); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(panel)
	heading=label(24,Design.TEXT); heading.position=Vector2(22,49)
	copy=label(21,Design.TEXT); copy.position=Vector2(22,88)
	aside=label(17,Design.MUTED)
	previous_step=review_button("上一步",-1)
	next_step=review_button("下一步",1)
	help=Icon.new(); help.position=Vector2(784,48); help.size=Vector2(52,48)
	help.present("重看操作引导","manual",false); help.pressed.connect(replay); add_child(help)
	close=Icon.new(); close.present("跳过引导","skip",false); close.pressed.connect(dismiss); add_child(close)
	words=not chapter.model.tutorials.has("_words") and int(chapter.model.tutorials.get(lesson,0))==0
	refresh()
	if active and words: chapter.model.tutorials["_words"]=1; chapter.model.save()

func review_button(value: String, direction: int) -> Button:
	var b=Button.new(); b.text=value; b.flat=true
	preload("res://scripts/ui/button_skin.gd").apply(b)
	b.add_theme_font_override("font",Design.FONT); b.add_theme_font_size_override("font_size",17)
	b.add_theme_color_override("font_color",Design.TEXT)
	b.pressed.connect(func():
		var latest=mini(int(chapter.model.tutorials.get(lesson,0)),Lessons.lessons(lesson,chapter).size()-1)
		var index=latest if review_index<0 else review_index
		review_index=clampi(index+direction,0,latest)
		if review_index==latest: review_index=-1
		refresh())
	panel.add_child(b); return b

func label(font_size: int, ink: Color) -> Label:
	var item=preload("res://scripts/ui/story_label.gd").new(); item.mouse_filter=Control.MOUSE_FILTER_IGNORE
	item.add_theme_font_override("font",Design.FONT); item.add_theme_font_size_override("font_size",font_size)
	item.add_theme_color_override("font_color",ink); item.add_theme_constant_override("line_spacing",6)
	item.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	item.configure("title" if font_size>=24 else "body" if font_size>=20 else "meta",chapter.view)
	panel.add_child(item); return item

func refresh() -> void:
	if not is_inside_tree() or not chapter.host.page.begins_with("rain_"): return
	if chapter.controls_teaching:
		active=false; panel.hide(); close.hide(); help.hide(); holes=[]
		if is_instance_valid(chapter.guide_card): chapter.guide_card.hide()
		queue_redraw(); return
	var steps=Lessons.lessons(lesson,chapter)
	var index=int(chapter.model.tutorials.get(lesson,0))
	var latest=mini(index,steps.size()-1)
	if review_index>=0: index=mini(review_index,latest)
	active=index<steps.size() and Lessons.key(chapter)==lesson
	panel.visible=active; close.visible=active; help.visible=not lesson.is_empty()
	if is_instance_valid(chapter.guide_card): chapter.guide_card.visible=not active
	if not active:
		current={}; holes=[]; queue_redraw(); return
	current=steps[index].duplicate(); holes=current.boxes.duplicate()
	# A previous instruction is read-only. Its object may already be removed.
	if review_index>=0: holes=[]
	if lesson=="tag":
		# Derive the action name as well as its rectangle from the current button.
		for control in chapter.host.overlay.get_children():
			if control is Button and control.get_meta("tutorial_target","")=="tag_flip":
				current.copy=current.copy.replace("“翻面”","“"+control.text+"”").replace("，","，\n")
	if lesson=="clean" and index==1 and not chapter.cleaning:
		current.copy="工具已放回右侧，先点击拿起，再沿接缝来回划动刮除旧胶"
		holes.append(Rect2(816,413,205,117))
	# Keep the instruction slip clear of the active puzzle areas.
	card_box.size=Vector2(348,230)
	if lesson=="assemble":
		card_box.size.x=220
		current.aside=["只需要把四条纹路接成一圈","方向不合时，碎片会留在手里","试转会标出没接上的缝，点碎片可拿回重排"][index]
		current.copy=["点托盘拿起一片，先看它的外形朝向","点旋转按钮，让外形贴合底盘上的空位","点空位放下，再看接缝两侧的四条线是否接上"][index]
		if index==1 and not chapter.host.preferences.is_mobile(): current.aside="支持使用鼠标滚轮旋转角度"
	elif lesson=="archive":
		card_box.size.x=206
	elif lesson=="steps":
		# Keep the complete original text above the wide floor interaction area.
		card_box.size.x=448
	elif lesson=="melody" and index<2:
		card_box.size.x=246
	if index!=last_index:
		var shown=current.title+"\n"+current.copy
		if not current.aside.is_empty(): shown+="\n"+current.aside
		if review_index<0: chapter.model.remember_event(chapter.view,shown,"hint")
		chapter.rewind.read_text(chapter.view,shown)
	var width=card_box.size.x-44
	heading.text=Copy.wrap(Localization.tr_text(current.title),Design.FONT,24,width)
	heading.size=Vector2(width,heading.get_minimum_size().y)
	copy.position.y=heading.position.y+heading.size.y+12
	copy.text=Copy.wrap(Localization.tr_text(current.copy),Design.FONT,21,width)
	copy.size=Vector2(width,copy.get_minimum_size().y)
	aside.text=Copy.wrap(Localization.tr_text(current.aside),Design.FONT,17,width)
	aside.position=Vector2(22,copy.position.y+copy.size.y+17)
	aside.size=Vector2(width,aside.get_minimum_size().y)
	var footer=aside.position.y+(aside.size.y if not aside.text.is_empty() else 0)+10
	previous_step.position=Vector2(16,footer); previous_step.size=Vector2((card_box.size.x-40)/2,44)
	next_step.position=Vector2(card_box.size.x/2+4,footer); next_step.size=previous_step.size
	previous_step.visible=index>0
	next_step.visible=index<latest
	previous_step.disabled=not previous_step.visible; next_step.disabled=not next_step.visible
	card_box.size.y=footer+(54 if previous_step.visible or next_step.visible else 8)
	var avoid=[]
	if lesson=="assemble":
		avoid=[Rect2(243,211,355,355),Rect2(196,566,426,58)]
	elif lesson=="archive":
		avoid=[Rect2(746,270,430,285)]
	elif lesson=="melody":
		avoid=[Rect2(740,160,480,460)]
	elif lesson=="clean" and index==1:
		avoid=[Rect2(806,250,365,65)]
	var position=choose_card_position(holes,card_box.size,avoid)
	if lesson=="assemble":
		position=Vector2(16.0,maxf(145.0,550.0-card_box.size.y))
	card_box.position=position
	panel.position=card_box.position; panel.size=card_box.size
	close.position=Vector2(1060 if words and index==0 else 1212,48)
	close.size=Vector2(142 if words and index==0 else 54,48)
	close.present("跳过引导","skip",words and index==0)
	if index!=last_index:
		last_index=index; age=0
		if panel_tween and panel_tween.is_running(): panel_tween.kill()
		if not chapter.host.preferences.reduced_motion:
			panel.position.x+=20
			panel_tween=create_tween()
			panel_tween.tween_property(panel,"position",card_box.position,.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	queue_redraw()

static func choose_card_position(active_areas: Array, card_size: Vector2, avoid_areas: Array=[]) -> Vector2:
	var ys=[145.0,maxf(145.0,(620.0-card_size.y)*.5),maxf(145.0,620.0-card_size.y),maxf(145.0,566.0-card_size.y)]
	var xs=[16.0,1280.0-card_size.x-16.0]
	var best=Vector2(xs[0],ys[0])
	var best_score=INF
	for x in xs:
		for y in ys:
			var candidate=Rect2(Vector2(x,y),card_size)
			var overlap=0.0
			for area in active_areas:
				overlap+=candidate.intersection(area).get_area()
			for area in avoid_areas:
				overlap+=candidate.intersection(area).get_area()
			var score=overlap*1000.0+absf(y-145.0)
			if score<best_score:
				best_score=score
				best=Vector2(x,y)
	return best

func dismiss() -> void:
	if review_index>=0: review_index=-1; refresh(); return
	chapter.model.tutorials[lesson]=99; chapter.model.save(); dragging=false; refresh()

func replay() -> void:
	review_index=-1
	chapter.model.tutorials[lesson]=0
	# Replaying the cleanup lesson after taking the tool starts with the useful action.
	if lesson=="clean" and chapter.cleaning: chapter.model.tutorials[lesson]=1
	if lesson=="parcel": Lessons.reconcile(chapter,lesson)
	chapter.model.save(); words=false; last_index=-1; refresh()

func allowed(p: Vector2) -> bool:
	for control in chapter.host.overlay.get_children():
		if control.has_method("capsule_rect") and control.hit_test(p): return true
	for control in [previous_step,next_step]:
		if control.visible and not control.disabled and Rect2(panel.position+control.position,control.size).has_point(p): return true
	# Navigation and accessibility remain available; leaving does not mark a lesson learned.
	if p.y>=630 or Rect2(101,48,115,72).has_point(p): return true
	if help.get_rect().has_point(p) or close.get_rect().has_point(p): return true
	if review_index>=0: return false
	for box in ([] if review_index>=0 else holes):
		if box.has_point(p): return true
	if lesson=="parcel" and Rect2(896,542,308,76).has_point(p): return true
	if lesson=="parcel" and chapter.step_controls and Rect2(83,544,255,72).has_point(p): return true
	if lesson=="melody" and (Rect2(224,524,439,99).has_point(p) or Rect2(750,538,306,79).has_point(p)): return true
	if lesson=="melody" and Rect2(751,369,296,108).has_point(p): return true
	if lesson=="clean" and Rect2(795,539,308,77).has_point(p): return true
	if lesson=="assemble" and Rect2(811,555,391,73).has_point(p): return true
	if lesson in ["listen","sync"] and (Rect2(161,181,264,54).has_point(p) or Rect2(188,551,210,66).has_point(p)): return true
	if lesson=="sync" and Rect2(845,227,300,162).has_point(p): return true
	if lesson=="steps" and Rect2(70,180,272,113).has_point(p): return true
	return false

func _input(event: InputEvent) -> void:
	if chapter.review_active or chapter.controls_teaching: return
	for control in chapter.host.overlay.get_children():
		if control.has_method("is_pointer_captured") and control.is_pointer_captured(): return
	if event is InputEventKey and event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]: return
	if not active or chapter.host.carry.busy or chapter.busy: return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE: dismiss()
		if event.keycode==KEY_TAB:
			var candidates=[previous_step,next_step,help,close].filter(func(b): return b.visible and not b.disabled)
			var index=candidates.find(get_viewport().gui_get_focus_owner())
			candidates[posmod(index+(-1 if event.shift_pressed else 1),candidates.size())].grab_focus()
			get_viewport().set_input_as_handled(); return
		var focused=get_viewport().gui_get_focus_owner()
		if focused:
			for control in chapter.host.overlay.get_children():
				if control.has_method("owns_focus") and control.owns_focus(focused): return
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and (help.has_focus() or close.has_focus() or previous_step.has_focus() or next_step.has_focus()): return
		# Prevent keyboard activation of an unrelated underlying focus target.
		get_viewport().set_input_as_handled(); return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		var p=get_global_transform_with_canvas().affine_inverse()*event.position
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if not allowed(p): get_viewport().set_input_as_handled()
			return
		if event.pressed:
			dragging=allowed(p)
			if not dragging: get_viewport().set_input_as_handled()
		else:
			if not dragging and not allowed(p): get_viewport().set_input_as_handled()
			dragging=false

func _process(dt: float) -> void:
	if not active: return
	age+=dt; queue_redraw()

func _draw() -> void:
	if not active: return
	# Tile the scrim around the union of actual gesture regions. No opaque input panel
	# sits over a highlighted object, so the real puzzle receives the gesture.
	var bounds: Rect2=chapter.host.content_bounds
	var xs: Array=[bounds.position.x,bounds.end.x]; var ys: Array=[bounds.position.y,bounds.end.y]
	for box in holes:
		var clipped: Rect2=box.intersection(bounds)
		if not clipped.has_area(): continue
		xs.append(clipped.position.x); xs.append(clipped.end.x); ys.append(clipped.position.y); ys.append(clipped.end.y)
	xs.sort(); ys.sort()
	for x in range(xs.size()-1):
		for y in range(ys.size()-1):
			var r=Rect2(xs[x],ys[y],xs[x+1]-xs[x],ys[y+1]-ys[y]); var lit=false
			for hole in holes:
				if hole.has_point(r.get_center()): lit=true; break
			if not lit: draw_rect(r,Color(0.025,0.035,0.035,.57))
	var ink=Design.ACCENT
	for box in holes:
		for p in [box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]:
			var dx=1 if p.x==box.position.x else -1; var dy=1 if p.y==box.position.y else -1
			draw_line(p,p+Vector2(dx*14,0),ink,1.5,true); draw_line(p,p+Vector2(0,dy*14),ink,1.5,true)
	var r=Rect2(panel.position,card_box.size)
	draw_style_box(preload("res://scripts/ui/button_skin.gd").plate(Design.INK,Color(Design.RULE,.65),14),r)
	draw_line(r.position+Vector2(20,35),r.position+Vector2(60,35),Design.ACCENT,2,true)
	draw_string(Design.FONT,r.position+Vector2(75,40),Localization.tr_text("操作指引") if words and last_index==0 else "%d / %d"%[last_index+1,Lessons.lessons(lesson,chapter).size()],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Design.MUTED)
	draw_symbol(r.position+Vector2(35,29),current.icon)
	if review_index>=0: return
	if current.has("arrow_from"):
		arrow(current.arrow_from,current.arrow_to,ink)
	elif current.icon in ["right","down","up"] and not holes.is_empty():
		var c=holes[0].get_center(); var d={"right":Vector2(45,0),"down":Vector2(0,40),"up":Vector2(0,-34)}[current.icon]
		arrow(c-d*.4,c+d*.6,ink)

func arrow(a: Vector2,b: Vector2,ink: Color) -> void:
	var d=(b-a).normalized(); draw_line(a,b,ink,2,true)
	draw_polyline(PackedVector2Array([b-d.rotated(.6)*12,b,b-d.rotated(-.6)*12]),ink,2,true)
	if not chapter.host.preferences.reduced_motion:
		var t=fmod(age*.45,1.0); var p=a.lerp(b,t)
		draw_circle(p,5,Color(Design.TEXT,.85)); draw_arc(p,10,0,TAU,24,Color(ink,.5),1,true)

func draw_symbol(c: Vector2,kind: String) -> void:
	var ink=Design.ACCENT
	match kind:
		"tap","inspect":
			draw_arc(c,9,0,TAU,28,ink,1.5,true); draw_circle(c,3,ink)
			if kind=="inspect": draw_line(c+Vector2(7,7),c+Vector2(13,13),ink,2,true)
		"rotate","flip","undo":
			draw_arc(c,10,-2.7,2.2,32,ink,1.6,true); arrow(c+Vector2(-5,9),c+Vector2(-11,5),ink)
		"listen":
			for i in range(5):
				var h=[4,9,13,9,4][i]; draw_line(c+Vector2((i-2)*5,-h),c+Vector2((i-2)*5,h),ink,1.8,true)
		_: arrow(c-Vector2(11,0),c+Vector2(11,0),ink)
