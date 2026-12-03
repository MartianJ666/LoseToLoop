extends "res://scripts/ui/memory_climax.gd"
const T=preload("res://scripts/overload_state.gd")
const BENCH=preload("res://assets/art/native/bench.png")
const PAPER_TEX=preload("res://assets/art/native/parcel-paper.png")
const COPPER=Color("#a57b50")
const DARK_COPPER=Color("#49382b")
const NODES=[Vector2(315,233),Vector2(586,214),Vector2(238,443),Vector2(608,469),Vector2(358,351),Vector2(475,472),Vector2(451,564)]
const ARRIVAL=["午后，门口又放着一个包裹", "油纸干了，没有寄件人的名字", "细麻绳的结，和上次不一样"]
const AWAKENING=["唱针落下，第一个声音是雨", "灰尘落下，脚步远去，医院走廊里传来长鸣", "我修过的唱片，开始自己旋转", "失谐唱片行，就在这枚黑唱针里面", "我就是那枚唱针，一直在修复自己"]
var photo_back_visible: bool=false
var probe: bool=false
var held: bool=false
var hold_time: float=0
var grasp: int=-1
var grasp_at=Vector2.ZERO
var drag_at=Vector2.ZERO
var ring_angle: float=0
var accumulated_angle: float=0
var seam_clock: float=0
var lesson_open: bool=false
var story_line: Label
var stage_stamp: String=""
var controls: Array[Button]=[]
var doorbell: AudioStreamPlayer
var route_history: Array=[]
var inspected: int=-1
var route_choice: int=-1
var last_preview: int=-1
var ring_display: Array=[0.0,0.0,0.0]
var ring_target: Array=[0.0,0.0,0.0]
var hint_label: Label
var meter_label: Label
var scene_motion: float=0
var feedback_age: float=0
var reset_pending: bool=false
var knot_echo: int=-1
var knot_echo_age: float=1
var note_open: bool=false
var hold_source: String=""
var auto_hint: bool=false
var shown_instruction_key: String=""
var shown_lesson_stage: String=""

func _ready() -> void:
	name="OverloadChapter"; size=Vector2(1280,720); mouse_filter=Control.MOUSE_FILTER_IGNORE
	state=chapter.model.overload
	for i in range(3): ring_display[i]=float(state.rings[i]); ring_target[i]=float(state.rings[i])
	audio=Audio.new(); add_child(audio)
	doorbell=AudioStreamPlayer.new(); doorbell.stream=load("res://assets/audio/climax/bell.wav").duplicate()
	if doorbell.stream is AudioStreamWAV: doorbell.stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
	audio.level(doorbell,-10); add_child(doorbell)
	mount_native_captions()
	ui=Control.new(); ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(ui)
	last_stage=state.stage; stage_stamp=state.stage
	if state.stage in ["surge","threshold","heartbeat","develop","etch"]: paused=true; resume_required=true
	rebuild()

func commit() -> void:
	var changed=state.stage!=last_stage
	var continuous=changed and memory_stage(last_stage) and memory_stage(state.stage)
	var leaving_memories=changed and memory_stage(last_stage) and not memory_stage(state.stage)
	var outgoing: ImageTexture=null
	if changed and not continuous and not leaving_memories and not chapter.host.preferences.is_mobile() and DisplayServer.get_name()!="headless" and not chapter.host.preferences.reduced_motion:
		var frame=get_viewport().get_texture().get_image()
		if not frame.is_empty(): outgoing=ImageTexture.create_from_image(frame)
	chapter.model.save()
	chapter.checkpoint_feedback()
	if changed:
		if state.stage=="heartbeat" and not continuous: memory_births.assign([-100.0,-100.0,-100.0])
		last_stage=state.stage; stage_clock=0; seam_clock=0; hint=""
		if not continuous: audio.silence()
		grasp=-1; held=false; hold_time=0; probe=false; lesson_open=false
		inspected=-1; last_preview=-1; note_open=false; reset_pending=false; scene_motion=1
		if state.stage=="threshold":
			audio.level(doorbell,-10); doorbell.play()
	rebuild()
	if outgoing:
		var origin=get_global_transform_with_canvas()*Vector2(608,346)
		chapter.host.carry.carry(outgoing,origin,false,false,2 if state.stage=="needle" else 1)
	elif changed and not continuous and (leaving_memories or chapter.host.preferences.is_mobile()):
		chapter.host.carry.slide(chapter.host.overlay,false,chapter.host.preferences.reduced_motion)

func act(action: Callable) -> void:
	if paused or lesson_open or chapter.host.carry.busy: return
	var action_stage: String=state.stage
	var seal_step: int=state.seal_step
	var needle_was_taken: bool=state.needle_taken
	var result=action.call()
	if result is bool and not result: hint=state.error
	else:
		hint=""
		if action_stage=="seal":
			var sound=["seal_title","seal_disc","seal_lid","seal_rope"][mini(seal_step,3)]
			chapter.host.audio.action(sound,-18)
		elif action_stage=="contents": chapter.host.audio.action("workbench_unlock",-18)
		elif action_stage=="rings" and state.stage=="needle": chapter.host.audio.action("needle_mount",-18)
		elif action_stage=="needle" and state.needle_taken and not needle_was_taken: chapter.host.audio.action("needle_pick",-18)
		elif action_stage=="needle" and state.stage=="lake": chapter.host.audio.action("needle_mount",-18)
		elif action_stage=="lake" and state.stage=="awakening": chapter.host.audio.action("record_lower",-18)
		elif action_stage=="threshold": chapter.host.audio.action("record_stop" if state.stage=="retreat" else "record_continue",-18)
		elif action_stage=="retreat": chapter.host.audio.action("record_return" if state.stage=="threshold" else "record_continue",-18)
		elif action_stage=="routing" and state.stage=="etch": chapter.host.audio.action("routing_start",-18)
	feedback_age=0; auto_hint=false
	commit()

func nav(value: String, box: Rect2, action: Callable) -> Button:
	var b=button(value,box,action); controls.append(b)
	if not value.is_empty() and Symbols.kind(value).is_empty():
		# The drawn caption wraps independently of the native Button minimum size.
		b.autowrap_mode=TextServer.AUTOWRAP_OFF; b.size=box.size
	b.set_meta("action_key",state.stage+str(box.position)); return b

func stop_audio() -> void:
	super.stop_audio()
	if is_instance_valid(doorbell): doorbell.stop()

func return_to_shop() -> void:
	chapter.host.dispatch(func(): chapter.show("room"),get_global_transform_with_canvas()*Vector2(160,665))

func narrative(value: String) -> void:
	chapter.rewind.read_text("overload",value)
	story_line=txt(value,Rect2(174,544,932,77),28)
	story_line.configure("body","overload")
	story_line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	if not chapter.host.preferences.reduced_motion and stage_clock<.1:
		story_line.position.y+=12
		create_tween().tween_property(story_line,"position:y",544.0,.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func set_hint(value: String) -> void:
	hint=value
	feedback_age=0
	if is_instance_valid(hint_label):
		hint_label.text=Copy.wrap(Localization.tr_text(value),D.FONT,19,331,true)

func orbit_frame(index: int, progress: float=1.0) -> Rect2:
	var centers=[Vector2(640,205),Vector2(916,444),Vector2(364,444),Vector2(916,244),Vector2(640,550),Vector2(364,244)]
	var frame_size=(ORBIT_PHOTO_SIZE if index<3 else ORBIT_CAPTION_SIZE)*lerpf(.7,1,progress)
	return Rect2(centers[index]-frame_size*.5,frame_size)

func lesson_id() -> String:
	return "overload_"+state.stage

func rebuild() -> void:
	var focus=get_viewport().gui_get_focus_owner()
	var focus_key=focus.get_meta("action_key","") if is_instance_valid(focus) else ""
	for child in ui.get_children(): ui.remove_child(child); child.queue_free()
	controls.clear(); pulse_button=null; hint_label=null; meter_label=null
	var stage: String=state.stage
	var titles={"unwrap":"解开麻绳包装","contents":"调查照片与铜盒","rings":"对齐铜环导槽","needle":"安装唱针","lake":"空白母盘","threshold":"多轨记忆过载","retreat":"暂停播放","routing":"记忆导线分配","etch":"跟随心跳刻录","seal":"封装新唱片","waiting":"当前章节保存完毕"}
	if stage not in ["surge","heartbeat","develop"]:
		txt("主线后段  /  过载",Rect2(72,34,575,28),16,D.MUTED)
		if titles.has(stage): txt(titles[stage],Rect2(72,76,755,53),30)
	var instructions={"unwrap":"观察麻绳覆盖顺序\n优先拖动露在外面的绳头", "contents":"点击翻看照片背面凹槽\n点击右侧可查看母盒", "rings":"拖动铜环或点击左侧箭头\n使凹槽从顶部入口对齐到中心盒扣", "needle":"点击拿起左侧唱针\n拖动放入右侧唱头卡口", "lake":"母盘已就绪\n点击放下唱针开始试听", "threshold":"可选择拔出唱针暂停\n或点击让唱片继续旋转", "routing":"点击圆形接点，再选择导槽去向\n六段均需保留，内圈各容纳三段", "etch":"光圈经过上方刻痕时点一下\n完成三次，错过可等下一圈", "seal":["点击写下标题：过载","点击放入唱片","点击合上铜盖","点击系好麻绳"][mini(state.seal_step,3)], "heartbeat":"跟随光圈节奏点击屏幕\n也可以使用空格键"}
	var instruction_key=stage+str(state.seal_step if stage=="seal" else "")
	if preload("res://scripts/ui/button_skin.gd").touch_ui():
		instructions["heartbeat"]="跟随光圈节奏点击屏幕"
	if instructions.has(stage) and shown_instruction_key!=instruction_key:
		shown_instruction_key=instruction_key
		chapter.model.remember_event("overload",instructions[stage],"hint")
	if instructions.has(stage): txt(instructions[stage],Rect2(871,36,337,98),18,D.MUTED)
	match stage:
		"arrival":
			narrative(ARRIVAL[state.beat]); nav("拆开包裹" if state.beat==2 else "继续",Rect2(992,644,192,44),advance)
		"unwrap":
			for i in range(3):
				var b=nav(["往左拉绳头","往右拉绳头","往下退绳圈"][i],Rect2(936,300+i*56,192,44),func(): pull_rope(i,T.KNOT_DIR[i]))
				if T.KNOT_ORDER.find(i)<state.knot: b.disabled=true
			txt("已解开 %d / 3\n可直接拖动绳头或点上方按钮"%state.knot,Rect2(883,520,318,80),19,D.MUTED)
		"contents":
			nav("翻回正面" if photo_back_visible else "翻看照片背面",Rect2(212,500,192,44),flip_photo)
			nav("查看母盒",Rect2(936,572,192,44),func(): act(state.open_box))
			if photo_back_visible:
				txt("你修复的每一道沟槽，\n都是你不敢听的过去",Rect2(135,220,352,96),25,D.PAPER_INK)
				txt("照片背面压痕：\n凹槽长度为外环 2 格、中环 3 格、内环 2 格",Rect2(132,344,359,99),19,D.PAPER_INK)
			# Photograph and mother box can be touched directly.
			var p=nav("",Rect2(108,165,395,313),flip_photo); p.accessibility_name="翻看照片"; p.tooltip_text="点击照片翻面"
			var c=nav("",Rect2(643,209,302,302),func(): act(state.open_box)); c.accessibility_name="查看母盒"
		"rings":
			for i in range(3):
				row_text(["外环","中环","内环"][i],Rect2(78,217+i*99,96,44),20)
				nav("←",Rect2(185,217+i*99,48,44),func(): turn(i,-1))
				nav("→",Rect2(249,217+i*99,48,44),func(): turn(i,1))
			txt("外环/中环/内环均可旋转\n圆点为入口，凹槽为出口",Rect2(891,320,310,93),21)
			nav("收起照片" if note_open else "翻看压痕",Rect2(936,440,192,44),func(): note_open=not note_open; rebuild())
			nav("试开盒扣",Rect2(936,556,192,44),func(): act(state.release_lid))
		"needle":
			nav("拿起黑唱针" if not state.needle_taken else "唱针已拿起",Rect2(219,472,144,44),func(): act(state.take_needle))
			nav("放入唱头卡口",Rect2(936,472,144,44),func(): act(state.mount))
			narrative("举到灯下，唱针里映出的不是我的倒影")
		"lake":
			narrative("没有沟槽的母盘，像一面黑色的湖")
			nav("放下唱针",Rect2(992,644,192,44),func(): act(state.lower))
		"awakening":
			narrative(AWAKENING[state.beat]); nav("继续",Rect2(992,644,192,44),advance)
		"threshold":
			narrative("所有这些我同时发声，我反而听不见自己了")
			txt("雨里的孩子，攥着唱针断掉的唱片，看车消失在路口",Rect2(172,385,932,45),22)
			nav("拔出唱针",Rect2(231,456,144,44),func(): act(state.stop_turntable))
			nav("让唱片继续转",Rect2(855,456,144,44),func(): act(state.continue_record))
		"retreat":
			narrative("唱针抬起了，雨里的孩子却没有消失")
			nav("回到转盘前",Rect2(992,644,192,44),func(): act(state.return_to_choice))
		"heartbeat":
			pulse_button=nav("",Rect2(82,164,1112,441),heartbeat_tap)
			pulse_button.focus_mode=Control.FOCUS_NONE
		"routing": routing_ui()
		"etch":
			var hold=nav("光圈到刻痕时，点一下",Rect2(936,348,192,44),try_etch)
			hold.tooltip_text="每圈只需点一下，错过可等下一圈，已刻进度保留"
			meter_label=txt("已刻录 %d / 3"%state.pressed_beats,Rect2(882,459,290,54),26)
			var hold_hint="看光圈到达上方金色刻痕时，点盘沿或按钮"
			txt(hold_hint+"\n错过不用重来，已刻好的记忆会保留",Rect2(882,520,306,98),18,D.MUTED)
		"seal":
			nav(["写下标题：过载","放入唱片","合上铜盖","系好麻绳"][mini(state.seal_step,3)],Rect2(936,356,192,44),func(): act(func(): return state.seal(state.seal_step)))
			var target=Rect2(167,194,268,261) if state.seal_step<2 else Rect2(456,191,316,316)
			var physical=nav("",target,func(): act(func(): return state.seal(state.seal_step))); physical.accessibility_name="完成当前封盒动作"
			narrative(["六段记忆均已完整保留在唱片中", "唱片封面标题已标记为：过载", "唱片已装回铜盒内", "铜盖已经合上"][mini(state.seal_step,3)])
		"waiting":
			narrative("母盒已经封好，留在柜台上。门边的身影还在。")
			txt("柜台上还留着唱针最后的一点嗡鸣",Rect2(422,475,584,46),21,D.MUTED)
			nav("走向店门",Rect2(992,644,192,44),func(): chapter.show("door"))
	if stage not in ["arrival","awakening","waiting"]:
		nav("回到唱片行",Rect2(63,643,226,51),return_to_shop)
	nav("调查记录",Rect2(554,80,166,45),func(): chapter.show("notes"))
	if stage in ["surge","heartbeat","develop","threshold","routing","etch"]:
		nav("开启声音" if chapter.host.audio.muted else "关闭声音",Rect2(664,643,215,51),func(): chapter.host.audio.set_mute(not chapter.host.audio.muted); chapter.persist(); rebuild())
	if stage in ["surge","threshold","heartbeat","develop","etch"]: nav("继续" if paused else "暂停",Rect2(1100,643,110,51),toggle_pause)
	if stage in ["unwrap","rings","routing","etch"]:
		nav("操作说明",Rect2(734,80,96,44) if stage=="routing" else Rect2(326,644,192,44),open_lesson)
		if stage in ["rings","routing"] and not chapter.model.tutorials.has(lesson_id()): lesson_open=true
	hint_label=txt(hint,Rect2(871,148,337,88 if stage=="routing" else 148),19,D.ACCENT)
	if (stage=="rings" and note_open) or lesson_open: hint_label.visible=false
	if paused:
		var pause_caption=txt("已暂停，进度已保存",Rect2(420,268,440,60),28)
		pause_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		pause_caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		nav("继续这段记忆",Rect2(544,376,192,44),toggle_pause)
	if lesson_open: lesson_ui()
	elif not focus_key.is_empty():
		for b in controls:
			if b.get_meta("action_key","")==focus_key and not b.disabled: b.grab_focus(); break
	queue_redraw()

func open_lesson() -> void:
	shown_lesson_stage=""; lesson_open=true; held=false; hold_time=0; rebuild()

func lesson_ui() -> void:
	# The first-use slip names actual actions; reopening does not solve the puzzle.
	for b in controls: b.disabled=true
	var scrim=preload("res://scripts/ui/viewport_scrim.gd").new(); scrim.host=chapter.host; scrim.color=Color(0,0,0,.18); scrim.mouse_filter=Control.MOUSE_FILTER_STOP; ui.add_child(scrim)
	var paper=ColorRect.new(); paper.color=D.PAPER; paper.position=Vector2(850,151); paper.size=Vector2(358,462); paper.mouse_filter=Control.MOUSE_FILTER_IGNORE; ui.add_child(paper)
	var help={"unwrap":["解开外层绳结", "观察哪根绳头露在最外层，沿绳头方向向外拖动。\n拉错不会重置已解开的绳结。\n也可以直接点击右侧按钮操作。"], "rings":["对齐铜环凹槽", "拖动三圈铜环，或使用左侧微调箭头。\n圆点为入口，凹槽为出口。\n相邻铜环的出口需与入口对齐连通。"], "routing":["导通全部六段记忆", "先点击接点，再选择要接到的目标。\n点击“试听刻录”检查是否存在死循环。\n两条内圈各需正好容纳三段记忆。"], "etch":["跟着心跳落针", "每圈光圈经过顶部金色刻痕时，点一次盘沿或右侧按钮。\n也可按空格键。\n错过可以等下一圈，已刻进度会保留。"]}
	if preload("res://scripts/ui/button_skin.gd").touch_ui():
		help.etch[1]="光圈经过顶部金色刻痕时，点一次盘沿或右侧按钮。\n错过可等下一圈，已刻进度会保留。"
	var entry: Array=help.get(state.stage,["继续操作", "按照右上角说明操作"])
	chapter.rewind.read_text("overload",entry[0]+"\n"+entry[1])
	if shown_lesson_stage!=state.stage:
		shown_lesson_stage=state.stage
		chapter.model.remember_event("overload",entry[0]+"\n"+entry[1],"hint")
	txt("操作指引",Rect2(877,172,291,32),16,D.PAPER_INK)
	txt(entry[0],Rect2(877,218,299,89),26,D.PAPER_INK)
	txt(entry[1],Rect2(877,323,299,180),20,D.PAPER_INK)
	var b=button("开始操作",Rect2(920,538,192,44),func():
		chapter.model.tutorials[lesson_id()]=1; lesson_open=false; commit())
	for color_key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(color_key,D.TEXT)
	if not preload("res://scripts/ui/button_skin.gd").touch_ui(): b.grab_focus()

func advance() -> void:
	if stage_clock<.6: return
	act(state.advance_story)
	stage_clock=0

func flip_photo() -> void:
	photo_back_visible=not photo_back_visible
	if photo_back_visible:
		state.inspect_photo()
		chapter.rewind.read_text("overload","你修复的每一道沟槽，\n都是你不敢听的过去\n照片背面压痕：\n凹槽长度为外环 2 格、中环 3 格、内环 2 格")
	scene_motion=1
	commit()

func turn(id: int, amount: int) -> void:
	var before=state.rings[id]
	act(func(): state.turn_ring(id,amount))
	if state.rings[id]!=before:
		chapter.host.audio.action("ring_turn",-18)
		chapter.model.remember_event("overload","%s从 %d 转到 %d 格" % [["外环","中环","内环"][id],before,state.rings[id]])
	ring_target[id]+=amount
	if chapter.host.preferences.reduced_motion: ring_display[id]=ring_target[id]
	var joined=connected_rings()
	set_hint("三圈铜环均已对齐连通，点击“试开盒扣”" if joined==3 else "外环已对齐，请旋转中环使入口对齐外环出口" if joined==1 else "外环与中环已对齐，请旋转内环连通中心" if joined==2 else "请从最顶部的入口开始，由外向内对齐凹槽")

func connected_rings() -> int:
	var port=0; var count=0
	for i in range(3):
		if int(state.rings[i])!=port: break
		count+=1; port=posmod(port+T.RING_SPANS[i],8)
	return count

func pull_rope(id: int, movement: Vector2) -> void:
	var before=state.knot
	act(func(): return state.pull(id,movement))
	if state.knot>before:
		chapter.host.audio.action("knot_release",-18)
		chapter.model.remember_event("overload","解开第 %d 根绳头，已完成 %d / 3" % [id+1,state.knot])
		knot_echo=id; knot_echo_age=0
		if state.stage=="unwrap": set_hint("当前绳结已解开，请继续解开下一根绳头")

func routing_ui() -> void:
	var result=T.analyse(state.routes)
	for i in range(6):
		var p: Vector2=NODES[i]
		var node=nav("",Rect2(p-Vector2(32,32),Vector2(64,64)),func(): change_route(i))
		node.accessibility_name=T.NAMES[i]
		var x=916; var y=300+i*48
		var item=nav("%02d  %s"%[i+1,T.NAMES[i]],Rect2(x,y,240,44),func(): inspect_route(i))
		item.alignment=HORIZONTAL_ALIGNMENT_LEFT
		item.add_theme_font_size_override("font_size",19)
		if inspected==i: item.add_theme_color_override("font_color",D.ACCENT)
		item.tooltip_text=""
	if route_choice>=0:
		for candidate in range(3):
			var dest=int(T.NEXT[route_choice][candidate])
			var pick=nav("接到"+("唱针" if dest==6 else "%02d"%(dest+1)),Rect2(876+candidate*112,244,96,44),func(): commit_route(route_choice,candidate))
			pick.tooltip_text="确认这个去向，其他接点保持不变"
	var loads: Array=result.loads
	var capacity="内圈 A：%d / 3   内圈 B：%d / 3"%[loads[0],loads[1]]
	if loads[0]>3 or loads[1]>3: capacity="内圈 %s 超出 %d 段"%["A" if loads[0]>3 else "B",maxi(loads[0],loads[1])-3]
	row_text(capacity,Rect2(871,596,337,30),19,D.RUST if loads[0]>3 or loads[1]>3 else D.TEXT)
	if hint.is_empty(): hint="点击右侧记忆名称\n可试听并查看连线路径"
	nav("撤销转动",Rect2(64,564,144,44),undo_route).disabled=route_history.is_empty()
	nav("确认复原" if reset_pending else "复原刻线",Rect2(642,564,144,44),reset_routes)
	nav("试听刻录",Rect2(344,644,192,44),audition_routes)
	nav("开始重新刻录",Rect2(992,644,192,44),func(): act(state.test_routes))

func change_route(id: int) -> void:
	route_choice=id; inspected=id; rebuild()

func commit_route(id: int, choice: int) -> void:
	if choice==int(state.routes[id]): route_choice=-1; rebuild(); return
	chapter.host.audio.action("route_connect",-18)
	chapter.model.remember_event("overload","%02d %s，切换连线去向" % [id+1,T.NAMES[id]])
	route_history.append(state.routes.duplicate())
	if route_history.size()>30: route_history.pop_front()
	state.routes[id]=choice; route_choice=-1; inspected=id; probe=true; seam_clock=0; reset_pending=false
	audio.silence(); last_preview=-1; auto_hint=false; feedback_age=0
	hint="%02d 已改接至 %s\n点击右侧记忆可单独查看路径"%[id+1,"唱针中心" if T.NEXT[id][state.routes[id]]==6 else "%02d 号接点"%(T.NEXT[id][state.routes[id]]+1)]
	commit()

func undo_route() -> void:
	if route_history.is_empty(): return
	chapter.host.audio.action("route_undo",-18)
	state.routes=route_history.pop_back(); inspected=-1; probe=false; reset_pending=false
	audio.silence(); hint="已撤销上一次接点调整"; commit()

func reset_routes() -> void:
	if not reset_pending: reset_pending=true; hint="再次点击“确认复原”将重置所有连线，可撤销"; rebuild(); return
	chapter.host.audio.action("route_undo",-18)
	route_history.append(state.routes.duplicate()); state.routes=[0,0,0,0,0,0]
	reset_pending=false; inspected=-1; probe=false; audio.silence(); hint="连线已重置为初始状态，可点击撤销恢复"; commit()

func inspect_route(id: int) -> void:
	inspected=id; probe=true; seam_clock=0; reset_pending=false; auto_hint=false; feedback_age=0
	var result=T.analyse(state.routes)
	var path: Array=result.paths[id]; var labels=PackedStringArray()
	for n in path: labels.append("针" if n==6 else "%02d"%(n+1))
	if result.loops.has(id):
		var loop=T.NEXT[path.back()][state.routes[path.back()]]; labels.append("%02d"%(loop+1))
		hint="%s\n检测到死循环（绕回 %02d 号），请调整该循环上的接点"%[" → ".join(labels),loop+1]
	else: hint="%s\n本段路线正常，已顺利连接至唱针中心"%" → ".join(labels)
	audio.silence(); audio.active="route_single"; last_preview=id
	var p: AudioStreamPlayer=audio.layers[[0,5,2,6,3,4][id]]; p.pitch_scale=1; audio.level(p,-9); p.play()
	rebuild()

func audition_routes() -> void:
	if lesson_open: return
	probe=true; seam_clock=0
	inspected=-1; last_preview=-1; reset_pending=false; auto_hint=false; feedback_age=0
	var result=T.analyse(state.routes)
	hint="六段路线均已连通且分配均衡（各 3 段），可开始刻录" if result.ok else "存在 %d 段未连通至唱针（闭环循环）\n请点击右侧记忆排查绕回的节点"%result.loops.size() if not result.loops.is_empty() else "内圈 %s 承载超额\n（当前 %d 段，上限 3 段）\n请调整接点分流到另一条内圈"%["A" if result.loads[0]>3 else "B",maxi(result.loads[0],result.loads[1])]
	audio.silence(); audio.active="routing"
	# The process callback really schedules the six sounds, rather than starting
	# six streams at different seek offsets on the same frame.
	rebuild()

func heartbeat_tap() -> void:
	if paused or lesson_open or clock-last_tap<.65: return
	last_tap=clock
	if state.tap():
		remember_exposure()
		chapter.model.remember_event("overload","跟随心跳点击 %d / 3" % state.taps)
		ripple_origin=get_local_mouse_position(); pulse_age=0; commit()

func toggle_pause() -> void:
	paused=not paused; resume_required=false; held=false; hold_time=0
	audio.set_paused(paused); chapter.persist(); rebuild()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		held=false; hold_time=0; grasp=-1
		if is_instance_valid(doorbell): doorbell.stop()
		if is_instance_valid(audio) and state.stage in ["surge","threshold","heartbeat","develop","etch"] and not paused: toggle_pause()
		elif is_instance_valid(audio): audio.silence()

func _input(event: InputEvent) -> void:
	if chapter.review_active or chapter.controls_teaching: return
	if not is_visible_in_tree() or chapter.host.carry.busy: return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if lesson_open: lesson_open=false; chapter.model.tutorials[lesson_id()]=1; commit()
		elif state.stage in ["surge","threshold","heartbeat","develop","etch"]: toggle_pause()
		else: return_to_shop()
		get_viewport().set_input_as_handled(); return
	if paused or lesson_open: return
	if event is InputEventKey and event.keycode==KEY_SPACE and not event.echo:
		if state.stage=="etch":
			if event.pressed: try_etch()
			get_viewport().set_input_as_handled()
		elif event.pressed and state.stage=="heartbeat": heartbeat_tap(); get_viewport().set_input_as_handled()
		elif event.pressed and state.stage in ["arrival","awakening"]: advance(); get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var at=get_global_transform_with_canvas().affine_inverse()*event.position
		if event.pressed:
			grasp_at=at; drag_at=at
			if state.stage=="unwrap":
				for i in range(3):
					if at.distance_to(knot_end(i))<40: grasp=i
			elif state.stage=="rings":
				var radius=at.distance_to(Vector2(608,346))
				for i in range(3):
					if absf(radius-(174-i*46))<21: grasp=i; ring_angle=(at-Vector2(608,346)).angle(); accumulated_angle=0
			elif state.stage=="needle" and not state.needle_taken and Rect2(180,246,283,181).has_point(at): grasp=8; state.take_needle(); chapter.host.audio.action("needle_pick",-18); commit(); grasp=8
			elif state.stage=="etch":
				var radius=at.distance_to(Vector2(477,345))
				if radius>162 and radius<234: try_etch()
				if radius<=162: set_hint("点击唱片外沿或右侧按钮，盘心不参与刻录")
		else:
			if state.stage=="unwrap" and grasp in [0,1,2]: pull_rope(grasp,at-grasp_at)
			elif state.stage=="needle" and grasp==8 and Rect2(808,249,289,193).has_point(at):
				act(state.mount)
				if state.stage!="needle": chapter.model.remember_event("overload","将黑唱针装入唱头卡口")
			grasp=-1; held=false; hold_time=0
	if event is InputEventMouseMotion:
		var at=get_global_transform_with_canvas().affine_inverse()*event.position
		drag_at=at
		if state.stage=="rings" and grasp in [0,1,2]:
			var angle=(at-Vector2(608,346)).angle()
			accumulated_angle+=wrapf(angle-ring_angle,-PI,PI); ring_angle=angle
			var steps=int((absf(accumulated_angle)+.00001)/(TAU/8))*int(signf(accumulated_angle))
			if steps!=0:
				turn(grasp,steps); accumulated_angle-=steps*(TAU/8)
		if held and state.stage=="etch" and hold_source=="rim":
			var radius=at.distance_to(Vector2(477,345))
			if radius<155 or radius>245: held=false; hold_time=0

func _process(delta: float) -> void:
	if is_instance_valid(doorbell): audio.level(doorbell,-10)
	if paused or capture_mode or lesson_open: return
	clock+=delta; stage_clock+=delta; pulse_age+=delta; seam_clock+=delta; feedback_age+=delta; knot_echo_age+=delta
	scene_motion=maxf(0,scene_motion-delta/ .36)
	for i in range(3): ring_display[i]=lerpf(ring_display[i],ring_target[i],1-exp(-delta*20))
	match state.stage:
		"surge":
			if stage_clock<26.5: audio.overload(stage_clock)
			else: audio.silence()
			if stage_clock>=28: state.surge_finished(); commit()
		"threshold": audio.heartbeat()
		"heartbeat": audio.heartbeat()
		"develop":
			audio.heartbeat()
			if stage_clock>=6: state.developed(); commit()
		"routing":
			if audio.active=="routing":
				var source=mini(5,int(seam_clock/.68))
				if source!=last_preview:
					for layer in audio.layers: layer.stop()
					last_preview=source
					var p: AudioStreamPlayer=audio.layers[[0,5,2,6,3,4][source]]; p.pitch_scale=1; audio.level(p,-10); p.play()
				if seam_clock>4.2: audio.silence()
			elif audio.active=="route_single" and seam_clock>3: audio.silence()
			if feedback_age>35 and not auto_hint:
				auto_hint=true; set_hint("提示：点击右侧列表逐段检查连线是否闭环\n每次调整一个接点，可使用撤销对比效果")
				chapter.model.remember_event("overload",hint,"hint")
		"etch":
			audio.heartbeat()
			hold_time=fposmod(stage_clock,1.0)
		"waiting":
			if not chapter.model.has("overload_recorded"):
				chapter.model.mark("overload_recorded","新唱片写着过载，六段记忆全部保留，母盒封好后留在柜台上")
	queue_redraw()

func try_etch() -> void:
	if state.stage!="etch" or paused or lesson_open: return
	var phase=fposmod(stage_clock,1.0)
	if minf(phase,1.0-phase)>.19:
		set_hint("还没到刻痕，再等光圈转到顶部")
		return
	if clock-last_tap<.7: return
	last_tap=clock; state.press_beat()
	chapter.model.remember_event("overload","跟随心跳刻录 %d / 3"%state.pressed_beats)
	commit()

func knot_end(id: int) -> Vector2:
	return [Vector2(403,344),Vector2(680,314),Vector2(548,441)][id]

func image_fill(tex: Texture2D, r: Rect2, modulation: Color=Color.WHITE) -> void:
	var s=tex.get_size(); var crop=r.size/maxf(r.size.x/s.x,r.size.y/s.y)
	draw_texture_rect_region(tex,r,Rect2((s-crop)*.5,crop),modulation)

func copper_box(c: Vector2, r: float, opened: bool=false) -> void:
	draw_circle(c+Vector2(6,12),r,Color(0,0,0,.5))
	draw_circle(c,r,DARK_COPPER); draw_arc(c,r-4,0,TAU,100,COPPER,3,true)
	if not opened:
		for radius in range(18,int(r-10),13): draw_arc(c,radius,0,TAU,90,COPPER.darkened(.42),1,true)
	else:
		draw_circle(c,r-16,Color("#121715")); draw_line(c-Vector2(50,25),c+Vector2(63,19),Color("#05090a"),9,true)
		draw_line(c-Vector2(50,28),c+Vector2(63,16),D.RULE,1,true)

func memory_picture(id: int, r: Rect2, opacity: float=1.0) -> void:
	# Small monochrome tableaux make every recalled scene visually identifiable.
	draw_rect(r,Color("#343d3a",opacity))
	var p=r.position; var s=r.size; var ink=Color(D.PAPER.darkened(.3),opacity)
	match id:
		0:
			draw_line(p+Vector2(0,s.y*.75),p+s*Vector2(1,.75),ink,2,true)
			for i in range(18):
				var a=p+Vector2(fposmod(i*37.0,s.x),fposmod(i*23.0,s.y*.65)); draw_line(a,a+Vector2(-5,15),ink.darkened(.42),1,true)
			draw_circle(p+s*Vector2(.3,.43),8,ink)
			draw_line(p+s*Vector2(.3,.5),p+s*Vector2(.3,.74),ink,8,true)
			draw_circle(p+s*Vector2(.38,.6),13,Color("#101817",opacity)); draw_arc(p+s*Vector2(.38,.6),13,0,TAU,30,ink,1,true)
			draw_rect(Rect2(p+s*Vector2(.70,.60),s*Vector2(.20,.10)),ink.darkened(.2))
			for x in [.74,.85]: draw_circle(p+s*Vector2(x,.72),5,Color("#0d1413",opacity))
		1:
			draw_line(p+s*Vector2(.05,.4),p+s*Vector2(.50,.08),ink,2,true); draw_line(p+s*Vector2(.50,.08),p+s*Vector2(.95,.4),ink,2,true)
			draw_rect(Rect2(p+s*Vector2(.17,.63),s*Vector2(.30,.23)),ink.darkened(.45))
			draw_circle(p+s*Vector2(.65,.66),s.y*.25,Color("#101817",opacity)); draw_arc(p+s*Vector2(.65,.66),s.y*.2,0,TAU,50,ink,1,true)
		2:
			for i in range(5):
				var at=p+s*Vector2(.21+i*.13,.82-i*.12)
				draw_line(at,at+Vector2(12,-4),ink,5,true)
		3:
			for x in [.14,.33,.68,.87]:
				draw_line(p+s*Vector2(x,.18),p+s*Vector2(x,.83),ink.darkened(.2),2,true)
			draw_rect(Rect2(p+s*Vector2(.37,.31),s*Vector2(.26,.24)),Color("#121c1a",opacity))
			draw_line(p+s*Vector2(.4,.44),p+s*Vector2(.6,.44),Color(D.ACCENT,opacity),2,true)
		4:
			draw_rect(Rect2(p+s*Vector2(.28,.13),s*Vector2(.4,.74)),Color("#121c1a",opacity))
			draw_line(p+s*Vector2(.30,.16),p+s*Vector2(.48,.29),ink,3,true); draw_line(p+s*Vector2(.48,.29),p+s*Vector2(.48,.84),ink,3,true)
			draw_circle(p+s*Vector2(.71,.42),8,ink); draw_line(p+s*Vector2(.7,.52),p+s*Vector2(.55,.58),ink,6,true)
		5:
			draw_line(p+s*Vector2(.1,.72),p+s*Vector2(.9,.72),ink,3,true)
			draw_circle(p+s*Vector2(.58,.28),10,ink); draw_line(p+s*Vector2(.57,.39),p+s*Vector2(.43,.62),ink,11,true)
			draw_line(p+s*Vector2(.51,.46),p+s*Vector2(.7,.63),ink,5,true)
			draw_arc(p+s*Vector2(.72,.69),s.x*.12,PI,TAU,35,ink,2,true)

func photo(r: Rect2, back: bool=false) -> void:
	draw_rect(Rect2(r.position+Vector2(8,9),r.size),Color(0,0,0,.4))
	draw_rect(r,D.PAPER)
	if not back:
		image_fill(PHOTO,r.grow(-12),Color(.72,.73,.68))
		for i in range(8): draw_line(r.position+Vector2(14+i*4,17),r.position+Vector2(15+i*4,35),D.PAPER.darkened(.4),1,true)

func circuit() -> void:
	var result=T.analyse(state.routes)
	vinyl(Vector2(444,371),246,0)
	var traced: Array=result.paths[inspected] if inspected>=0 else []
	for i in range(6):
		var a: Vector2=NODES[i]; var target: int=T.NEXT[i][int(state.routes[i])]; var b: Vector2=NODES[target]
		var active=inspected<0 or traced.has(i)
		var color=D.PAPER if active else D.RULE
		if probe and result.loops.has(i) and active: color=D.RUST
		var direction=(b-a).normalized(); var start=a+direction*34; var end=b-direction*34
		draw_line(start,end,Color(0,0,0,.7),6,true)
		draw_line(start,end,color.darkened(.40 if active else .60),2,true)
		draw_line(end,end-direction.rotated(.5)*14,color,2,true); draw_line(end,end-direction.rotated(-.5)*14,color,2,true)
		# A pulse follows a complete source path, in order; every edge no longer
		# flashes independently, which used to conceal the actual feedback loop.
	if probe:
		for source in range(6):
			if inspected>=0 and source!=inspected: continue
			var path: Array=result.paths[source].duplicate()
			if result.loops.has(source): path.append(T.NEXT[path.back()][state.routes[path.back()]])
			if path.size()<2: continue
			var travel=fposmod(seam_clock*1.1-source*.28,path.size()-1)
			var edge=int(travel); var from: Vector2=NODES[path[edge]]; var to: Vector2=NODES[path[edge+1]]
			var direction=(to-from).normalized()
			draw_circle((from+direction*34).lerp(to-direction*34,fposmod(travel,1)),5,D.RUST if result.loops.has(source) else D.PAPER)
	# Paint every socket after every line and pulse. A later source can otherwise
	# draw its route across an earlier socket's number, including unrelated nodes.
	for i in range(6):
		var a: Vector2=NODES[i]
		var active=inspected<0 or traced.has(i)
		var color=D.PAPER if active else D.RULE
		if probe and result.loops.has(i) and active: color=D.RUST
		draw_circle(a,31,D.SURFACE); draw_arc(a,31,0,TAU,60,color,2,true)
		text_draw("%02d"%(i+1),a+Vector2(-13,7),20)
		for k in range(3):
			var to: Vector2=NODES[T.NEXT[i][k]]
			draw_line(a+(to-a).normalized()*36,a+(to-a).normalized()*46,D.ACCENT if k==state.routes[i] else D.RULE,2,true)
		if i==inspected: draw_arc(a,36,0,TAU,60,D.ACCENT,2,true)
	draw_circle(NODES[6],28,D.PAPER)
	var stylus=Localization.tr_text("针")
	var stylus_size=14 if Localization.language=="en" else 22
	var stylus_width=D.FONT.get_string_size(stylus,HORIZONTAL_ALIGNMENT_LEFT,-1,stylus_size).x
	text_draw(stylus,NODES[6]+Vector2(-stylus_width*.5,stylus_size*.35),stylus_size,D.PAPER_INK)
	text_draw("A",NODES[4]+Vector2(35,8),17,D.ACCENT); text_draw("B",NODES[5]+Vector2(35,8),17,D.ACCENT)
	for lane in range(2):
		var load_count=int(result.loads[lane]); var x=852+lane*182
		for slot in range(3):
			draw_line(Vector2(x+slot*43,559),Vector2(x+slot*43+33,559),D.ACCENT if slot<load_count else D.RULE,4,true)
		if load_count>3: text_draw("+%d"%(load_count-3),Vector2(x+131,562),17,D.RUST)
	if inspected>=0:
		memory_picture(inspected,Rect2(725,225,100,105))
		text_draw("%02d"%(inspected+1),Vector2(759,356),20,D.PAPER)

func _draw() -> void:
	pixel_captions.clear()
	if state==null: return
	var stage: String=state.stage; var reduced: bool=chapter.host.preferences.reduced_motion
	var bounds: Rect2=chapter.host.content_bounds
	draw_rect(bounds.grow(1500),D.INK)
	if stage in ["contents","rings","routing","etch"]:
		image_fill(BENCH,Rect2(24,146,1232,470),Color(.27,.29,.25))
		draw_rect(Rect2(24,146,1232,470),Color(0.05,.08,.07,.74))
	if not reduced and stage in ["arrival","awakening","seal","waiting"]: draw_set_transform(Vector2(0,20*scene_motion*scene_motion))
	if stage in ["arrival","waiting","awakening","lake","needle","threshold","retreat","seal"]:
		image_fill(ROOM,bounds.grow(10),Color(.45,.48,.44) if stage not in ["waiting","seal"] else Color(.72,.70,.61))
		draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,146-bounds.position.y)),Color("#151c1c",.94))
		draw_rect(Rect2(bounds.position.x,527,bounds.size.x,bounds.end.y-527),Color("#151c1c",.94))
	match stage:
		"arrival","unwrap":
			image_fill(BENCH,Rect2(28,145,1220,479),Color(.45,.46,.40))
			var box=Rect2(324,216,445,285)
			image_fill(PAPER_TEX,box)
			for i in range(state.knot,3):
				var id: int=T.KNOT_ORDER[i]; var end=knot_end(id)
				if grasp==id: end+=((drag_at-grasp_at).limit_length(120))
				draw_line(Vector2(536,330),end+Vector2(0,4),Color(0,0,0,.45),7,true)
				draw_line(Vector2(536,326),end,D.PAPER.darkened(.27),5,true)
				draw_circle(end,4,D.PAPER)
				if grasp==id or lesson_open:
					draw_arc(end,16,0,TAU,30,D.PAPER,1,true)
					var direction: Vector2=T.KNOT_DIR[id].normalized()
					draw_line(end+direction*24,end+direction*47,D.PAPER,2,true)
					draw_line(end+direction*47,end+direction.rotated(.5)*36,D.PAPER,2,true)
			if knot_echo>=0 and knot_echo_age<.4 and not reduced:
				var end=knot_end(knot_echo)+T.KNOT_DIR[knot_echo].normalized()*knot_echo_age*130
				draw_line(end,end+T.KNOT_DIR[knot_echo].normalized()*45,Color(D.PAPER,1-knot_echo_age/.4),4,true)
			if stage=="unwrap":
				for i in range(3-state.knot):
					var center=Vector2(536+i*7,326+i*5)
					draw_arc(center+Vector2(1,3),22-i*3,-.8,4.2,35,Color(0,0,0,.8),8,true)
					draw_arc(center,22-i*3,-.8,4.2,35,D.PAPER.darkened(.2),4,true)
		"contents":
			var slide=15*scene_motion*scene_motion if not reduced else 0.0
			photo(Rect2(108+slide,165,395,313),photo_back_visible)
			copper_box(Vector2(790,363),154)
		"rings":
			var c=Vector2(608,346)
			copper_box(c,206)
			var current=0
			for i in range(3):
				var r=174-i*46; var start=-PI/2+(float(state.rings[i]) if reduced else ring_display[i])*TAU/8
				var finish=start+T.RING_SPANS[i]*TAU/8
				var connected=state.rings[i]==current
				var color=D.PAPER if connected else COPPER
				draw_arc(c,r,0,TAU,90,DARK_COPPER,28,true)
				draw_arc(c,r,start,finish,65,color,4,true)
				var inlet=c+Vector2.from_angle(start)*r; var outlet=c+Vector2.from_angle(finish)*r
				draw_circle(inlet,6,color); draw_line(outlet,outlet-Vector2.from_angle(finish)*(46 if i<2 else 39),color,4,true)
				for tick in range(8):
					var angle=-PI/2+tick*TAU/8
					draw_line(c+Vector2.from_angle(angle)*(r+13),c+Vector2.from_angle(angle)*(r+18),COPPER,1,true)
				current=posmod(int(state.rings[i])+T.RING_SPANS[i],8) if connected else -20
			draw_line(Vector2(608,130),Vector2(608,172),D.PAPER,4,true)
			draw_line(c+Vector2.from_angle(-PI/2+7*TAU/8)*43,c,D.PAPER,4,true)
			draw_circle(c,13,COPPER)
			text_draw("接通 %d / 3"%connected_rings(),Vector2(554,593),19,D.PAPER)
			if note_open:
				var paper=Rect2(884,167,315,142)
				draw_rect(paper,D.PAPER); text_draw("照片背面的压痕",paper.position+Vector2(17,31),19,D.PAPER_INK)
				var points=PackedVector2Array([Vector2(904,223),Vector2(946,223),Vector2(946,250),Vector2(1013,250),Vector2(1013,277),Vector2(1064,277)])
				draw_polyline(points,D.PAPER_INK,3,true)
				text_draw("2",Vector2(920,215),18,D.PAPER_INK); text_draw("3",Vector2(975,239),18,D.PAPER_INK); text_draw("2",Vector2(1040,267),18,D.PAPER_INK)
		"needle":
			copper_box(Vector2(324,329),128,true)
			if state.needle_taken:
				var at=drag_at if grasp==8 else Vector2(619,284)
				draw_line(at-Vector2(32,39),at+Vector2(31,39),Color("#050707"),9,true)
				draw_line(at-Vector2(32,41),at+Vector2(31,37),COPPER,2,true)
			draw_rect(Rect2(825,256,249,146),D.SURFACE)
			draw_line(Vector2(874,305),Vector2(1011,352),COPPER,13,true)
			draw_arc(Vector2(982,338),20,0,TAU,40,D.PAPER,2,true)
		"lake":
			vinyl(Vector2(629,333),187,0)
			draw_circle(Vector2(629,333),158,Color("#080c0e"))
			draw_line(Vector2(989,214),Vector2(756,308),COPPER,12,true)
		"awakening":
			if state.beat<3:
				photo(Rect2(284,172,688,339),false)
			else:
				var zoom=0.0 if reduced else clampf(stage_clock/5,0,1)
				image_fill(ROOM,Rect2(448-zoom*44,200-zoom*28,395+zoom*88,245+zoom*56),Color(.72,.68,.58))
		"surge":
			var pressure=clampf(stage_clock/24,0,1)
			var angle=0.0 if reduced else stage_clock*.4+stage_clock*stage_clock*.08
			var extent=Rect2(148+pressure*150,119+pressure*82,982-pressure*300,491-pressure*180)
			image_fill(ROOM,extent,Color(.42,.43,.37))
			for i in range(mini(14,1+int(stage_clock/1.8))):
				var offset=Vector2(sin(i*1.5),cos(i*2.3))*(9 if reduced else 54)*pressure
				vinyl(Vector2(640,354)+offset,lerpf(90,210,pressure)+i*3,angle+i*.35,.33)
			if stage_clock>11:
				for i in range(10): draw_arc(Vector2(640,135),110+i*29,0,PI,65,Color(.70,.65,.53,.25),2,true)
			if stage_clock>7 and stage_clock<26:
				var i=mini(5,int((stage_clock-7)/3))
				text_draw(T.LINES[i],Vector2(107,566),23)
			if stage_clock>=26.5: draw_rect(bounds.grow(1500),Color("#080c0e"))
		"threshold":
			vinyl(Vector2(640,301),122,0 if reduced else stage_clock*3)
			text_draw("叮",Vector2(635,304),23,D.PAPER_INK)
		"retreat":
			photo(Rect2(397,191,493,291))
		"heartbeat","develop":
			var phase=fposmod(clock,1)
			draw_circle(Vector2(640,312),6+exp(-phase*6)*5,D.TEXT)
			draw_arc(Vector2(640,312),42+(0 if reduced else phase*68),0,TAU,90,Color(1,.96,.87,(1-phase)*.7),2,true)
			if pulse_age<1.5: draw_arc(ripple_origin,20+pulse_age*(30 if reduced else 165),0,TAU,100,Color(1,1,.95,(1-pulse_age/1.5)*.75),2,true)
			for i in range(6):
				var opacity=memory_opacity(i,"develop",1.5,6.0)
				if opacity<=0: continue
				var r=orbit_frame(i)
				strip(r,true,opacity)
				memory_picture(i,Rect2(r.position+Vector2(12,10),r.size-Vector2(24,42)),opacity)
				text_draw(T.NAMES[i],r.position+Vector2(12,r.size.y-13),17,D.PAPER_INK,opacity)
		"routing": circuit()
		"etch":
			vinyl(Vector2(477,345),222,0 if reduced else stage_clock*.5)
			draw_arc(Vector2(477,345),212,0,TAU,120,D.PAPER.darkened(.4),2,true)
			for i in range(state.pressed_beats): draw_arc(Vector2(477,345),125+i*20,0,TAU,100,D.PAPER,2,true)
			var phase=fposmod(stage_clock,1.0)
			draw_arc(Vector2(477,345),225,-PI/2,-PI/2+phase*TAU,90,D.ACCENT,5,true)
			draw_line(Vector2(477,107),Vector2(477,133),D.ACCENT,5,true)
			draw_circle(Vector2(477,345)+Vector2.from_angle(-PI/2+phase*TAU)*225,8,D.PAPER)
			draw_circle(Vector2(791,171),15,DARK_COPPER)
			draw_circle(Vector2(791,171),8,COPPER)
			draw_line(Vector2(791,171),Vector2(600,316),COPPER,10,true)
			draw_circle(Vector2(600,316),9,DARK_COPPER)
			draw_circle(Vector2(600,316),5,COPPER)
			draw_line(Vector2(600,316),Vector2(585,338),DARK_COPPER,4,true)
			draw_circle(Vector2(585,338),3,D.PAPER)
			for i in range(3):
				draw_circle(Vector2(912+i*80,296),12,D.ACCENT if i<state.pressed_beats else D.RULE)
				if i<state.pressed_beats: text_draw("✓",Vector2(904+i*80,302),17,D.PAPER_INK)
		"seal":
			copper_box(Vector2(614,350),158,state.seal_step<3)
			if state.seal_step<2: vinyl(Vector2(301,322),127,0)
			else: vinyl(Vector2(614,350),121,0)
			if state.seal_step>=1:
				draw_circle(Vector2(301,322) if state.seal_step<2 else Vector2(614,350),30,Color("#b6a178"))
				text_draw("过载",Vector2(275 if state.seal_step<2 else 588,331 if state.seal_step<2 else 360),24,D.PAPER_INK)
			if state.seal_step>=3: copper_box(Vector2(614,350),158)
		"waiting":
			var parcel=Rect2(460,206,362,246)
			image_fill(PAPER_TEX,parcel)
			draw_line(Vector2(458,327),Vector2(824,327),D.PAPER.darkened(.3),5,true)
			draw_line(Vector2(643,204),Vector2(643,454),D.PAPER.darkened(.3),5,true)
			draw_arc(Vector2(640,326),18,-.8,4.5,40,D.PAPER,4,true)
			draw_line(Vector2(651,330),Vector2(687,354),D.PAPER,4,true)
			draw_rect(Rect2(701,237,85,39),D.PAPER)
	draw_set_transform(Vector2.ZERO)
	if paused: draw_rect(bounds.grow(1500),Color(0,0,0,.85))
