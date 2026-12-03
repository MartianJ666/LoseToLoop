extends Control
signal departure_bell
const S=preload("res://scripts/door_state.gd")
const D=preload("res://scripts/ui/chapter_design.gd")
const ROOM=preload("res://assets/art/native/room.png")
const BENCH=preload("res://assets/art/native/bench.png")
const PHOTO=preload("res://assets/art/native/archive-photo.png")
const FIGURE=preload("res://assets/art/native/door-figure.png")
const TIMBER=preload("res://assets/art/native/door-timber.png")
const ReturnLines=[
	"封好的母盒还在柜台上。所有唱片都停下了，店里终于安静下来。",
	"门边的人没有离开。我抬起手，他也抬起手。",
	"我认出了那个动作。照片里的背影，也是我。",
	"我把唱片放回修复台。走之前，还有些事要理清。"
]
const OutsideLines=[
	"门把转动了。我没有松手。",
	"我还不知道，记忆里有多少是真的。",
	"但我想去面对它们，不再留在这里等。",
	"",
	"我走出了唱片行。",
	""
]
const RecognitionLines=[
	"包裹不是一份陌生委托。那些旧物，本来就是留给我的。",
	"我一直把唱片当成别人的故事。修好了，又放回去。",
	"可我认得照片里的地方，也记得那些不愿再听的声音。",
	"门边的人、修复唱片的人，原来都是我。",
	"我把所有片段收进同一张唱片。那些难受的，也留着。",
	"还有些事没想明白。但我不想再靠修唱片，躲开自己的过去了。"
]
var chapter: RefCounted
var state: RefCounted
var ui: Control
var instruction=""
var holding=false
var lesson_open=false
var last_stage=""
var scene_time=0.0
var notice=""
var lesson_stage=""
var progress_text: Label
var hold_save_elapsed=0.0
var last_beat=-1
var exit_bell: AudioStreamPlayer
var exit_bell_played=false

func _ready() -> void:
	name="DoorChapter"; size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	state=chapter.model.door
	ui=Control.new(); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(ui)
	last_stage=state.stage
	last_beat=state.beat
	exit_bell=AudioStreamPlayer.new()
	exit_bell.stream=preload("res://assets/audio/climax/bell.wav").duplicate()
	if exit_bell.stream is AudioStreamWAV: exit_bell.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	sync_exit_bell_gain(); add_child(exit_bell)
	if state.stage=="end": finish_story()
	rebuild()
	chapter.rewind.capture(chapter)

func stop_audio() -> void:
	holding=false
	if is_instance_valid(exit_bell): exit_bell.stop()
	if state.stage=="door": chapter.model.save()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		holding=false
		if state.stage=="door": chapter.model.save()
	if what==NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(exit_bell):
		exit_bell.stream_paused=true
	elif what==NOTIFICATION_APPLICATION_RESUMED and is_instance_valid(exit_bell):
		exit_bell.stream_paused=false

func caption(value: String, box: Rect2, size_px: int=22, ink: Color=D.TEXT, role: String="body") -> Label:
	var item=preload("res://scripts/ui/story_label.gd").new()
	item.measured_wrap=true
	# Constrain the native Label before it computes its minimum width. The rich
	# text child inherits this wrapping mode, including emphasized clue spans.
	item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.text=value; item.position=box.position; item.size=box.size
	item.add_theme_font_size_override("font_size",size_px)
	item.add_theme_font_override("font",D.FONT)
	item.add_theme_color_override("font_color",ink)
	item.add_theme_constant_override("line_spacing",4)
	item.configure(role,"door")
	item.mouse_filter=Control.MOUSE_FILTER_IGNORE; item.clip_text=true; item.clip_contents=true
	ui.add_child(item)
	return item

func command(value: String, box: Rect2, call: Callable, prominent: bool=false) -> Button:
	var b=Button.new() if value.is_empty() else preload("res://scripts/ui/action_button.gd").new()
	b.clip_text=true
	b.text=value; b.position=box.position; b.size=box.size
	b.set_meta("action_key",state.stage+str(box.position))
	if not value.is_empty(): b.treatment="primary" if prominent else "glass"
	# ActionButton wraps its own caption; native wrapping must not grow the target.
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.add_theme_font_override("font",D.MEDIUM_FONT); b.add_theme_font_size_override("font_size",19)
	for mode in ["normal","hover","pressed","disabled"]:
		if value.is_empty() and not prominent:
			var quiet=StyleBoxEmpty.new()
			b.add_theme_stylebox_override(mode,quiet)
			continue
		var style=StyleBoxFlat.new(); style.set_corner_radius_all(6)
		var active=mode=="pressed" or (mode=="hover" and not preload("res://scripts/ui/button_skin.gd").touch_ui())
		style.bg_color=(D.PAPER.darkened(.12) if prominent else Color(D.SURFACE.lightened(.16),.83)) if active else (D.PAPER if prominent else Color(D.SURFACE,.88 if not value.is_empty() else .52))
		style.border_color=D.ACCENT if active else D.RULE
		style.set_border_width_all(1)
		b.add_theme_stylebox_override(mode,style)
	b.add_theme_color_override("font_color",D.PAPER_INK if prominent else D.TEXT)
	b.add_theme_color_override("font_hover_color",D.PAPER_INK if prominent else D.TEXT)
	if value.is_empty():
		var focus_style=StyleBoxFlat.new(); focus_style.bg_color=Color.TRANSPARENT
		focus_style.border_color=D.ACCENT; focus_style.set_border_width_all(2); focus_style.set_corner_radius_all(44)
		b.add_theme_stylebox_override("focus",focus_style)
	if preload("res://scripts/ui/button_skin.gd").touch_ui(): b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(call); ui.add_child(b)
	b.size=box.size
	return b

func record(value: String, kind: String="action") -> void:
	chapter.model.remember_event("door",value,kind)
	if kind!="action": chapter.rewind.read_text("door",value)

func commit(value: String="") -> void:
	if not value.is_empty(): record(value)
	chapter.model.save()
	chapter.checkpoint_feedback()
	chapter.rewind.capture(chapter)
	if state.stage!=last_stage:
		last_stage=state.stage; scene_time=0.0; notice=""; holding=false
	elif state.beat!=last_beat:
		last_beat=state.beat; scene_time=0.0
	rebuild()

func forward() -> void:
	state.next_line()
	if state.stage=="end": finish_story()
	commit()

func finish_story() -> void:
	chapter.model.mark("door_opened","我带着记忆走出了唱片行，门铃响了一声")
	chapter.model.mark("story_complete","故事结束。还有不明白的事，但我决定去面对真实的记忆")
	chapter.model.save()

func ring_exit_bell() -> void:
	if exit_bell_played: return
	exit_bell_played=true
	sync_exit_bell_gain()
	exit_bell.play()
	departure_bell.emit()

func sync_exit_bell_gain() -> void:
	if is_instance_valid(exit_bell):
		exit_bell.volume_linear=db_to_linear(-7.0)*clampf(chapter.host.preferences.level_sfx_volume,0,1)

func replay_exit() -> void:
	exit_bell_played=false; state.stage="outside"; state.beat=0; scene_time=0
	commit()

func inspect_parcel(id: int) -> void:
	state.inspect_parcel(id); chapter.host.audio.action("parcel_evidence"); commit()

func accept_parcel() -> void:
	if not state.accept_parcel(): return
	chapter.host.audio.action("memory_accept")
	chapter.model.mark("parcel_origin","最初的包裹是寄存单上的旧物，原物主已故，指定留给小满。小满就是我")
	commit("核对寄存单、包裹和维修记录，确认旧物的来历与收件人")

func choose(slot: int) -> void:
	notice=""
	var previous=state.selected
	state.select_order(slot)
	chapter.host.audio.action("memory_select" if previous<0 or previous==slot else "memory_place")
	commit("选中片段" if previous<0 else "取消选中片段" if previous==slot else "交换两段记忆的位置")

func check_order() -> void:
	if state.commit_order(): commit("按人生先后排好了六段记忆"); return
	notice="从走廊里的孩子开始，再找少年、门口的唱片和雨夜。"
	rebuild()

func gap(id: int) -> void:
	notice=""
	state.adjust_gap(id)
	chapter.host.audio.action("memory_gap")
	commit("调整第 %d 段停顿"%(id+1))

func check_spacing() -> void:
	if state.commit_spacing(): commit("五段停顿与母盘上的刻痕对齐"); return
	notice="对照下方的五段刻痕，每个间隔点一下会轮换短、中、长。"
	rebuild()

func focus(id: int) -> void:
	notice=""
	state.toggle_focus(id)
	chapter.host.audio.action("memory_focus")
	commit("%s%s"%["放大" if state.focus[id] else "收起",S.MOMENTS[id]])

func place_needle() -> void:
	if state.place_needle(): chapter.host.audio.action("memory_needle"); commit("选好了前景记忆，把黑唱针放回母盒"); return
	notice="请选 2 到 4 段放到前景。其余片段也会留在唱片里。"
	rebuild()

func back_to_room() -> void:
	chapter.host.dispatch(func(): chapter.show("room"),get_global_transform_with_canvas()*Vector2(114,665))

func remember_line(value: String) -> void:
	chapter.rewind.read_text("door",value)
	caption(value,Rect2(133,550,1008,67),26,D.TEXT,"body")

func rebuild() -> void:
	var focused=get_viewport().gui_get_focus_owner()
	var focus_key=focused.get_meta("action_key","") if is_instance_valid(focused) else ""
	for child in ui.get_children(): ui.remove_child(child); child.queue_free()
	progress_text=null
	var stage: String=state.stage
	if stage in ["parcel","door","outside","end"]:
		var finale=preload("res://scripts/ui/story_finale.gd").new()
		finale.screen=self; ui.add_child(finale)
		if stage=="door":
			instruction="按住门把，直到门完全打开"
			if not chapter.model.tutorials.has("door_door"): lesson_open=true
			if lesson_open: mount_lesson()
		queue_redraw(); return
	var title={"return":"门边的身影","order":"把记忆排回唱片","spacing":"留下每次停顿","needle":"决定听见什么","recognition":"这些记忆，都属于我"}.get(stage,"")
	caption("失谐唱片行",Rect2(75,33,555,30),16,D.MUTED,"meta")
	caption(title,Rect2(75,77,720,55),31,D.TEXT,"title")
	var guides={"return":"继续查看这段记忆", "order":"把六段经历按时间先后排好\n点两张交换，再点检查顺序", "spacing":"按下方刻痕设置五次停顿\n点按钮切换短、中、长", "needle":"选 2 到 4 段想听清的记忆\n其他记忆仍保留，不会删除", "recognition":"继续回想", "door":"长按门把，直到门完全打开", "outside":"继续看门外", "end":"故事已结束"}
	instruction=guides.get(stage,"")
	caption(instruction,Rect2(907,49,290,88),18,D.TEXT,"guide")
	if not notice.is_empty(): caption(notice,Rect2(891,152,311,87),18,D.ACCENT,"guide")
	match stage:
		"return":
			remember_line(ReturnLines[state.beat])
			command("继续",Rect2(992,644,192,44),forward,true)
		"order":
			caption("把同一个人不同年龄的经历排在一起。先找童年与少年，再接上他来到唱片行前后的事。",Rect2(90,165,780,58),22,D.TEXT)
			for i in range(6):
				var at=Vector2(93+(i%3)*363,248+int(i/3)*137)
				var name=S.MOMENTS[int(state.order[i])]
				var b=command("",Rect2(at,Vector2(335,85)),func(): choose(i))
				b.accessibility_name="%02d  %s"%[i+1,name]
				b.set_meta("action_caption",b.accessibility_name)
				b.add_theme_color_override("font_color",D.ACCENT if state.selected==i else D.TEXT)
				b.tooltip_text="选中后再点另一段即可交换位置，再点自身取消"
				if state.selected==i:
					for mode in ["normal","hover","pressed"]:
						var chosen=StyleBoxFlat.new(); chosen.bg_color=Color(D.ACCENT,.16); chosen.border_color=D.ACCENT; chosen.set_border_width_all(2); chosen.set_corner_radius_all(8); b.add_theme_stylebox_override(mode,chosen)
				caption("第%d格"%(i+1),Rect2(at+Vector2(72,5),Vector2(247,23)),13,D.ACCENT,"meta")
				caption(name,Rect2(at+Vector2(72,32),Vector2(247,46)),20,D.TEXT,"body")
			caption("点两段交换位置。六段都发生在同一个人身上。",Rect2(110,565,918,44),19,D.MUTED)
			command("检查顺序",Rect2(992,644,192,44),check_order,true)
		"spacing":
			caption("“每一次停顿的长短，都在影响着整段回忆的节奏。对照刻痕，把每次留白还原到位。”",Rect2(90,166,780,58),22)
			for i in range(5):
				var x=103+i*221
				caption(S.MOMENTS[i],Rect2(x,235,178,67),17,D.TEXT,"meta").horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
				command(["短","中","长"][int(state.gaps[i])-1]+"  ↻",Rect2(x+41,410,96,44),func(): gap(i))
			caption("对照下方对应刻痕",Rect2(103,473,900,26),19,D.ACCENT,"meta")
			for i in range(5): caption(["│","│  │","│  │  │"][S.GAPS[i]-1],Rect2(103+i*221,510,178,43),23,D.ACCENT,"title").horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			command("试着播放",Rect2(992,644,192,44),check_spacing,true)
		"needle":
			caption("“所有的经历都会留在唱片里；现在，挑出你最想听清楚的几个片段，让它们来到前景。”",Rect2(90,157,780,58),22)
			for i in range(6):
				var at=Vector2(106+(i%3)*360,234+int(i/3)*131)
				var button_text=("●  " if state.focus[i] else "○  ")+S.MOMENTS[i]
				var b=command(button_text,Rect2(at,Vector2(324,78)),func(): focus(i))
				b.selected=state.focus[i]
				b.add_theme_color_override("font_color",D.ACCENT if state.focus[i] else D.TEXT)
			caption("没有选中的也不会消失。只是这一次，让哪些声音更靠近？",Rect2(114,534,944,45),19,D.MUTED)
			command("放回黑唱针",Rect2(992,644,192,44),place_needle,true)
		"recognition":
			remember_line(RecognitionLines[state.beat])
			command("继续",Rect2(992,644,192,44),forward,true)
	if stage not in ["return","outside","end"]:
		command("回到唱片行",Rect2(79,644,192,44),back_to_room)
	if stage in ["order","spacing","needle","door"]:
		command("操作说明",Rect2(310,644,192,44),func(): lesson_open=true; rebuild())
		# Familiar click/swap controls stay optional; the door teaches its new hold.
		if stage=="door" and not chapter.model.tutorials.has("door_"+stage): lesson_open=true
	if lesson_open: mount_lesson()
	elif not focus_key.is_empty():
		for b in ui.get_children():
			if b is Button and b.get_meta("action_key","")==focus_key and not b.disabled:
				b.grab_focus(); break
	queue_redraw()

func mount_lesson() -> void:
	var stage=state.stage
	if stage not in ["order","spacing","needle","door"]: lesson_open=false; return
	if lesson_stage!=stage:
		lesson_stage=stage; record(instruction,"hint")
	for b in ui.find_children("*","BaseButton",true,false): b.disabled=true
	var shield=preload("res://scripts/ui/viewport_scrim.gd").new(); shield.host=chapter.host; shield.color=Color(0,0,0,.2); shield.mouse_filter=Control.MOUSE_FILTER_STOP; ui.add_child(shield)
	var panel=ColorRect.new(); panel.position=Vector2(78,181); panel.size=Vector2(375,352); panel.color=D.PAPER; panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(panel)
	caption("操作指引",Rect2(104,206,297,34),17,D.PAPER_INK,"meta")
	var details={"order":"把六张胶片按他经历的先后排好。\n点两张胶片就能交换位置。\n不确定时可以重新查看上一步剧情。", "spacing":"五段间距可以切换短、中、长。\n对照母盘下方的五段刻痕排列。\n按“试着播放”检查。", "needle":"先挑 2 到 4 段想听得更清楚的记忆。\n其余仍完整刻在唱片里。\n这一步没有唯一答案。", "door":"按住门把约一秒半。\n松开时会保留已推动的进度。"}
	caption(details[stage],Rect2(104,260,314,177),21,D.PAPER_INK,"body")
	var start=command("开始操作",Rect2(158,464,192,44),func(): chapter.model.tutorials["door_"+stage]=1; chapter.model.save(); lesson_open=false; rebuild(),true)
	if not preload("res://scripts/ui/button_skin.gd").touch_ui(): start.grab_focus()

func _process(delta: float) -> void:
	sync_exit_bell_gain()
	scene_time+=delta
	if holding and not lesson_open and state.stage=="door":
		if state.open_door(delta):
			chapter.host.audio.action("door_push",-18)
			commit("握住门把，推开了门")
			return
		hold_save_elapsed+=delta
		if hold_save_elapsed>=.18:
			hold_save_elapsed=0; chapter.model.save()
		if is_instance_valid(progress_text): progress_text.text="%d%%"%int(state.door_hold/1.5*100)
	queue_redraw()

func _draw() -> void:
	if state==null: return
	draw_rect(Rect2(-1200,-1200,3700,3100),D.INK)
	var stage=state.stage
	if stage in ["parcel","door","outside","end"]: return
	if stage in ["return","recognition","door","outside","end"]:
		draw_texture_rect(ROOM,Rect2(0,140,1280,430),false,Color(.48,.48,.45) if stage=="return" else Color(.28,.31,.29))
		draw_rect(Rect2(0,140,1280,430),Color(D.INK,.26))
	if stage in ["return","recognition"]:
		var parcel=Rect2(990,449,166,94)
		draw_texture_rect(preload("res://assets/art/native/parcel-paper.png"),parcel,false)
		draw_line(Vector2(990,492),Vector2(1156,492),D.PAPER.darkened(.4),3,true)
		draw_line(Vector2(1078,449),Vector2(1078,543),D.PAPER.darkened(.4),3,true)
	if stage=="return" and state.beat>=2:
		draw_texture_rect(FIGURE,Rect2(812,192,110,235),false,Color(.63,.63,.58))
	if stage=="recognition":
		draw_texture_rect(FIGURE,Rect2(347,197,108,230),false,Color(.42,.43,.39,.65))
		draw_arc(Vector2(401,426),61,PI,TAU,32,Color(D.ACCENT,.4),2,true)
		var needle=Vector2(667,282)
		draw_line(needle-Vector2(24,64),needle+Vector2(16,57),D.ACCENT,3,true)
		for i in range(4): draw_arc(needle,29+i*38,-1.65,-.15,35,Color(D.ACCENT,.26),2,true)
	if stage in ["order","spacing","needle"]:
		draw_texture_rect(BENCH,Rect2(0,140,1280,428),false,Color(.21,.24,.22))
		draw_rect(Rect2(0,140,1280,428),Color(D.INK,.8))
	if stage=="order":
		for i in range(6):
			var at=Vector2(93+(i%3)*363,248+int(i/3)*137)
			var event_id=int(state.order[i])
			var r=Rect2(at.x+2,at.y+2,61,81)
			var tex=[PHOTO,ROOM,ROOM,ROOM,BENCH,preload("res://assets/art/native/door-body.png")][event_id]
			draw_texture_rect(tex,r,false,Color(.72,.70,.60))
			if event_id in [2,4]:
				draw_circle(r.get_center(),22,Color("#101715")); draw_arc(r.get_center(),17,0,TAU,36,D.ACCENT,2,true)
			if event_id==0:
				draw_circle(r.position+Vector2(20,25),6,D.PAPER); draw_line(r.position+Vector2(20,31),r.position+Vector2(20,65),D.PAPER,7,true)
			if event_id==3: draw_line(r.position+Vector2(10,10),r.end-Vector2(10,10),D.ACCENT,2,true)
			for dot in range(11):
				draw_rect(Rect2(at.x+8+dot*29,at.y-8,12,4),D.PAPER)
				draw_rect(Rect2(at.x+8+dot*29,at.y+89,12,4),D.PAPER)
			if state.selected==i:
				draw_rect(Rect2(at+Vector2(1,1),Vector2(63,82)),D.ACCENT,false,2.0,true)
	if stage=="spacing":
		var center=Vector2(641,346)
		for i in range(7): draw_arc(center,48+i*17,PI,TAU,80,Color(D.PAPER,.29),2,true)
		for i in range(5):
			var x=103+i*221
			var half=float(state.gaps[i])*23.5
			draw_line(Vector2(x+89-half,340),Vector2(x+89+half,340),D.ACCENT,3,true)
			draw_circle(Vector2(x+89+half,340),5,D.PAPER)
	if stage=="needle":
		for i in range(6):
			var center=Vector2(269+(i%3)*360,274+int(i/3)*131)
			draw_arc(center,51,PI,TAU,40,D.ACCENT if state.focus[i] else D.RULE,3,true)
	var bounds: Rect2=chapter.host.content_bounds
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,144-bounds.position.y)),Color(D.INK,.96))
	draw_rect(Rect2(bounds.position.x,544,bounds.size.x,bounds.end.y-544),Color(D.INK,.96))
