extends Control
signal exit_requested
signal completed(index: int)
const ObjectHit=preload("res://scripts/ui/object_hit.gd")
const Backdrop=preload("res://scripts/ui/mechanism_art.gd")
const Geometry=preload("res://scripts/scene_geometry.gd")
const Model=preload("res://scripts/puzzle_state.gd")
const INK=Color("#eee4ca")
const GOLD=Color("#d7ab65")
const CYAN=Color("#7fb8bd")
const DARK=Color("#13232a")
const TITLES=["空腔","声音的路线","重叠的圆片","把声音放回现场","留在原地的声音","只保留两段"]
const GOALS=["以前的留样收在柜台后，先找找木板里的空腔","这段脚步声是取备件的路线，跟着走一遍","袋上写着封套备件，先对齐圆片的缺口","留样里录着整理旧物的顺序，照着动作做一遍","架签上的机芯在后室，让铃声替你留住门","M，J 的机芯就在上层，想办法把它带回来"]
const HINTS=["敲下排中间的木板，再拿右侧金属片撬开细缝","从门口往右、上、右、上、右，走到最后掀起地板","外圈 2 格，中圈 5 格，内圈 1 格，沿亮线读出方、圆、三角","先碰杯沿，把抽屉拉到一半，再摇铃，最后完全拉开抽屉","开始采样后按住铃两秒，循环播放，再把录音机拖进接收范围","先留 A、B，进门固定门闩\n上楼用 C 替换 A，留下 B、C"]
const MAT_NAMES={"wood":"木板","metal":"金属","water":"水","glass":"碎玻璃","start":"门口"}
const MAT_COLORS={"wood":Color("#7b6147"),"metal":Color("#657b84"),"water":Color("#346d81"),"glass":Color("#526b5c"),"start":Color("#a3834c")}
var m=Model.new()
var h: Control
var ui: Control
var status: Label
var clock: float=0.0
var message: String=""
var echo_at: float=-10
var echo_panel: int=-1
var listen_at: float=-1
var cue_index: int=-1
var heard: Array=[]
var drag_ring: int=-1
var drag_angle: float=0
var drag_start: int=0
var ring_moved: bool=false
var drag_machine: bool=false
var drag_offset: Vector2
var complete_here: bool=false
var hint_shown: bool=false
var hint_level: int=0
var sound_assist: bool=false
var confirm_exit: bool=false
var qa: bool=false
var snapshot_dir: String=""
var tracks: Array=[]
var ending: bool=false
var visual_rotations: Array[float]=[0.0,0.0,0.0]
var visual_drawer: float=0.0
var visual_gate: float=0.0
var visual_platform: float=380.0
var visual_person=Vector2(61,355)
var visual_tile=Vector2(0,2)
var action_at: float=-10
var visual_time: float=0
var route_light: Array[float]=[]

func setup_story(host: Control, index: int) -> void:
	h=host; qa=host.test_mode
	size=Vector2(1280,720)
	m.enter(index); m.muted=h.state.muted
	for i in range(20): route_light.append(0.0)
	var scene_aa=preload("res://scripts/ui/scene_antialias.gd").new(); scene_aa.host=h; add_child(scene_aa)
	ui=Control.new(); ui.size=size; ui.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(ui)
	for i in range(2):
		var player=AudioStreamPlayer.new(); player.volume_db=-20; add_child(player); tracks.append(player)
	h.audio.set_mute(m.muted)
	build()

func persist() -> void:
	h.state.muted=m.muted
	h.state.save_game()

func text(value: String, x: float, y: float, width: float=500, font_size: int=20, color: Color=INK) -> Label:
	return h.label(ui,value,Vector2(x,y),width,font_size,color)

func btn(value: String, box: Rect2, action: Callable) -> Button:
	return h.button(ui,value,box,action)

func zone(value: String, box: Rect2, action: Callable) -> Button:
	var points=PackedVector2Array([box.position,box.position+Vector2(box.size.x,0),box.end,box.position+Vector2(0,box.size.y)])
	if value=="轻碰杯沿": points=PackedVector2Array([Vector2(204,302),Vector2(309,302),Vector2(292,448),Vector2(222,448)])
	elif value=="取走薄金属片": points=PackedVector2Array([Vector2(999,414),Vector2(1167,407),Vector2(1168,420),Vector2(1000,430)])
	elif value in ["摇铃","按住手摇铃"]:
		var center=Vector2(1030,375) if m.stage==3 else Vector2(219,365)
		points=PackedVector2Array()
		for p in [Vector2(-8,-74),Vector2(8,-74),Vector2(8,-42),Vector2(25,-42),Vector2(56,31),Vector2(8,42),Vector2(-8,42),Vector2(-56,31),Vector2(-25,-42),Vector2(-8,-42)]: points.append(center+p)
	var bounds=Geometry.bounds(points)
	var b=ObjectHit.new(); b.position=bounds.position; b.size=bounds.size; b.caption=value; b.tooltip_text=value
	b.simple_glass=h.preferences.is_mobile() and h.preferences.quality==0
	for point in points: b.outline.append(point-bounds.position)
	b.kind="record" if value=="按住手摇铃" else "inspect"
	if value in ["取走薄金属片","取出机芯"]: b.kind="take"
	b.pressed.connect(func(): action.call())
	ui.add_child(b)
	return b

func report(value: String) -> void:
	message=value
	if is_instance_valid(status): status.text=value

func play(name: String) -> void:
	h.audio.effect("lab_"+name,-12.0 if name in ["wood","hollow","metal","glass","success"] else -9.0)

func rebuild() -> void:
	call_deferred("build")

func build() -> void:
	if not is_instance_valid(ui): return
	h.clear(ui)
	text(["柜台 / 木板暗格","档案角 / 旧地板","工作台 / 封套锁扣","档案角 / 旧桌抽屉","档案角 / 后室入口","后室 / 升降机"][m.stage],36,21,950,20,CYAN)
	btn("返回店内",Rect2(1080,18,168,40),handle_back)
	text(TITLES[m.stage],36,81,680,34)
	h.frost(ui,Rect2(751,81,477,157),.35).set_meta("guide_anchor",true)
	text("眼下",772,88,420,15,CYAN)
	text("东西找到了，可以带回店里" if complete_here else "机芯拿到了，把它带回音乐盒旁" if m.stage==5 and m.core else GOALS[m.stage],772,112,432,19,GOLD)
	status=text(message,772,171,432,18,INK)
	status.set_meta("guide_anchor",true)
	status.size.y=64
	match m.stage:
		0: build_hollow()
		1: build_route()
		2: build_discs()
		3: build_reenact()
		4: build_loop()
		5: build_slots()
	btn("重置机关",Rect2(32,671,162,38),func(): enter(m.stage))
	btn("想一想" if hint_level==0 else "再提示" if hint_level<3 else "收起提示",Rect2(212,671,146,38),func():
		hint_level=(hint_level+1)%4; hint_shown=hint_level>0
		var broad=["每块板的回声都一样吗？","脚步踩在不同的材质上","先找圆片边缘的缺口","留意动作的长短，不只是物件","松开手以后，什么能替你发出声音？","试着停掉一段录音，看看什么会改变"]
		var relation=["空腔附近有一道很细的缝","从门口开始，把脚下的声音和录音比较","同色箭头对应同色圆片，线连起来才读得到","抽屉拉到一半和全部拉开，声音不一样","接收器需要在录音机的播放范围内","门闩可以固定门，留出一个录音槽"]
		report(broad[m.stage] if hint_level==1 else relation[m.stage] if hint_level==2 else HINTS[m.stage] if hint_level==3 else "先看看物件的变化，再听听声音")
		rebuild())
	btn("开启声音" if m.muted else "静音",Rect2(375,671,146,38),func():
		m.muted=not m.muted; h.audio.set_mute(m.muted); persist(); rebuild())
	if complete_here:
		if m.stage in [3,5]:
			var found=preload("res://scripts/ui/found_object.gd").new()
			found.kind="photo" if m.stage==3 else "core"
			found.position=Vector2(838,291); found.size=Vector2(348,183); ui.add_child(found)
		btn("带回店内",Rect2(1000,666,220,44),exit_lab)
	if confirm_exit: build_exit()
	sync_tracks()
	h.update_layout()
	queue_redraw()

func enter(index: int) -> void:
	stop_transient()
	m.enter(index); complete_here=false; hint_shown=false; hint_level=0; sound_assist=false; confirm_exit=false
	ending=false
	heard=[]; message=""; persist(); build()

func stop_transient() -> void:
	listen_at=-1; drag_ring=-1; drag_machine=false
	m.ringing=false; m.armed=false; m.capture_time=0
	h.audio.stop_record()
	for player in tracks:
		player.stop(); player.stream=null; player.set_meta("source","")

func sync_tracks() -> void:
	for i in range(tracks.size()):
		var desired=m.slots[i] if m.stage==5 and m.enabled[i] and not confirm_exit and not ending else ""
		var player=tracks[i]
		if player.get_meta("source","")==desired: continue
		player.stop(); player.stream=null; player.set_meta("source",desired)
		if desired!="":
			var stream=load("res://assets/audio/lab_source_"+desired.to_lower()+".wav")
			stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
			stream.loop_end=int(stream.get_length()*stream.mix_rate)
			player.stream=stream; player.play()

func win(value: String) -> void:
	if complete_here: return
	complete_here=true; completed.emit(m.stage); report(value); persist(); play("success"); rebuild()

func handle_back() -> void:
	if complete_here: exit_lab(); return
	if ending: exit_lab(); return
	if not confirm_exit: stop_transient()
	confirm_exit=not confirm_exit
	if not confirm_exit and m.stage==4 and m.loop_on: h.audio.play_record("lab_bell")
	build()

func build_exit() -> void:
	var shield=ColorRect.new(); shield.color=Color(0,0,0,.9); shield.size=size; ui.add_child(shield)
	text("暂停",220,212,800,40)
	text("带走的东西都保存了\n还没解开的机关，回来时要重新试",220,285,840,26)
	btn("继续解谜",Rect2(220,418,280,62),func():
		confirm_exit=false
		if m.stage==4 and m.loop_on: h.audio.play_record("lab_bell")
		build())
	btn("返回店内继续调查",Rect2(552,418,350,62),exit_lab)

func exit_lab() -> void:
	stop_transient(); persist(); exit_requested.emit()

func suspend() -> void:
	stop_transient(); confirm_exit=true; persist(); report("先停一下，带走的东西已经保存了"); build()

func build_hollow() -> void:
	for i in range(6):
		var index=i
		zone("木板%d" % (i+1),panel_rect(i),func():
			echo_panel=index; echo_at=clock
			play("hollow" if index==4 else "wood")
			report(m.knock(index))
			if m.recorder: win("暗格里藏着一台录音机，磁带竟然还能转")
			else: rebuild())
	zone("取走薄金属片",Rect2(1000,372,200,95),func():
		m.tool=true; h.audio.action("tool_pickup"); report("这片金属够薄，应该能伸进木板缝里"); rebuild())
	text("工作台",1010,320,205,24)
	if m.tool:
		btn("收起金属片" if m.tool_selected else "使用薄金属片",Rect2(951,467,270,52),func(): m.tool_selected=not m.tool_selected; h.audio.action("tool_select" if m.tool_selected else "fragment_cancel"); rebuild())
	else: text("一片薄金属",1010,477,210,20,CYAN)
	if m.recorder: text("RECORDER / 已取得",327,534,650,24,GOLD)

func panel_rect(index: int) -> Rect2:
	return Rect2(250+(index%3)*219,250+floori(index/3.0)*133,202,113)

func build_route() -> void:
	for y in range(4):
		for x in range(5):
			var cell=Vector2i(x,y)
			if not route_visible(cell): continue
			var kind=Model.FLOOR[y][x]
			zone("地面%d-%d" % [x,y],Rect2(170+x*92,193+y*94,86,87),func():
				if qa: print("WALK ",m.tile," -> ",cell)
				if not m.walk(cell): report("一步跨不了那么远，先走旁边那块"); return
				play(kind if kind!="start" else "bell")
				report("脚下是"+MAT_NAMES[kind]+"，走了 %d 步" % m.steps.size()); rebuild())
	var recording=btn("听脚步录音",Rect2(728,234,474,86),func(): start_listening(); rebuild())
	recording.tooltip_text="听脚步录音"
	recording.treatment="listen"
	recording.subcaption="从门铃开始，五次脚步" if listen_at<0 else "正在播放，留意材质的先后"
	btn("声音文字：开" if sound_assist else "声音文字：关",Rect2(728,343,260,45),func():
		sound_assist=not sound_assist
		report("录音："+" → ".join(heard) if sound_assist and not heard.is_empty() else "声音文字辅助已开启" if sound_assist else "声音文字已收起")
		rebuild())
	btn("掀起脚下地板",Rect2(728,509,280,54),func():
		if m.lift_floor(): h.audio.action("floor_lift"); win("就是这里，下面压着三张透明圆片")
		else: report("这块板钉得很牢，再听听那段脚步"))
	btn("回到门口",Rect2(1030,509,190,54),func(): m.tile=Vector2i(0,2); m.steps=[]; m.visited=[m.tile]; report("回到门口了，重新走一遍吧"); rebuild())

func route_visible(cell: Vector2i) -> bool:
	return complete_here or absi(cell.x-m.tile.x)+absi(cell.y-m.tile.y)<=1

func build_discs() -> void:
	text("边缘少了一小块\n把它转到同色箭头那里",778,208,435,24)
	if m.discs_aligned():
		text("连续亮线：从左到右",780,311,420,23,GOLD)
		text("在下方复现读到的顺序",780,421,440,20,CYAN)
	else: text("三层线条错开了\n得一起转到正确的位置",780,320,435,24,CYAN)
	for i in range(3):
		var symbol=i
		btn(["圆形","方形","三角"][i],Rect2(764+i*151,473,137,51),func():
			if not m.discs_aligned(): report("还没连成一条线，再转转看"); return
			h.audio.action("disc_symbol")
			if m.symbol_input(symbol): win("听见卡扣响了，唱片终于能拿出来了")
			else: report("记下了 %d 个图形" % m.symbols.size() if not m.symbols.is_empty() else "顺序不对，沿亮线从左往右读"); rebuild())

func build_reenact() -> void:
	btn("听现场录音",Rect2(858,241,350,44),start_listening)
	btn("声音文字：开" if sound_assist else "声音文字：关",Rect2(64,573,260,42),func():
		sound_assist=not sound_assist
		report("录音："+" → ".join(heard) if sound_assist and not heard.is_empty() else "声音文字辅助已开启" if sound_assist else "声音文字已收起"))
	zone("轻碰杯沿",Rect2(169,265,190,236),func(): reenact("cup"))
	btn("拉到一半",Rect2(430,499,160,51),func(): reenact("half"))
	btn("完全拉开",Rect2(610,499,160,51),func(): reenact("full"))
	zone("摇铃",Rect2(921,280,213,209),func(): reenact("bell"))
	text("玻璃杯",198,518,200,22)
	text("手摇铃",975,510,220,22)
	text("抽屉位置："+["关闭","半开","全开"][m.drawer],453,211,400,23,CYAN)
	text("已复现，照片取出了" if complete_here else "复现进度：%d / 4" % m.sequence.size(),75,190,470,21,CYAN)

func reenact(action: String) -> void:
	action_at=clock
	if complete_here: return
	play(action)
	var final_action=m.sequence.size()==3
	if m.act(action): win("抽屉松开了，里面有一张旧照片")
	else:
		report("好像顺序不对，再留意一下抽屉拉了多长" if final_action else "声音接上了，继续")
		rebuild()

func build_loop() -> void:
	text("接收器",322,286,230,22,CYAN)
	text("铃声响着，右边的门才会开",687,185,500,21,CYAN)
	var bell=zone("按住手摇铃",Rect2(133,244,169,208),func(): pass)
	bell.button_down.connect(func():
		m.ringing=true; h.audio.play_record("lab_bell"); report("松手铃声就停了，这样没法走过去"))
	bell.button_up.connect(release_bell)
	text("按住摇铃",148,456,260,21)
	btn("开始采样" if not m.armed else "等待铃声…",Rect2(45,519,190,54),func():
		m.armed=true; m.capture_time=0; h.audio.action("recorder_arm"); report("录音机准备好了，按住铃，录两秒"); rebuild())
	var loop_button=btn("停止循环" if m.loop_on else "循环播放",Rect2(253,519,180,54),func():
		m.loop_on=not m.loop_on
		h.audio.action("loop_toggle")
		if m.loop_on: h.audio.play_record("lab_bell")
		else: h.audio.stop_record()
		report("把录音机拖近接收器" if m.loop_on else "录音机停下了"); rebuild())
	loop_button.disabled=not m.sample
	btn("走向门口",Rect2(980,445,230,60),func():
		if m.cross_gate(): h.audio.action("gate_cross"); win("铃声留在了门边，你终于腾出了手")
		else: report("门还没开，得让接收器一直听到铃声"))

func release_bell() -> void:
	if not m.ringing: return
	m.ringing=false
	if m.armed: m.capture_time=0
	if not m.loop_on: h.audio.stop_record()
	else: h.audio.play_record("lab_bell")
	queue_redraw()

func build_slots() -> void:
	text("入口",105,203,175,20,CYAN)
	text("升降平台",466,196,240,20,CYAN)
	text("机芯柜",813,224,175,19,CYAN)
	if m.core: text("已取走",840,264,120,20,GOLD)
	for i in range(2):
		var on=m.enabled[i] and m.slots[i]!=""
		text(("● " if on else "○ ")+m.slots[i],1012,274+i*42,160,23,GOLD if on else CYAN)
	for i in range(2):
		var index=i
		var selector=btn("槽 %d  /  %s" % [i+1,m.slots[i] if m.slots[i]!="" else "空"],Rect2(710+i*251,486,235,48),func(): m.slot=index; h.audio.action("slot_select"); report("选中了槽 %d，新的采样会放在这里" % (index+1)); rebuild())
		selector.selected=m.slot==i
		var b=btn("停止" if m.enabled[i] else "播放",Rect2(711+i*251,543,112,40),func():
			m.enabled[index]=not m.enabled[index]; m.check_platform(); report(m.feedback); rebuild())
		b.disabled=m.slots[i]==""
		btn("清除",Rect2(833+i*251,543,112,40),func(): m.slots[index]=""; m.check_platform(); report(m.feedback); rebuild())
	text("当前位置："+["门外","门内，下层","升降平台，上层"][m.zone],51,176,820,22,GOLD)
	for i in range(3):
		var source=["A","B","C"][i]
		var b=btn("采样 "+source,Rect2(52+i*198,505,179,53),func():
			var previous=m.slots[m.slot]
			if m.record_source(source):
				play("source_"+source.to_lower())
				report(("槽 %d：%s 换成 %s" % [m.slot+1,previous,source] if previous!="" else "录下了 "+source)+("，"+m.feedback if not m.feedback.is_empty() else "，那边的机关动了"))
			else: report("这里够不到那个声源")
			rebuild())
		b.disabled=(source=="A" and m.zone!=0) or (source=="C" and m.zone!=2) or (source!="C" and m.zone==2)
	text("采样器 A",58,566,190,17,CYAN)
	text("采样器 B",256,566,190,17,CYAN)
	text("采样器 C",454,566,190,17,CYAN)
	if m.zone==0:
		zone("进入门内",Rect2(110,250,120,147),func():
			if m.move_inside(): h.audio.action("gate_open"); report("里面有个门闩，可以把门固定住"); rebuild()
			else: report("推不开，门上的指示灯没有亮"))
	elif m.zone==1:
		zone("门闩已固定" if m.latched else "插上机械门闩",Rect2(183,285,78,26),func(): m.latch(); h.audio.action("latch_insert"); report("门闩咬住了门，入口不再晃动"); rebuild())
		zone("乘平台上楼",Rect2(449,338,158,56),func():
			if m.ascend(): h.audio.action("platform_ride"); report("上来了，柜锁的声源就在这里"); rebuild()
			else: report("平台没有上升，电机的灯暗着"))
		btn("带机芯离开" if m.core else "回到门外",Rect2(476,424,189,51),func():
			if m.leave():
				if m.core: win("机芯还完好，音乐盒应该又能转起来了")
				else: report("回到门外了，设备和采样还在"); rebuild()
			else: report("入口合上了，门闩还空着"))
	else:
		zone("取出机芯",Rect2(799,252,182,62),func():
			if m.open_cabinet(): h.audio.action("core_take"); report("拿到了，下楼把它带出去"); rebuild()
			else: report("柜锁咬着，机芯还拿不出来"))
		btn("返回下层",Rect2(310,424,220,51),func(): m.zone=1; report("回到下层了"); rebuild())

func start_listening() -> void:
	listen_at=clock; cue_index=-1; heard=[]; report("录音开始了，留意动作的先后")
	if m.stage==1: play("bell"); listen_at=clock+.6; report("门铃响了，接下来是五次脚步")

func _process(delta: float) -> void:
	clock+=delta
	if is_instance_valid(h):
		visual_time=0 if h.preferences.reduced_motion else clock
		var weight=1.0 if h.preferences.reduced_motion else 1-exp(-delta*12)
		for i in range(3): visual_rotations[i]=lerp_angle(visual_rotations[i],m.rotations[i]*TAU/8,weight)
		visual_drawer=lerpf(visual_drawer,m.drawer*29.0,weight)
		visual_gate=lerpf(visual_gate,1.0 if m.gate_open() else 0.0,weight)
		visual_platform=lerpf(visual_platform,300.0 if m.zone==2 else 380.0,weight*.5)
		visual_person=visual_person.lerp(Vector2(61,355) if m.zone==0 else Vector2(329,355) if m.zone==1 else Vector2(526,276),weight*.55)
		visual_tile=visual_tile.lerp(Vector2(m.tile),weight)
		if m.stage==1:
			for i in range(20):
				var cell=Vector2i(i%5,i/5)
				route_light[i]=lerpf(route_light[i],1.0 if route_visible(cell) else 0.0,weight)

	if not is_instance_valid(h): return
	if not confirm_exit and m.stage==4 and m.tick(delta):
		report("录好了！试试让它循环，再搬到接收器旁边"); rebuild()
	if listen_at>=0 and clock>=listen_at:
		var cues=Model.ROUTE if m.stage==1 else Model.REPLAY
		var index=int((clock-listen_at)/.85)
		if index>=cues.size():
			listen_at=-1; report("录音："+" → ".join(heard) if sound_assist else "听完了，可以随时重听，也可以主动开启声音文字"); rebuild(); return
		if index!=cue_index:
			cue_index=index; play(cues[index])
			var names=MAT_NAMES if m.stage==1 else {"cup":"杯沿轻碰","half":"短摩擦 / 抽屉半开","bell":"铃响","full":"长摩擦 / 抽屉全开"}
			heard.append(names[cues[index]])
			report("录音："+" → ".join(heard) if sound_assist else "正在听第 %d 个声音" % (index+1))
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		release_bell()
		if drag_ring>=0:
			if not ring_moved: m.rotations[drag_ring]=(drag_start+1)%8
			h.audio.action("ring_turn",-18)
			drag_ring=-1
			report("线连上了，从左往右读" if m.discs_aligned() else "再看看缺口和同色箭头的位置")
			rebuild()
		if drag_machine: h.audio.action("lab_machine_place",-20)
		drag_machine=false
	if event is InputEventMouseMotion:
		var point=get_global_transform().affine_inverse()*event.position
		if drag_ring>=0:
			var angle=(point-Vector2(398,364)).angle()
			var difference=wrapf(angle-drag_angle,-PI,PI)
			if absf(difference)>.1: ring_moved=true
			m.rotations[drag_ring]=posmod(drag_start+int(round(difference/TAU*8)),8)
		if drag_machine:
			m.machine_pos=(point-drag_offset).clamp(Vector2(75,228),Vector2(911,480))

func _gui_input(event: InputEvent) -> void:
	if confirm_exit or complete_here: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var point=event.position
		if m.stage==2:
			var radius=point.distance_to(Vector2(398,364))
			for i in range(3):
				if absf(radius-[176,126,76][i])<23:
					drag_ring=i; drag_angle=(point-Vector2(398,364)).angle(); drag_start=m.rotations[i]; ring_moved=false; accept_event()
		if m.stage==4 and Rect2(m.machine_pos-Vector2(74,41),Vector2(148,82)).has_point(point):
			drag_machine=true; drag_offset=point-m.machine_pos; accept_event()

func glyph(value: String, pos: Vector2, font_size: int=20, color: Color=INK) -> void:
	draw_string(preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf"),pos,Localization.tr_text(value),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func shape(symbol: int, point: Vector2, radius: float, color: Color) -> void:
	match symbol:
		0: draw_circle(point,radius,color,false,3,true)
		1: draw_rect(Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2),color,false,3)
		2: draw_colored_polygon(PackedVector2Array([point+Vector2(0,-radius),point+Vector2(radius,radius),point+Vector2(-radius,radius)]),color)

func bell_art(point: Vector2, active: bool=false) -> void:
	var col=GOLD if active else Color("#968166")
	draw_line(point+Vector2(0,-73),point+Vector2(0,-39),Color("#825d44"),14)
	draw_colored_polygon(PackedVector2Array([point+Vector2(-24,-40),point+Vector2(24,-40),point+Vector2(51,25),point+Vector2(-51,25)]),col)
	draw_line(point+Vector2(-54,28),point+Vector2(54,28),INK,5)
	draw_circle(point+Vector2(0,35),7,Color("#b88145"))
	if active:
		for i in range(3): draw_arc(point,68+i*17,-.6,.6,18,Color(1,.75,.35,.5-i*.1),2,true)

func recorder_art(pos: Vector2) -> void:
	draw_rect(Rect2(pos-Vector2(77,44),Vector2(154,88)),Color("#08161c"))
	draw_rect(Rect2(pos-Vector2(71,38),Vector2(142,76)),Color("#66828a"))
	draw_rect(Rect2(pos-Vector2(52,24),Vector2(104,36)),Color("#162a32"))
	for side in [-1,1]:
		var center=pos+Vector2(side*29,-5)
		draw_circle(center,13,Color("#b3c7bd"))
		var a=visual_time*3 if m.loop_on else 0.0
		for spoke in range(3): draw_line(center,center+Vector2(10,0).rotated(a+spoke*TAU/3),DARK,3)
	draw_circle(pos+Vector2(47,26),5,Color("#ed866d") if m.armed else GOLD if m.loop_on else DARK)
	glyph("LOOP",pos+Vector2(-52,31),14,DARK)
	if m.armed:
		draw_rect(Rect2(pos+Vector2(-70,48),Vector2(140,7)),DARK)
		draw_rect(Rect2(pos+Vector2(-70,48),Vector2(140*m.capture_time/2,7)),GOLD)
	elif m.sample:
		var waveform=PackedVector2Array()
		for i in range(41): waveform.append(pos+Vector2(-62+i*3.1,53+sin(i*.9)*5*absf(sin(i*.16))))
		draw_polyline(waveform,CYAN,1.5,true)

func _draw() -> void:
	Backdrop.paint(self,m.stage,visual_time)
	if ending: return
	match m.stage:
		0:
			for i in range(6):
				var box=panel_rect(i)
				draw_rect(box,Color("#755843") if not(m.recorder and i==4) else Color("#060d10"))
				draw_rect(box.grow(-6),Color("#9b7956"),false,2)
				for line in range(4): draw_line(box.position+Vector2(13,20+line*21),box.position+Vector2(186,25+line*21),Color("#634e3d"),2)
				for corner in [Vector2(10,10),Vector2(192,10),Vector2(10,103),Vector2(192,103)]: draw_circle(box.position+corner,2,Color("#c3a984"))
				if i==4 and m.hollow_heard: draw_line(box.position+Vector2(20,109),box.end-Vector2(20,4),GOLD,3)
				glyph(str(i+1),box.position+Vector2(91,65),26,INK)
				if i==echo_panel and clock-echo_at<1.2:
					var duration=1.2 if i==4 else .35
					var t=(clock-echo_at)/duration
					if t<1: draw_circle(box.get_center(),20+t*65,Color(.5,.85,.9,1-t),false,3)
			draw_rect(Rect2(974,373,234,92),Color("#453d32"))
			if not m.tool:
				draw_line(Vector2(1010,422),Vector2(1165,414),Color("#c1c9bd"),8)
				draw_line(Vector2(1006,422),Vector2(1051,419),Color("#9c6744"),14)
			if m.recorder: recorder_art(Vector2(570,437))
		1:
			for y in range(4):
				for x in range(5):
					var box=Rect2(170+x*92,193+y*94,86,87)
					var kind=Model.FLOOR[y][x]
					draw_rect(box,MAT_COLORS[kind])
					if kind=="wood":
						for k in range(4): draw_line(box.position+Vector2(6,15+k*18),box.position+Vector2(79,15+k*18),Color(0,0,0,.3),2)
					elif kind=="metal":
						for k in range(3): draw_line(box.position+Vector2(8,17+k*20),box.position+Vector2(72,17+k*20),Color(1,1,1,.25),3)
					elif kind=="water":
						for k in range(3): draw_arc(box.get_center(),12+k*13+sin(visual_time*1.2+k)*2,0,TAU,24,Color(.6,.9,1,.25),1,true)
					elif kind=="glass":
						for k in range(4): shape(2,box.position+Vector2(18+k*15,18+(k%2)*26),8,Color(.7,.9,.8,.35))
					glyph(MAT_NAMES[kind],box.position+Vector2(7,77),15,INK)
					var light=route_light[y*5+x]
					draw_rect(box,Color(.012,.025,.028,1-light))
					if light>.05: draw_rect(box.grow(-2),Color(GOLD,light*.35),false,1,true)
			for i in range(1,m.visited.size()):
				if route_visible(m.visited[i-1]) and route_visible(m.visited[i]):
					draw_line(Vector2(213,236)+Vector2(m.visited[i-1])*Vector2(92,94),Vector2(213,236)+Vector2(m.visited[i])*Vector2(92,94),Color(1,.85,.5,.5),3)
			for r in range(30,8,-5): draw_circle(Vector2(213,226)+visual_tile*Vector2(92,94),r,Color(.94,.79,.44,.055))
			draw_circle(Vector2(213,226)+visual_tile*Vector2(92,94),10,INK)
		2:
			var center=Vector2(398,364)
			for i in range(3):
				var radius=[176,126,76][i]
				var col=[GOLD,CYAN,Color("#cb9390")][i]
				var angle=visual_rotations[i]-PI/2
				draw_circle(center,radius,Color(col.r,col.g,col.b,.06))
				draw_arc(center,radius,angle+.12,angle+TAU-.12,100,Color(col,.72),17,true)
				for tick in range(8):
					var p=center+Vector2(radius,0).rotated(tick*TAU/8-PI/2)
					draw_circle(p,2,DARK)
				var target_angle=Model.DISC_TARGET[i]*TAU/8-PI/2
				var p=center+Vector2(radius+26,0).rotated(target_angle)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-8,0).rotated(target_angle),p+Vector2(8,-7).rotated(target_angle),p+Vector2(8,7).rotated(target_angle)]),col)
			draw_circle(center,25,DARK); draw_circle(center,5,INK)
			for i in range(3):
				var delta_angle=visual_rotations[i]-Model.DISC_TARGET[i]*TAU/8
				var a=Vector2(-59+i*40,0).rotated(delta_angle)
				var b=Vector2(-21+i*40,0).rotated(delta_angle)
				draw_line(center+a,center+b,CYAN,2)
				shape([1,0,2][i],center+Vector2(-40+i*40,0).rotated(delta_angle),7,INK)
			if m.discs_aligned():
				draw_line(Vector2(790,373),Vector2(1167,373),GOLD,3)
				for i in range(3):
					var p=Vector2(832+i*143,373)
					draw_circle(p,33,DARK); shape([1,0,2][i],p,21,INK)
		3:
			draw_rect(Rect2(93,458,1095,26),Color("#756046"))
			draw_colored_polygon(PackedVector2Array([Vector2(204,302),Vector2(309,302),Vector2(292,448),Vector2(222,448)]),Color(.7,.86,.9,.25))
			draw_line(Vector2(204,303),Vector2(309,303),INK,3)
			draw_rect(Rect2(427,260,354,185),Color("#755844"))
			var extension=visual_drawer
			draw_rect(Rect2(438,292+extension,332,105),Color("#1b2728"))
			draw_rect(Rect2(438,303+extension,332,91),Color("#927052"))
			draw_line(Vector2(565,346+extension),Vector2(645,346+extension),GOLD,8)
			bell_art(Vector2(1030,375))
		4:
			for segment in range(24): draw_arc(Vector2(375,365),185,segment*TAU/24,segment*TAU/24+.12,6,Color(.5,.8,.8,.24),1)
			draw_line(Vector2(390,365),Vector2(1074,365),CYAN if m.gate_open() else Color("#374d52"),4)
			draw_rect(Rect2(347,330,59,72),Color("#526b71"))
			draw_circle(Vector2(375,365),16,GOLD if m.gate_open() else DARK)
			bell_art(Vector2(219,365),m.ringing)
			draw_rect(Rect2(979,254,211,177),Color("#060e14"))
			if visual_gate<.99:
				draw_rect(Rect2(979,254,211,177*(1-visual_gate)),Color("#567079"))
				for y in range(270,int(254+177*(1-visual_gate)),22): draw_line(Vector2(985,y),Vector2(1182,y),DARK,3)
			else: glyph("OPEN",Vector2(1038,355),25,GOLD)
			recorder_art(m.machine_pos)
			if m.loop_on and m.machine_pos.distance_to(Vector2(375,365))<185:
				draw_line(m.machine_pos,Vector2(375,365),Color(.7,.86,.68,.55),2,true)
				for i in range(3):
					var t=fmod(visual_time*.45+i*.33,1)
					draw_circle(m.machine_pos.lerp(Vector2(375,365),t),3,GOLD)
			glyph("采样 %d%%" % int(m.capture_time/2*100) if m.armed else "可循环" if m.sample else "空白录音",m.machine_pos+Vector2(-70,-52),18,CYAN)
		5:
			draw_line(Vector2(64,397),Vector2(1202,397),Color("#6b7670"),8)
			draw_line(Vector2(478,315),Vector2(1202,315),Color("#6b7670"),8)
			draw_rect(Rect2(110,250,120,147),Color("#060e14"))
			if not(m.latched or m.active("A")): draw_rect(Rect2(110,250,120,147),Color("#52666d"))
			if m.latched: draw_line(Vector2(194,298),Vector2(253,298),GOLD,9)
			draw_circle(Vector2(216,263),4,GOLD if m.active("A") else Color("#22393e"),true,-1,true)
			if not m.latched: draw_line(Vector2(194,298),Vector2(214,298),Color("#9b8d72"),9,true)
			draw_line(Vector2(442,230),Vector2(442,392),Color("#647875"),5)
			draw_line(Vector2(614,230),Vector2(614,392),Color("#647875"),5)
			var platform_y=visual_platform
			draw_rect(Rect2(449,platform_y,158,14),GOLD if m.active("B") else Color("#52666d"))
			for y in range(242,381,15): draw_line(Vector2(444,y),Vector2(455,y-8),Color(.7,.74,.63,.22),1,true)
			draw_line(Vector2(528,233),Vector2(528,platform_y),Color("#8c8269"),2,true)
			draw_circle(Vector2(528,233),12,Color("#8f896f"),false,3,true)
			draw_rect(Rect2(799,252,182,62),Color("#45636a"))
			draw_rect(Rect2(812,260,154,46),DARK)
			if not m.core:
				draw_circle(Vector2(890,283),17,Color("#a78d5f"),false,3,true)
				draw_line(Vector2(869,283),Vector2(911,283),Color("#453c2d"),4,true)
				draw_circle(Vector2(950,269),4,GOLD if m.active("C") else Color("#294248"),true,-1,true)
			var person=visual_person
			# Coat, hair and shoes keep the shopkeeper grounded in the room.
			draw_circle(person-Vector2(0,27),9,Color("#c4ae87"),true,-1,true)
			draw_arc(person-Vector2(0,29),9,PI,TAU,16,Color("#263134"),5,true)
			draw_colored_polygon(PackedVector2Array([person+Vector2(-9,-16),person+Vector2(9,-16),person+Vector2(16,16),person+Vector2(-14,16)]),Color("#768477"))
			for side in [-1,1]:
				draw_line(person+Vector2(side*6,14),person+Vector2(side*7,23),Color("#364c50"),6,true)
				draw_line(person+Vector2(side*7,24),person+Vector2(side*12,24),Color("#151f25"),5,true)

func qa_check(value: bool, desc: String) -> void:
	if not value:
		push_error("PUZZLE QA FAILED: "+desc)
		get_tree().quit(1)

func qa_mouse(point: Vector2, pressed: bool) -> void:
	await h.await_idle()
	var motion=InputEventMouseMotion.new(); motion.position=get_global_transform()*point
	if qa and DisplayServer.get_name()!="headless":
		get_window().grab_focus(); get_viewport().warp_mouse(motion.position)
		await get_tree().process_frame
	get_viewport().push_input(motion,true)
	if qa and m.stage==0:
		var hovered=get_viewport().gui_get_hovered_control()
		print("WOOD_POINTER: ",pressed," point ",motion.position," hovered ",hovered.get_meta("cursor_caption",hovered.name) if hovered else "none")
	var event=InputEventMouseButton.new(); event.position=motion.position
	event.button_index=MOUSE_BUTTON_LEFT; event.pressed=pressed
	get_viewport().push_input(event,true)
	await get_tree().process_frame
	await get_tree().process_frame

func qa_click(caption: String) -> void:
	await h.await_idle()
	print("PUZZLE CLICK: ",caption," / ",m.stage)
	var target=h.find_button(self,caption)
	qa_check(target!=null,"Missing "+caption)
	if target==null: return
	qa_check(not target.disabled,"Disabled "+caption)
	await h.click_target(target)
	# Allow deferred button rebuilds to settle before the next synthetic press.
	await get_tree().create_timer(.15).timeout
	if qa and m.stage==5:
		print("SLOT_QA_STATE: caption=",caption," selected=",m.slot," slots=",m.slots," zone=",m.zone," status=",message)

func qa_capture(name: String) -> void:
	if snapshot_dir=="": return
	DirAccess.make_dir_recursive_absolute(snapshot_dir)
	await get_tree().create_timer(.45).timeout
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(snapshot_dir+"/"+name+".png")

func qa_solve_current() -> void:
	match m.stage:
		0:
			await qa_click("木板1")
			qa_check(not m.hollow_heard,"Solid board must not reveal cavity")
			await qa_click("木板5")
			qa_check(m.hollow_heard,"Cavity heard after tapping board")
			await qa_click("取走薄金属片")
			qa_check(m.tool,"Metal tool acquired")
			await qa_click("使用薄金属片")
			qa_check(m.tool_selected,"Metal tool selected")
			await qa_click("木板5")
			qa_check(m.solved[0] and m.recorder,"Cavity and tool")
			await qa_capture("01-hollow")
		1:
			await qa_click("听脚步录音")
			await get_tree().create_timer(5.1).timeout
			for cell in ["1-2","1-1","2-1","2-0","3-0"]: await qa_click("地面"+cell)
			await qa_capture("02-route")
			await qa_click("掀起脚下地板")
			qa_check(m.solved[1],"Sound route")
		2:
			# Exercise real dragging on the outer disc; inner discs exercise tap-to-step.
			await qa_mouse(Vector2(574,364),true)
			var ring_motion=InputEventMouseMotion.new()
			ring_motion.position=get_global_transform()*Vector2(398,540)
			get_viewport().push_input(ring_motion,true)
			await get_tree().process_frame
			await qa_mouse(Vector2(398,540),false)
			for ring in range(1,3):
				for tick in range(Model.DISC_TARGET[ring]):
					var p=Vector2(398+[176,126,76][ring],364)
					await qa_mouse(p,true); await qa_mouse(p,false)
			qa_check(m.discs_aligned(),"Pointer ring rotation")
			await qa_capture("03-discs")
			for symbol in ["方形","圆形","三角"]: await qa_click(symbol)
			qa_check(m.solved[2],"Disc mask reading")
		3:
			await qa_click("听现场录音")
			await get_tree().create_timer(3.7).timeout
			await qa_click("轻碰杯沿"); await qa_click("拉到一半")
			await qa_capture("04-reenact")
			await qa_click("摇铃"); await qa_click("完全拉开")
			qa_check(m.solved[3],"Physical reenactment")
		4:
			await qa_click("走向门口")
			qa_check(not m.solved[4],"Closed gate blocks progress")
			await qa_click("开始采样")
			await qa_mouse(Vector2(215,346),true)
			await get_tree().create_timer(2.2).timeout
			await qa_mouse(Vector2(215,346),false)
			qa_check(m.sample,"Two-second held bell capture")
			await qa_click("循环播放")
			qa_check(not m.gate_open(),"Playback too far from receiver")
			await qa_mouse(m.machine_pos,true)
			var motion=InputEventMouseMotion.new(); motion.position=get_global_transform()*Vector2(480,440)
			get_viewport().push_input(motion,true)
			await get_tree().process_frame
			await qa_mouse(Vector2(480,440),false)
			qa_check(m.gate_open(),"Dragged recording in receiver range")
			await qa_capture("05-loop")
			await qa_click("走向门口")
			qa_check(m.solved[4],"Loop carries sound after player leaves")
		5:
			await qa_click("采样 A")
			await qa_click("槽 2  /  空")
			await qa_click("采样 B")
			await qa_click("进入门内")
			await qa_click("插上机械门闩")
			await qa_click("乘平台上楼")
			await qa_click("槽 1  /  A")
			await qa_click("采样 C")
			qa_check(m.latched and m.active("B") and m.active("C") and not m.active("A"),"Two retained loops")
			await qa_capture("06-slots")
			await qa_click("取出机芯")
			await qa_click("返回下层")
			await qa_click("带机芯离开")
