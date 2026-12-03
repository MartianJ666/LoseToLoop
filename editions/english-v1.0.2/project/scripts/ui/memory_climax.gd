extends Control
const D=preload("res://scripts/ui/chapter_design.gd")
const Copy=preload("res://scripts/ui/chapter_copy.gd")
const S=preload("res://scripts/climax_state.gd")
const Audio=preload("res://scripts/ui/climax_audio.gd")
const PHOTO=preload("res://assets/art/native/archive-photo.png")
const ROOM=preload("res://assets/art/native/room.png")
const MEMORY=preload("res://assets/art/native/memory.png")
const BELL=preload("res://assets/art/native/bell-free.png")
const TIED_BELL=preload("res://assets/art/native/bell-tied.png")
const ORBIT_CENTERS=[Vector2(640,151),Vector2(916,469),Vector2(364,469),Vector2(916,251),Vector2(640,555),Vector2(364,251)]
const ORBIT_PHOTO_SIZE=Vector2(232,116)
const ORBIT_CAPTION_SIZE=Vector2(232,96)
var chapter: RefCounted
var state: RefCounted
var audio: Node
var ui: Control
var selected: int=-1
var clock: float=0
var stage_clock: float=0
var last_stage: String=""
var hint: String=""
var paused: bool=false
var pulse_age: float=10
var ripple_origin=Vector2(640,366)
var last_tap: float=-10
var capture_mode: bool=false
var resume_required: bool=false
var pulse_button: Button
var paused_label: Label
var last_bounds=Rect2()
var drag_track: int=-1
var drag_pointer: int=-2
var drag_start=Vector2.ZERO
var naming_id: int=-1
var naming_feedback: String=""
var shown_instruction_stage: String=""
var reviewed_drawn: Dictionary={}
var recording_cards: Array[Button]=[]
var inspected_recording: int=-1
var pixel_captions: Array=[]
# One clock spans manual taps and automatic recollections. A stage checkpoint
# must not restart an in-progress exposure or the heartbeat's visual phase.
var memory_births: Array[float]=[-100.0,-100.0,-100.0]

func memory_stage(value: String) -> bool:
	return value in ["heartbeat","reveal","develop"]

func remember_exposure() -> void:
	if state.taps>=1 and state.taps<=3: memory_births[state.taps-1]=clock

func memory_opacity(index: int, automatic: String, spacing: float, duration: float) -> float:
	if state.stage=="heartbeat" and index>=state.taps: return 0.0
	var reduced: bool=chapter.host.preferences.reduced_motion
	var fade_in=0.18 if reduced else 0.55
	var fade_out=0.24 if reduced else 0.65
	# Leave a breath after the third tap before the remaining pictures develop.
	var age=clock-memory_births[index] if index<3 else stage_clock-spacing*.5-(index-3)*spacing
	var opacity=smoothstep(0.0,1.0,clampf(age/fade_in,0.0,1.0))
	if state.stage==automatic:
		opacity*=1.0-smoothstep(0.0,1.0,clampf((stage_clock-duration+fade_out)/fade_out,0.0,1.0))
	return opacity

const Symbols=preload("res://scripts/ui/control_symbols.gd")
const Action=preload("res://scripts/ui/action_button.gd")

func action_surface(b: Button) -> void:
	preload("res://scripts/ui/button_skin.gd").apply(b)

func _ready() -> void:
	name="MemoryClimax"; size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	state=chapter.model.climax
	audio=Audio.new(); add_child(audio)
	mount_native_captions()
	ui=Control.new(); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(ui)
	last_stage=state.stage
	# Loading a dramatic checkpoint never starts sound before the player resumes it.
	if state.stage in ["overload","heartbeat","reveal"]: paused=true; resume_required=true
	rebuild()

func mount_native_captions() -> void:
	var captions=preload("res://scripts/ui/pixel_captions.gd").new()
	captions.source=self; add_child(captions)

func stop_audio() -> void:
	if is_instance_valid(audio): audio.silence()

func txt(value: String, box: Rect2, font_size: int=22, color: Color=D.TEXT) -> Label:
	if box.position.x>=850 and box.position.y<160: chapter.rewind.read_text(chapter.view,value)
	var item=preload("res://scripts/ui/story_label.gd").new(); item.position=box.position; item.size=box.size
	var display_source=Localization.tr_text(value)
	var fitted_size=font_size
	var wrapped=Copy.wrap(display_source,D.FONT,fitted_size,box.size.x-6,true)
	while fitted_size>14 and wrapped.split("\n").size()*D.FONT.get_height(fitted_size)+(wrapped.split("\n").size()-1)*2>box.size.y:
		fitted_size-=1
		wrapped=Copy.wrap(display_source,D.FONT,fitted_size,box.size.x-6,true)
	item.text=wrapped
	item.add_theme_font_override("font",D.FONT); item.add_theme_font_size_override("font_size",fitted_size)
	item.add_theme_constant_override("line_spacing",2)
	item.add_theme_color_override("font_color",color); item.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	item.configure(preload("res://scripts/ui/story_typography.gd").role_for(font_size),chapter.view)
	if font_size>=26 and value.length()>14: item.configure("body",chapter.view)
	if box.position.x>=850 and box.position.y<160:
		item.configure("guide",chapter.view); item.add_theme_color_override("font_color",D.TEXT)
	item.clip_text=true; item.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(item); return item

func row_text(value: String, box: Rect2, font_size: int=18, color: Color=D.TEXT) -> Label:
	var item=txt(value,box,font_size,color)
	item.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	return item

func button(value: String, box: Rect2, action: Callable) -> Button:
	var b=Action.new() if not value.is_empty() else Button.new()
	# Action draws its own fitted caption; native translated text must not widen it.
	b.clip_text=true
	if not value.is_empty() and Symbols.kind(value).is_empty():
		var compact=Vector2(minf(box.size.x,240),minf(box.size.y,48))
		box=Rect2(box.get_center()-compact*.5,compact)
	b.text=value; b.position=box.position; b.size=box.size
	if value.length()>4: b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if not Symbols.kind(value).is_empty(): Symbols.configure(b,value,box)
	b.add_theme_font_override("font",D.MEDIUM_FONT); b.add_theme_font_size_override("font_size",18)
	for key in ["normal","hover","pressed","disabled"]: b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	if not value.is_empty(): action_surface(b)
	var focus=StyleBoxFlat.new(); focus.bg_color=Color.TRANSPARENT; focus.border_color=D.ACCENT; focus.border_width_bottom=2
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new() if preload("res://scripts/ui/button_skin.gd").touch_ui() else focus)
	b.add_theme_color_override("font_color",D.TEXT); b.add_theme_color_override("font_hover_color",D.TEXT if preload("res://scripts/ui/button_skin.gd").touch_ui() else D.ACCENT)
	b.add_theme_color_override("font_pressed_color",D.ACCENT); b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		if not value.is_empty() and value not in ["返回柜台","调查记录","开启声音","关闭声音","暂停","继续","继续这段记忆"]:
			chapter.model.remember_event("climax" if state==chapter.model.climax else "overload",value)
		action.call())
	ui.add_child(b)
	if Symbols.kind(value).is_empty(): b.size=box.size
	return b

func commit() -> void:
	chapter.model.save()
	chapter.checkpoint_feedback()
	if state.stage!=last_stage:
		var continuous=memory_stage(last_stage) and memory_stage(state.stage)
		if state.stage=="heartbeat" and not continuous: memory_births.assign([-100.0,-100.0,-100.0])
		last_stage=state.stage; stage_clock=0; hint=""
		if not continuous: audio.silence()
	rebuild()

func rebuild() -> void:
	for child in ui.get_children(): ui.remove_child(child); child.queue_free()
	recording_cards.clear()
	pulse_button=null
	var stage: String=state.stage
	var titles={"collect":"将声音分配到照片","align":"对齐三轨敲击声","overload":"","heartbeat":"","reveal":"","choose":"选择保留的记忆","resolved":"归档选择完毕"}
	var instruction={"collect":"找出与三张照片相符的录音\n先试听取名，再选中放入照片", "align":"让三行敲击落在同一拍\n只调下面两行，完成后点合听", "heartbeat":"跟随光圈节奏点击屏幕\n也可以使用空格键", "choose":"选一张记忆，点“放进封套”\n这次选择不会删除其他记忆"}
	if preload("res://scripts/ui/button_skin.gd").touch_ui(): instruction["heartbeat"]="跟随光圈节奏点击屏幕"
	if instruction.has(stage) and shown_instruction_stage!=stage:
		shown_instruction_stage=stage
		chapter.model.remember_event("climax",instruction[stage],"hint")
	if stage not in ["overload","heartbeat","reveal"]:
		txt("唱片的另一面",Rect2(76,40,630,32),16,D.MUTED)
		txt(titles.get(stage,""),Rect2(76,82,700,54),32)
	if instruction.has(stage) and hint.is_empty(): txt(instruction[stage],Rect2(880,48,320,90),19,D.MUTED)
	if stage=="collect":
		for i in range(3):
			var x=78+i*384
			row_text(["门外，铃被布带裹住", "跨过门槛，雨声留在身后", "店里，还有人没有离开"][i],Rect2(x,164,344,36),16,D.MUTED)
			var id=int(state.slots[i])
			var photo=button("",Rect2(x,205,344,158),func(): place(i))
			photo.accessibility_name="将选中的录音放入第 %d 张照片" % (i+1)
			photo.tooltip_text="点击照片放入已选录音"
			photo.set_meta("photo_slot",i)
			photo.set_meta("action_caption","放入录音" if id==-1 else S.TITLES[id])
			row_text("放入录音" if id==-1 else S.TITLES[id],Rect2(x+44,327,283,36),18,D.TEXT if id==-1 else D.PAPER)
		if selected>=0:
			var line="正在放入："+S.TITLES[selected]
			var heard=inspected_recording if inspected_recording>=0 else selected
			var heard_title=S.TITLES[heard] if state.named[heard] else "录音 %02d"%(heard+1)
			line+="　·　"+heard_title+" / "+S.SOUNDS[heard]
			row_text(line,Rect2(144,375,860,32),17,D.ACCENT)
			button("取消选中",Rect2(1046,371,144,40),func(): selected=-1; rebuild())
		elif inspected_recording>=0:
			row_text((S.TITLES[inspected_recording] if state.named[inspected_recording] else "录音 %02d"%(inspected_recording+1))+"  /  "+S.SOUNDS[inspected_recording],Rect2(144,375,1000,32),17,D.MUTED)
		for i in range(5):
			var x=78+i*227
			var card=button("",Rect2(x,419,204,152),func(): activate_recording(i))
			card.name="RecordingCard%d" % i
			card.accessibility_name=(S.TITLES[i]+"，点击选中") if state.named[i] else "录音 %02d，点击%s" % [i+1,"联想名字" if state.heard[i] else "试听"]
			card.tooltip_text="点击胶片选中，再点击上方照片放入" if state.named[i] else "点击胶片联想名字" if state.heard[i] else "点击胶片试听录音"
			card.set_meta("action_caption","联想 %02d"%(i+1))
			recording_cards.append(card)
			row_text("%02d"%(i+1),Rect2(x+16,427,46,20),13,D.MUTED)
			row_text(S.TITLES[i] if state.named[i] else "录音 %02d" % (i+1),Rect2(x+16,453,172,32),18)
			row_text("已选中" if selected==i else "选中这段" if state.named[i] else "联想 %02d" % (i+1) if state.heard[i] else "尚未试听",Rect2(x+16,520,125,48),16,D.ACCENT if selected==i else D.TEXT if state.heard[i] else D.MUTED)
			var preview=Action.new(); ui.add_child(preview)
			preview.text="试听"; preview.name="RecordingPreview%d" % i
			preview.set_meta("action_caption","试听 %02d"%(i+1))
			Symbols.configure(preview,"试听录音 %02d"%(i+1),Rect2(x+146,520,48,48),"play")
			preview.pressed.connect(func(): listen(i))
		var splice=button("接好这三段",Rect2(998,644,192,44),func():
			if not state.splice(): hint=state.error
			commit())
		splice.set_meta("primary_action",true)
		# Action paints its own plate. A second native stylebox leaves a mismatched
		# pale pill behind it and must never be layered on this control.
		splice.treatment="primary"
	elif stage=="align":
		txt("每段录音中均包含特征敲击声，请对齐声波",Rect2(257,555,620,32),18,D.MUTED)
		for i in range(3):
			row_text(["门外", "门槛", "店里"][i]+("\n偏移 %d 拍"%state.shifts[i]),Rect2(90,194+i*121,132,74),18)
			if i>0:
				button("← 提前",Rect2(920,207+i*121,104,48),func(): shift(i,-1))
				button("延后 →",Rect2(1032,207+i*121,104,48),func(): shift(i,1))
				var reset=button("返回",Rect2(1145,207+i*121,48,48),func(): shift(i,-int(state.shifts[i])))
				Symbols.configure(reset,"复原第 %d 轨"%(i+1),Rect2(1145,207+i*121,48,48),"undo")
			else: row_text("基准轨道（固定）",Rect2(920,207,273,48),18,D.MUTED)
		button("复原声轨",Rect2(78,563,152,48),func(): state.shifts=[0,0,0]; commit())
		button("听三段敲击",Rect2(362,644,192,44),func(): audio.alignment(state.shifts))
		button("放下唱针，合听",Rect2(998,644,192,44),func():
			if not state.combine(): hint=state.error
			commit())
	elif stage=="heartbeat":
		pulse_button=button("",Rect2(76,170,1128,415),heartbeat_tap)
		pulse_button.focus_mode=Control.FOCUS_NONE
		pulse_button.tooltip_text="跟着微光点击" if preload("res://scripts/ui/button_skin.gd").touch_ui() else "跟着微光点击，也可以按空格"
	elif stage in ["choose","resolved"]:
		for i in range(3):
			var x=118+i*355
			txt(S.MEMORIES[i],Rect2(x+12,421,294,75),22)
			var keep_button=button("放进封套" if stage=="choose" else "已留存" if state.choice==i else "留在桌上",Rect2(x,524,310,56),func(): keep(i))
			keep_button.disabled=stage=="resolved"
		if stage=="resolved": button("带着它收好唱片",Rect2(900,641,312,50),func(): chapter.show("ending" if chapter.model.has("filed") else "file"))
	# Low-profile persistent exits, including during the performance.
	button("返回柜台",Rect2(78,642,48,48) if stage=="collect" else Rect2(66,641,230,50),func(): chapter.show("room"))
	var notes_box=Rect2(326,641,230,50) if stage in ["overload","heartbeat","reveal"] else Rect2(798,48,48,48)
	button("调查记录",notes_box,func(): chapter.show("notes"))
	button("开启声音" if chapter.host.audio.muted else "关闭声音",Rect2(930,642,48,48) if stage in ["collect","align"] else Rect2(630,641,240,50),func():
		chapter.host.audio.set_mute(not chapter.host.audio.muted); chapter.persist(); rebuild())
	if stage in ["overload","heartbeat","reveal"]:
		button("继续" if paused else "暂停",Rect2(1100,641,116,50),toggle_pause)
	if not hint.is_empty(): txt(hint,Rect2(880,48,320,96),18,D.ACCENT)
	if paused:
		paused_label=txt("已暂停，进度已保存",Rect2(430,274,420,50),28)
		paused_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		paused_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		button("继续这段记忆",Rect2(475,356,330,66),toggle_pause)
	# Modal sheet must also cover the navigation controls created above.
	if stage=="collect" and naming_id>=0: naming_ui()
	queue_redraw()

func activate_recording(id: int) -> void:
	if not state.heard[id]: listen(id)
	else: select(id)

func select(id: int) -> void:
	inspected_recording=id
	if not state.heard[id]: hint="先试听这段录音，再给它写名字"; rebuild(); return
	if not state.named[id]: naming_id=id; naming_feedback=""; rebuild(); return
	if selected==id: selected=-1; hint="已取消选择"; chapter.host.audio.action("memory_undo"); rebuild(); return
	selected=id; chapter.host.audio.action("memory_select"); hint="已选中“%s”，点击对应照片下方的空位" % S.TITLES[id]; rebuild()

func naming_ui() -> void:
	# Keyboard focus stays on the association sheet until it is closed.
	for control in ui.get_children():
		if control is Button: control.focus_mode=Control.FOCUS_NONE
	var veil=preload("res://scripts/ui/viewport_scrim.gd").new(); veil.host=chapter.host; veil.color=Color(0,0,0,.72)
	veil.mouse_filter=Control.MOUSE_FILTER_STOP; ui.add_child(veil)
	var sheet=Panel.new(); sheet.position=Vector2(315,157); sheet.size=Vector2(650,423)
	var style=StyleBoxFlat.new(); style.bg_color=D.INK; style.border_color=D.RULE; style.set_border_width_all(1)
	sheet.add_theme_stylebox_override("panel",style); sheet.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(sheet)
	txt("这段声音让你想到什么？",Rect2(349,181,580,40),27)
	txt(S.SOUNDS[naming_id],Rect2(349,231,575,56),18,D.MUTED)
	if not naming_feedback.is_empty(): txt(naming_feedback,Rect2(349,282,575,28),17,D.ACCENT)
	for option in range(5):
		var x=349+(option%2)*289
		var y=317+(option/2)*62
		var choice=button(S.TITLES[option],Rect2(x,y,270,48),func(): name_recording(option))
		if option==0 and not preload("res://scripts/ui/button_skin.gd").touch_ui(): choice.grab_focus()
	button("再听一遍",Rect2(349,520,240,42),func(): audio.preview(naming_id))
	button("返回录音",Rect2(676,520,240,42),func(): naming_id=-1; rebuild())

func name_recording(title_id: int) -> void:
	if not state.remember(naming_id,title_id):
		naming_feedback=state.error; rebuild(); return
	chapter.host.audio.action("memory_place")
	chapter.model.remember_event("climax","试听 %02d 联想到“%s”" % [naming_id+1,S.TITLES[naming_id]])
	selected=-1
	hint="已记下“%s”，现在可以放到照片下面" % S.TITLES[naming_id]
	naming_id=-1; naming_feedback=""; commit()

func listen(id: int) -> void:
	inspected_recording=id
	state.listen(id); audio.preview(id); hint="听完可以点“联想 %02d”，把名字记下来" % (id+1) if not state.named[id] else "已重新播放“%s”" % S.TITLES[id]; commit()

func place(slot: int) -> void:
	if selected==-1: hint="请先点击选择下方的一段录音"; rebuild(); return
	if not state.place(selected,slot): hint=state.error
	else:
		chapter.host.audio.action("memory_place")
		chapter.model.remember_event("climax","将“%s”放在第 %d 张照片下" % [S.TITLES[selected],slot+1])
		hint=""; selected=-1
	commit()

func shift(id: int, amount: int) -> void:
	var before=state.shifts[id]
	state.shift_track(id,amount); hint=""
	if state.shifts[id]!=before:
		if audio.active!="align": chapter.host.audio.action("track_shift")
		chapter.model.remember_event("climax","第 %d 条声轨从 %d 移到 %d" % [id+1,before,state.shifts[id]])
	if audio.active=="align": audio.alignment(state.shifts)
	commit()

func heartbeat_tap() -> void:
	if paused or clock-last_tap<.65: return
	last_tap=clock
	if state.tap():
		remember_exposure()
		chapter.model.remember_event("climax","跟随微光点击 %d / 3" % state.taps)
		ripple_origin=get_local_mouse_position()
		if not Rect2(76,170,1128,415).has_point(ripple_origin): ripple_origin=Vector2(640,366)
		pulse_age=0; commit()

func keep(id: int) -> void:
	if state.keep(id):
		chapter.host.audio.action("memory_keep")
		chapter.model.notes["kept_memory"]=S.MEMORIES[id]
		chapter.model.flags["climax_done"]=true
		if chapter.model.has("filed"): chapter.model.notes["filed"]="唱片与一张记忆收进封套："+S.MEMORIES[id]
		commit()

func toggle_pause() -> void:
	paused=not paused; resume_required=false
	audio.set_paused(paused); chapter.persist(); rebuild()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		drag_track=-1; drag_pointer=-2
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and not capture_mode and is_instance_valid(audio):
		if state.stage in ["overload","heartbeat","reveal"] and not paused: toggle_pause()

func _input(event: InputEvent) -> void:
	if chapter.review_active or chapter.controls_teaching: return
	if not is_visible_in_tree(): return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			if naming_id>=0: naming_id=-1; naming_feedback=""; rebuild()
			elif state.stage in ["overload","heartbeat","reveal"]: toggle_pause()
			else: chapter.show("room")
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_SPACE and state.stage=="heartbeat":
			heartbeat_tap(); get_viewport().set_input_as_handled()
	if state.stage!="align": return
	# Mouse-emulated touch and native pointer share the same physical strip gesture.
	var pointer_down_event=(event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT) or event is InputEventScreenTouch
	if pointer_down_event:
		var at=get_global_transform_with_canvas().affine_inverse()*event.position
		var pointer=event.index if event is InputEventScreenTouch else -1
		if event is InputEventScreenTouch and event.canceled:
			if pointer==drag_pointer: drag_track=-1; drag_pointer=-2
			return
		if event.pressed:
			if drag_track!=-1: return
			for i in [1,2]:
				if Rect2(246,190+i*121,646,84).has_point(at):
					drag_track=i; drag_pointer=pointer; drag_start=at; get_viewport().set_input_as_handled(); return
		elif drag_track!=-1 and pointer==drag_pointer:
			var amount=roundi((at.x-drag_start.x)/74)
			if amount!=0: shift(drag_track,amount)
			drag_track=-1; drag_pointer=-2; get_viewport().set_input_as_handled()
	elif drag_track!=-1 and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if last_bounds!=chapter.host.content_bounds: last_bounds=chapter.host.content_bounds; queue_redraw()
	if paused or capture_mode: return
	clock+=delta; stage_clock+=delta; pulse_age+=delta
	match state.stage:
		"overload":
			if stage_clock<26.5: audio.overload(stage_clock)
			else: audio.silence()
			if stage_clock>=28:
				state.reach_heartbeat(); commit()
		"heartbeat": audio.heartbeat()
		"reveal":
			audio.heartbeat()
			if stage_clock>=9: state.reveal_finished(); commit()
	queue_redraw()

func text_draw(value: String, at: Vector2, font_size: int=20, color: Color=D.TEXT, opacity: float=1.0) -> void:
	var key=state.stage+value
	if value.length()>2 and not reviewed_drawn.has(key):
		reviewed_drawn[key]=true
		chapter.rewind.read_text(chapter.view,value)
	pixel_captions.append({"at":at,"value":value,"font_size":font_size,"color":color,"opacity":opacity})

func strip(r: Rect2, light: bool=false, opacity: float=1.0) -> void:
	draw_rect(Rect2(r.position+Vector2(3,6),r.size),Color(0,0,0,.35*opacity))
	draw_rect(r,Color(Color("#d0bd97") if light else Color("#302c25"),opacity))
	for x in range(int(r.position.x)+8,int(r.end.x)-6,22):
		for y in [r.position.y+5,r.end.y-11]: draw_rect(Rect2(x,y,12,6),Color("#0c1415",opacity))

func film(i: int, r: Rect2, developed: float=1, opacity: float=1.0) -> void:
	strip(r,true,opacity)
	var inside=Rect2(r.position+Vector2(13,19),r.size-Vector2(26,39))
	# Evidence is ordered outside / threshold / shop. Later recollections have
	# their own outside / hot water / collection tag order; do not swap those.
	var evidence=state==chapter.model.climax and state.stage=="collect"
	var tex=(PHOTO if i==0 else MEMORY if i==1 else ROOM) if evidence else (PHOTO if i==0 else ROOM if i==1 else MEMORY)
	var texture_size=tex.get_size()
	var scale_to_fill=maxf(inside.size.x/texture_size.x,inside.size.y/texture_size.y)
	var source_size=inside.size/scale_to_fill
	draw_texture_rect_region(tex,inside,Rect2((texture_size-source_size)*.5,source_size),Color(developed,developed,developed,opacity))
	if (evidence and i==0) or (not evidence and i==2):
		draw_rect(inside,Color("#151c1c",.35*opacity))
		draw_texture_rect(TIED_BELL if evidence else BELL,Rect2(inside.get_center()-Vector2(18,51),Vector2(37,102)),false,Color(developed,developed,developed,opacity))

func vinyl(c: Vector2, radius: float, angle: float, alpha: float=1) -> void:
	draw_circle(c,radius,Color("#080d0f",alpha))
	for r in range(24,int(radius),9): draw_arc(c,r,0,TAU,90,Color(.24,.31,.30,alpha*.55),1,true)
	draw_circle(c,radius*.23,Color("#b6a178",alpha))
	draw_circle(c,4,Color("#0a1113",alpha))
	draw_arc(c,radius*.83,angle,angle+.65,24,Color(.74,.78,.69,alpha*.35),2,true)
	draw_line(c+Vector2.from_angle(angle)*radius*.07,c+Vector2.from_angle(angle)*radius*.18,Color("#323c37",alpha),3,true)

func orbit_frame(index: int, progress: float=1.0) -> Rect2:
	var size=(ORBIT_PHOTO_SIZE if index<3 else ORBIT_CAPTION_SIZE)*lerpf(.7,1,progress)
	return Rect2(ORBIT_CENTERS[index]-size*.5,size)

func _draw() -> void:
	pixel_captions.clear()
	if state==null: return
	var bounds: Rect2=chapter.host.content_bounds
	draw_rect(bounds.grow(1500),Color("#10191b"))
	var stage: String=state.stage
	var reduced: bool=chapter.host.preferences.reduced_motion
	if stage in ["collect","align","choose","resolved"]:
		# Faint concentric grooves carry the turntable material across the workspace.
		for i in range(12): draw_arc(Vector2(1312,408),210+i*28,1.8,4.7,75,Color(.29,.34,.32,.12),1,true)
		draw_line(Vector2(76,140),Vector2(1204,140),D.RULE.darkened(.3),1,true)
	if stage=="collect":
		for i in range(3):
			var x=78+i*384
			film(i,Rect2(x,205,344,122))
			var filled=int(state.slots[i])>=0
			var tray=StyleBoxFlat.new(); tray.bg_color=Color(D.PAPER,.08) if filled else D.SURFACE
			tray.corner_radius_bottom_left=10; tray.corner_radius_bottom_right=10
			draw_style_box(tray,Rect2(x,327,344,36))
			Symbols.paint(self,Vector2(x+23,345),"check" if filled else "plus",D.ACCENT if filled else D.TEXT)
			if selected>=0: draw_rect(Rect2(x,205,344,158),Color(D.ACCENT,.7),false,1.5,true)
		if selected>=0 or inspected_recording>=0:
			draw_line(Vector2(126,379),Vector2(126,403),D.ACCENT,2,true)
		for i in range(5):
			var r=Rect2(78+i*227,419,204,152)
			var hovered=not preload("res://scripts/ui/button_skin.gd").touch_ui() and i<recording_cards.size() and (recording_cards[i].is_hovered() or recording_cards[i].has_focus())
			var skin=StyleBoxFlat.new(); skin.set_corner_radius_all(12)
			skin.bg_color=D.SURFACE.lightened(.035) if selected!=i else Color("#354039")
			skin.border_color=D.ACCENT if selected==i else Color(D.PAPER,.4) if hovered else Color(D.PAPER,.17)
			skin.set_border_width_all(2 if selected==i else 1)
			draw_style_box(skin,r)
			# A small waveform identifies audio; full descriptions live in the inspection line.
			for j in range(33):
				var h=3+absf(sin(j*1.7+i)*cos(j*.37+i*.8))*10
				var p=r.position+Vector2(16+j*5.3,82)
				draw_line(p-Vector2(0,h),p+Vector2(0,h),Color(D.PAPER,.55 if state.heard[i] else .19),1.4,true)
			if selected==i:
				preload("res://scripts/ui/icon_atlas.gd").paint(self,r.position+Vector2(180,22),"circle_fill",D.ACCENT,19)
				preload("res://scripts/ui/icon_atlas.gd").paint(self,r.position+Vector2(180,22),"check",D.PAPER_INK,24)
	elif stage=="align":
		for tick in range(8):
			var x=284+tick*74
			draw_line(Vector2(x,182),Vector2(x,526),Color(.58,.59,.50,.22),1,true)
		for i in range(3):
			var y=194+i*121
			strip(Rect2(254,y,630,74))
			for tick in range(8):
				var x=284+tick*74
				var major=state.pulse_positions(i).has(tick)
				for j in range(-7,8):
					var h=(26-abs(j)*2.8) if major else (3+sin(j*2.1+tick)*2)
					draw_line(Vector2(x+j*2,y+37-h),Vector2(x+j*2,y+37+h),D.PAPER if major else D.RULE,1.5,true)
			if i>0: text_draw("可左右拖动",Vector2(263,y+100),16,D.MUTED)
		for tick in range(8):
			if state.pulse_positions(0)==state.pulse_positions(1) and state.pulse_positions(0)==state.pulse_positions(2) and state.pulse_positions(0).has(tick):
				var x=284+tick*74
				draw_line(Vector2(x,186),Vector2(x,523),Color(D.ACCENT,.65),2,true)
	elif stage=="overload":
		var strength=clampf(stage_clock/24,0,1)
		var center=Vector2(640,355)
		var angle=0.4*stage_clock+stage_clock*stage_clock*.065 if not reduced else 0.0
		var enter=smoothstep(0,.9,stage_clock) if not reduced else 1.0
		vinyl(center,lerpf(80,240,enter),angle)
		if enter<1:
			for i in range(3):
				var start=Vector2(254,194+i*121)
				var end=center-Vector2(20,10)
				strip(Rect2(start.lerp(end,enter),Vector2(630,74).lerp(Vector2(40,20),enter)))
		var count=mini(12,1+int(stage_clock/1.8))
		for i in range(count):
			var offset=Vector2(sin(i*2.4),cos(i*1.7))*strength*(22 if reduced else 95)
			draw_arc(center+offset,110+i*17,angle*(1+i*.024),angle*(1+i*.024)+4.5,110,Color(.78,.77,.66,.12+strength*.16),1.5,true)
		if stage_clock>9 and stage_clock<26:
			var words=["怎么还没弄好", "你有没有在听", "先别走", "来不及了", "我记得吗", "再快一点"]
			for i in range(mini(6,int((stage_clock-7)/3))):
				var at=Vector2(93 if i%2==0 else 918,225+int(i/2)*117)
				text_draw(words[i],at,20,Color(.75,.72,.65,.6))
		if stage_clock<8: text_draw("起初，每一段都听得清",Vector2(467,595),23,D.TEXT)
		if stage_clock>=26.5: draw_rect(bounds.grow(1500),Color("#080d10"))
	elif stage in ["heartbeat","reveal"]:
		var phase=fposmod(clock,1.0)
		var pulse=exp(-phase*6)
		var c=Vector2(640,350)
		for radius in [146.0,155.0]: draw_arc(c,radius,0,TAU,128,Color(.75,.74,.64,.11),1,true)
		for i in range(6):
			var opacity=memory_opacity(i,"reveal",2.0,9.0)
			if opacity<=0: continue
			var index=i%3
			var frame=orbit_frame(i)
			if i<3:
				film(index,frame,1.0,opacity)
			else:
				strip(frame,true,opacity)
				text_draw(S.CAPTIONS[index],frame.position+Vector2(12,55),16,D.PAPER_INK,opacity)
		draw_circle(c,6+pulse*3,D.TEXT)
		draw_arc(c,45+(0 if reduced else phase*60),0,TAU,100,Color(.93,.94,.88,.13+.65*(1-phase)),2,true)
		if pulse_age<1.6:
			draw_arc(ripple_origin,18+pulse_age*(20 if reduced else 145),0,TAU,110,Color(1,1,.95,(1-pulse_age/1.6)*.7),2,true)
		if stage=="heartbeat" and state.taps==0: text_draw("点击屏幕继续显影记忆",Vector2(437,576),24)
	elif stage in ["choose","resolved"]:
		for i in range(3):
			var x=118+i*355
			film(i,Rect2(x,202,310,194))
			if stage=="resolved" and state.choice==i:
				draw_line(Vector2(x,399),Vector2(x+310,399),D.ACCENT,4,true)
		if stage=="resolved": text_draw("未选中的记忆依然完整保存在店内",Vector2(464,594),23,D.MUTED)
	if paused:
		draw_rect(bounds.grow(1500),Color(0,0,0,.8))
