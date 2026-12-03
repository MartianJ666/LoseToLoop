extends Control
## The closing action stays in the player's point of view. No sequel hook.
const D=preload("res://scripts/ui/chapter_design.gd")
const ROOM=preload("res://assets/art/native/room.png")
const PAPER=preload("res://assets/art/native/parcel-paper.png")
const PHOTO=preload("res://assets/art/native/archive-photo.png")
const TIMBER=preload("res://assets/art/native/door-timber.png")
const DURATIONS=[3.0,3.8,4.0,2.3,3.4,2.8]
const EVIDENCE=["寄存单","包裹里的旧物","修复台的记录"]
const DETAILS=[
	"寄存单说明了包裹的来历：原物主已经去世，这些旧物指定留给小满。",
	"照片和旧唱片都对得上。包裹装着的，就是寄存单里写的那些东西。",
	"修复台上的记录也署着这个名字。小满，就是我。"
]
var screen: Control
var chapter: RefCounted
var state: RefCounted
var selected=-1
var line: Label
var detail: Label
var confirmation: Button
var status: Label
var held_label: Label
var elapsed=0.0
var paused=false
var pause_button: Button
var evidence_buttons: Array[Button]=[]
var transport_buttons: Array[Button]=[]

func text(value: String, rect: Rect2, px: int=22, ink: Color=D.TEXT, role: String="body", centered: bool=false) -> Label:
	var label=preload("res://scripts/ui/story_label.gd").new()
	label.text=value; label.position=rect.position; label.size=rect.size
	label.measured_wrap=true; label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",ink)
	label.add_theme_constant_override("line_spacing",6)
	label.configure(role,"finale")
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.clip_text=true; label.clip_contents=true
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(label)
	return label

func action(value: String, rect: Rect2, call: Callable, primary: bool=false, transparent: bool=false) -> Button:
	var button=Button.new() if value.is_empty() else preload("res://scripts/ui/action_button.gd").new()
	if not value.is_empty() and not transparent:
		var compact=Vector2(minf(rect.size.x,216),minf(rect.size.y,44))
		rect=Rect2(rect.get_center()-compact*.5,compact)
	button.text=value; button.position=rect.position; button.size=rect.size
	if not value.is_empty(): button.treatment="primary" if primary else "glass"
	button.add_theme_font_override("font",D.MEDIUM_FONT)
	button.add_theme_font_size_override("font_size",18)
	preload("res://scripts/ui/button_skin.gd").apply(button)
	if primary:
		for mode in ["normal","hover","pressed"]:
			button.add_theme_stylebox_override(mode,preload("res://scripts/ui/button_skin.gd").plate(D.PAPER,D.ACCENT,26))
			button.add_theme_color_override("font_"+("color" if mode=="normal" else mode+"_color"),D.PAPER_INK)
	if transparent:
		for mode in ["normal","hover","pressed"]: button.add_theme_stylebox_override(mode,StyleBoxEmpty.new())
	button.pressed.connect(call); add_child(button)
	button.size=rect.size
	return button

func _ready() -> void:
	name="StoryFinale"; size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	chapter=screen.chapter; state=screen.state
	match state.stage:
		"parcel": build_parcel()
		"door": build_door()
		"outside": build_exit()
		"end": build_end()
	queue_redraw()

func build_parcel() -> void:
	text("走之前，再看一眼",Rect2(88,35,600,30),16,D.MUTED,"meta")
	text("包裹是留给谁的",Rect2(88,82,690,60),34,D.TEXT,"title")
	text("查看三件旧物\n核对包裹与收件人",Rect2(974,47,220,75),18,D.TEXT,"guide")
	for i in range(3):
		var r=Rect2(86+i*407,211,294,306)
		var b=action("",r,func(): inspect(i),false,true)
		b.accessibility_name="查看"+EVIDENCE[i]
		b.tooltip_text=b.accessibility_name
		evidence_buttons.append(b)
		text("%02d"%(i+1),Rect2(r.position+Vector2(18,-39),Vector2(62,28)),15,D.MUTED,"meta")
		text(EVIDENCE[i],Rect2(r.position+Vector2(18,17),Vector2(251,38)),22,D.PAPER_INK,"title")
		if i==0:
			text("物品\n旧唱片与店内留存物件",Rect2(r.position+Vector2(20,84),Vector2(255,67)),18,D.PAPER_INK)
			text("原物主　已故",Rect2(r.position+Vector2(20,175),Vector2(255,36)),18,D.PAPER_INK)
			text("收件人",Rect2(r.position+Vector2(20,229),Vector2(92,35)),18,D.PAPER_INK)
			text("小满",Rect2(r.position+Vector2(125,224),Vector2(133,46)),28,D.PAPER_INK,"title")
		elif i==1:
			text("照片、旧唱片",Rect2(r.position+Vector2(22,251),Vector2(250,35)),19,D.PAPER_INK,"meta")
		else:
			text("更换唱针\n清理旧胶\n对齐唱片接缝",Rect2(r.position+Vector2(21,80),Vector2(255,119)),20,D.PAPER_INK)
			text("记录人",Rect2(r.position+Vector2(21,231),Vector2(91,35)),18,D.PAPER_INK)
			text("小满",Rect2(r.position+Vector2(125,224),Vector2(133,46)),28,D.PAPER_INK,"title")
	detail=text("没有寄件人的名字。来历，要从这些旧物上找。",Rect2(105,552,1062,72),23)
	status=text("",Rect2(890,638,280,42),18,D.MUTED,"meta")
	confirmation=action("我就是小满",Rect2(929,631,264,56),screen.accept_parcel,true)
	action("回到唱片行",Rect2(86,637,216,50),screen.back_to_room)
	update_evidence()

func inspect(id: int) -> void:
	selected=id
	state.inspect_parcel(id)
	screen.record(DETAILS[id])
	chapter.model.save(); chapter.rewind.capture(chapter)
	detail.text=DETAILS[id]
	update_evidence(); queue_redraw()

func update_evidence() -> void:
	var count=0
	for i in range(3):
		if state.parcel_seen&(1<<i): count+=1
	confirmation.visible=state.parcel_seen==7
	status.visible=not confirmation.visible
	status.text=Localization.tr_text("已核对 %d / 3 件旧物"%count)

func build_door() -> void:
	text("唱片已经收好",Rect2(86,35,600,28),16,D.MUTED,"meta")
	text("这一次，走出去",Rect2(86,78,670,64),34,D.TEXT,"title")
	text("按住门把，慢慢推开\n松开不会丢失进度",Rect2(969,58,228,80),18,D.TEXT,"guide")
	text("我可以把它们带着。\n不必每一张都修好，\n才允许自己离开。",Rect2(89,260,339,136),25)
	var handle=action("",Rect2(791,340,82,82),func(): pass,false,true)
	handle.accessibility_name="按住门把"; handle.tooltip_text="按住门把，推开店门"
	handle.button_down.connect(func(): screen.holding=true)
	handle.button_up.connect(func(): screen.holding=false; chapter.model.save())
	held_label=text("按住门把",Rect2(966,335,225,44),24,D.ACCENT,"guide")
	text("门就在面前",Rect2(967,386,221,40),17,D.MUTED,"meta")
	action("回到唱片行",Rect2(86,638,216,50),screen.back_to_room)
	action("操作说明",Rect2(321,638,173,50),func(): screen.lesson_open=true; screen.rebuild())

func build_exit() -> void:
	if chapter.replaying_departure:
		var home=action("回到主界面",Rect2(966,36,48,48),chapter.return_to_title)
		home.symbol="home"; home.tooltip_text=Localization.tr_text("回到主界面")
	line=text(screen.OutsideLines[state.beat],Rect2(112,587,1056,80),27,D.TEXT,"body",true)
	if not line.text.is_empty(): chapter.rewind.read_text("door",line.text)
	make_transport("上一句",Rect2(1026,36,48,48),func(): step_back(),"back")
	pause_button=make_transport("暂停演出",Rect2(1086,36,48,48),toggle_pause,"pause")
	make_transport("下一句",Rect2(1146,36,48,48),func(): screen.forward(),"next")
	if state.beat>=3: screen.ring_exit_bell()

func make_transport(title: String, rect: Rect2, call: Callable, kind: String) -> Button:
	var button=action("",rect,call,false,true)
	transport_buttons.append(button)
	button.accessibility_name=title; button.tooltip_text=title
	button.draw.connect(func():
		var center=button.size*.5
		button.draw_arc(center,22,0,TAU,72,Color(D.TEXT,.65),1.25,true)
		if kind=="pause":
			if paused:
				button.draw_polyline(PackedVector2Array([center+Vector2(-4,-8),center+Vector2(7,0),center+Vector2(-4,8),center+Vector2(-4,-8)]),D.TEXT,1.8,true)
			else:
				for x in [-4,4]: button.draw_line(center+Vector2(x,-7),center+Vector2(x,7),D.TEXT,2,true)
		else:
			var sign_x=-1 if kind=="back" else 1
			button.draw_polyline(PackedVector2Array([center+Vector2(-4*sign_x,-7),center+Vector2(4*sign_x,0),center+Vector2(-4*sign_x,7)]),D.TEXT,1.8,true))
	return button

func toggle_pause() -> void:
	paused=not paused
	pause_button.tooltip_text="继续演出" if paused else "暂停演出"
	pause_button.accessibility_name=pause_button.tooltip_text
	pause_button.queue_redraw()

func step_back() -> void:
	state.beat=maxi(0,state.beat-1); screen.scene_time=0; screen.commit()

func build_end() -> void:
	var credits=preload("res://scripts/ui/ending_credits.gd").new()
	credits.host=chapter.host; add_child(credits)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state!=null and state.stage=="outside":
		paused=true
		if is_instance_valid(pause_button):
			pause_button.tooltip_text="继续演出"; pause_button.accessibility_name="继续演出"; pause_button.queue_redraw()

func _process(delta: float) -> void:
	if state.stage=="outside" and not paused:
		elapsed+=delta
		if state.beat==5:
			for button in transport_buttons: button.modulate.a=1.0-smoothstep(0.0,.65,elapsed)
		if elapsed>=DURATIONS[state.beat]:
			screen.forward(); return
	if state.stage=="door" and is_instance_valid(held_label):
		held_label.text="按住门把" if state.door_hold==0 else "继续推开" if not screen.holding else "正在推开"
	queue_redraw()

func _draw() -> void:
	if state==null: return
	var bounds: Rect2=chapter.host.content_bounds
	draw_rect(bounds.grow(4),D.INK)
	if state.stage=="end": return
	if state.stage=="parcel":
		draw_texture_rect(ROOM,Rect2(0,0,1280,720),false,Color(.21,.23,.23))
		draw_rect(bounds,Color(D.INK,.55))
		for i in range(3): draw_evidence(i)
		draw_line(Vector2(89,538),Vector2(1191,538),D.RULE,1,true)
		return
	var total=elapsed
	if state.stage=="outside":
		for i in range(state.beat): total+=DURATIONS[i]
	var crossed=state.stage=="outside" and total>=10.8
	var push=smoothstep(10.8,17.8,total) if state.stage=="outside" else 0.0
	var zoom=1.0+push*3.6
	var pivot=Vector2(720,339)
	draw_set_transform(pivot-pivot*zoom,0,Vector2.ONE*zoom)
	draw_texture_rect(ROOM,Rect2(0,0,1280,720),false,Color(.30,.33,.32))
	draw_rect(Rect2(-1400,-1100,4100,3000),Color(D.INK,.46))
	var opening=clampf(state.door_hold/1.5,0,1)
	if state.stage=="outside": opening=smoothstep(0,10.8,total)
	else: opening=0.0
	draw_door(opening,total)
	draw_set_transform(Vector2.ZERO)
	if crossed:
		var white=Color("#d0d7cb"); white.a=smoothstep(12.5,16.0,total)
		draw_rect(bounds,white)
	if state.stage=="outside":
		# Text lives on a stable reading surface while the camera crosses the door.
		draw_rect(Rect2(bounds.position.x,565,bounds.size.x,bounds.end.y-565),Color(D.INK,.94))
		# The final beat closes to black without another line explaining the ending.
		if state.beat==5: draw_rect(bounds,Color(0,0,0,smoothstep(0,2.4,elapsed)))
	else:
		draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,158-bounds.position.y)),Color(D.INK,.94))
		var progress=clampf(state.door_hold/1.5,0,1)
		draw_arc(Vector2(832,381),36,-PI*.5,-PI*.5+maxf(.001,progress)*TAU,96,D.ACCENT,2,true)

func draw_evidence(id: int) -> void:
	var r=Rect2(86+id*407,211,294,306)
	draw_rect(Rect2(r.position+Vector2(6,8),r.size),Color(0,0,0,.25))
	draw_texture_rect(PAPER,r,false,Color(.91,.90,.81))
	draw_rect(r,Color(D.PAPER_INK,.34),false,1.0,true)
	if id!=1:
		for y in [77,164,216,280]: draw_line(r.position+Vector2(18,y),r.position+Vector2(275,y),Color(D.PAPER_INK,.19),1,true)
	else:
		var photo=Rect2(r.position+Vector2(27,80),Vector2(107,147))
		draw_texture_rect(PHOTO,photo,false,Color(.8,.8,.73))
		draw_rect(photo.grow(5),D.PAPER_INK,false,1,true)
		var center=r.position+Vector2(207,158)
		draw_circle(center,61,Color("#242b29"),true,-1,true)
		for radius in [26,34,42,50,57]: draw_arc(center,radius,0,TAU,92,Color(D.PAPER,.19),1,true)
		draw_circle(center,13,D.PAPER,true,-1,true)
		draw_circle(center,3,D.PAPER_INK,true,-1,true)
	if state.parcel_seen&(1<<id):
		draw_circle(r.position+Vector2(272,29),4,Color("#78582e"),true,-1,true)
	if selected==id: draw_line(r.position+Vector2(0,307),r.position+Vector2(294,307),D.ACCENT,3,true)

func draw_door(amount: float, clock: float) -> void:
	var frame=Rect2(505,157,385,412)
	draw_rect(frame.grow(8),Color("#677065"))
	draw_rect(frame,Color("#b8c7b6"))
	# A few rain streaks outside, not another symbolic record or a new room.
	for i in range(19):
		var x=frame.position.x+16+fmod(float(i)*47.0,349.0)
		var y=frame.position.y+fmod(float(i)*61.0+clock*28,382.0)
		draw_line(Vector2(x,y),Vector2(x-2,y+13),Color("#eff1dc55"),1,true)
	var edge=frame.end.x-amount*frame.size.x*.91
	var tilt=amount*27
	var points=PackedVector2Array([frame.position,Vector2(edge,frame.position.y+tilt),Vector2(edge,frame.end.y-tilt),Vector2(frame.position.x,frame.end.y)])
	draw_colored_polygon(points,Color("#37423b"))
	var door_width=edge-frame.position.x
	if door_width>1:
		draw_texture_rect(TIMBER,Rect2(frame.position,Vector2(door_width,frame.size.y)),false,Color(.31,.35,.29))
		if tilt>.01:
			draw_colored_polygon(PackedVector2Array([Vector2(edge,frame.position.y),Vector2(edge,frame.position.y+tilt),frame.position]),Color(D.INK,.5))
		draw_polyline(PackedVector2Array([frame.position,Vector2(edge,frame.position.y+tilt),Vector2(edge,frame.end.y-tilt),Vector2(frame.position.x,frame.end.y),frame.position]),D.RULE,2,true)
		var handle=Vector2(edge-door_width*.15,381)
		draw_circle(handle,8,D.ACCENT,true,-1,true)
		var handle_turn=clampf(state.door_hold/1.5,0,1)*.42
		draw_line(handle,handle-Vector2(22,0).rotated(-handle_turn),D.PAPER,4,true)
	# A physical brass bell hangs above the same door throughout the action.
	var camera_push=smoothstep(10.8,17.8,clock) if state.stage=="outside" else 0.0
	var camera_zoom=1.0+camera_push*3.6
	var camera_pivot=Vector2(720,339)
	var bell=camera_pivot+(Vector2(831,185)-camera_pivot)*camera_zoom
	var swing=sin((clock-10.8)*10)*exp(-maxf(0,clock-10.8)*1.5)*.25 if clock>=10.8 else 0.0
	draw_set_transform(bell,swing,Vector2.ONE*camera_zoom)
	draw_arc(Vector2.ZERO,12,PI,TAU,48,D.ACCENT,2,true)
	draw_line(Vector2(-12,0),Vector2(-17,16),D.ACCENT,2,true)
	draw_line(Vector2(12,0),Vector2(17,16),D.ACCENT,2,true)
	draw_line(Vector2(-17,16),Vector2(17,16),D.ACCENT,2,true)
	draw_circle(Vector2(0,21),3,D.PAPER,true,-1,true)
	# Restore the outer camera transform after drawing the bell locally.
	var push=smoothstep(10.8,17.8,clock) if state.stage=="outside" else 0.0
	var zoom=1.0+push*3.6
	var pivot=Vector2(720,339)
	draw_set_transform(pivot-pivot*zoom,0,Vector2.ONE*zoom)
