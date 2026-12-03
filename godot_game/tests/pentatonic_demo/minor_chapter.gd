extends RefCounted
const Geometry=preload("res://scripts/rain_geometry.gd")
const Model=preload("res://tests/pentatonic_demo/minor_state.gd")
const Art=preload("res://tests/pentatonic_demo/minor_art.gd")
const Gesture=preload("res://scripts/rain_gesture.gd")
const Hit=preload("res://scripts/ui/object_hit.gd")
const Design=preload("res://scripts/ui/chapter_design.gd")
const Copy=preload("res://scripts/ui/chapter_copy.gd")
const Director=preload("res://scripts/npc_director.gd")
var director=Director.new()
var last_decision: Dictionary={}
var parcel_pull: float=0
var photo_back: bool=false
var photo_detail: String=""
var step_controls: bool=false
var cleaning: bool=false
var clean_trace: Array=[[180.0,0.0],[180.0,0.0],[180.0,0.0],[180.0,0.0],[180.0,0.0],[180.0,0.0]]
var host: Control
var model=Model.new()
var view: String="room"
var return_view: String="room"
var notes_tab: String="clues"
var rewind=preload("res://scripts/puzzle_rewind.gd").new()
var review_active=false
var controls_teaching=false
var rewind_expanded=false
var rewind_words=true
var opening: Control
var art: Control
var feedback: Label
var guide: Label
var face: int=0
var selected_book: int=-1
var selected_piece: int=-1
var route_preview: int=-1
var drag_position=Vector2.ZERO
var listening: bool=false
var selected_record: int=0
var playback_kind: String=""
var serial: int=0
var report_text: String=""
var hint_stage: String=""
var busy: bool=false
var motion: String=""
var phase: float=1.0
var previous_face: int=0
var book_moves: Array=[]
var held_piece: int=-1
var dragging: bool=false
var held_from=Vector2.ZERO
var history: Array[String]=[]
var navigating_back: bool=false
var back_transition: bool=false
var hint_button: Button
var guide_card: Control
var tutorial: Control
const Lessons=preload("res://scripts/ui/puzzle_lessons.gd")
var clean_counter: Label
var input_phrase: Label
var speed_readout: Label
var stop_button: Button
var previous_npc: String="hold"
var replay_button: Button
var trial_seam: int=-1
var inspected_seam: int=0
var tag_back: bool=false
var tag_previous_back: bool=false
var climax_screen: Control
var overload_screen: Control
const TITLES={"intro":"雨停以前","room":"唱片店","parcel":"无名包裹","box":"木盒","cabinet":"旧柜","shelf":"书架","repair":"修复台","player":"唱机","memory":"记忆","bell":"风铃","file":"归档","ending":"归档","photo":"旧照片","letter":"纸条","ledger":"寄存单","notes":"调查记录","climax":"记忆拼接","overload":"过载"}

func back() -> void:
	if busy: return
	if cancel_piece(): return
	if view=="notes":
		back_transition=true; show(return_view); return
	var previous=history.pop_back() if not history.is_empty() else "room"
	navigating_back=true; back_transition=true
	show(previous)
	navigating_back=false

func toggle_hints() -> void:
	host.preferences.interaction_hints=not host.preferences.interaction_hints
	host.preferences.save_settings()
	if is_instance_valid(hint_button): hint_button.text="隐藏提示" if host.preferences.interaction_hints else "显示提示"

func perform(kind: String,commit: Callable,duration: float=.75) -> void:
	if busy: return
	busy=true; motion=kind; phase=0
	var blocker=Control.new(); blocker.size=Vector2(1280,720); blocker.mouse_filter=Control.MOUSE_FILTER_STOP
	host.overlay.add_child(blocker)
	var tween=host.create_tween()
	tween.tween_method(func(value): phase=value,0.0,1.0,.12 if host.preferences.reduced_motion else duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func():
		busy=false; motion=""; blocker.queue_free(); commit.call())

func go(next: String) -> void:
	if busy: return
	host.dispatch(func(): show(next))

func _init(owner: Control=null) -> void:
	host=owner
	if owner and owner.test_mode: model.path="user://qa_rain_chapter.json"

func start(fresh: bool) -> void:
	if fresh:
		var save_path=model.path; model=Model.new(); model.path=save_path; model.view="intro"; model.save()
	elif not model.load_save():
		host.say("存档未能读取，原文件仍保留。"); return
	host.started=true; host.rain_active=true; host.location="counter"
	host.audio.set_mute(model.muted)
	rewind.reset(self)
	show("intro" if fresh else model.view)

func persist() -> void:
	model.muted=host.audio.muted; model.save()

func stop() -> void:
	serial+=1; listening=false; playback_kind=""; host.audio.stop_record()
	if is_instance_valid(climax_screen): climax_screen.stop_audio()
	if is_instance_valid(overload_screen): overload_screen.stop_audio()
	if is_instance_valid(stop_button): stop_button.disabled=true

func set_guide(value: String) -> void:
	if is_instance_valid(guide): guide.text=value

func open_source(id: String, target: String) -> void:
	if id=="next_hint": tag_back=true
	if id.begins_with("photo_"): photo_back=id=="photo_back"; photo_detail=id.trim_prefix("photo_")
	if id in ["melody","low","high","joined"]: selected_record=1 if id=="melody" else 2
	remember_record_return(target)
	show(target)

func remember_record_return(target: String) -> void:
	if view!="notes" or target==return_view: return
	history.append(return_view)
	if history.size()>12: history.pop_front()

func toggle_assist(value: bool) -> void:
	model.assist=value; model.save(); show(view)
	speak("声音会同时显示成可比较的文字，仍需要自己对照线索" if value else "声音辅助已关闭")

func speak(value: String) -> void:
	report_text=value
	rewind.read_text(view,value)
	if is_instance_valid(feedback): feedback.text=value

func label(value: String,x: float,y: float,width: float=400,font_size: int=22,color: Color=Design.TEXT) -> Label:
	if view in ["letter","photo","ledger","bell","file","ending"] and y>=200:
		rewind.read_text(view,value)
	var item=host.label(host.overlay,value.replace("·","，"),Vector2(x,y),width,font_size,color)
	item.add_theme_constant_override("line_spacing",7)
	return item

func track_action(value: String) -> void:
	if view=="notes" or value in ["返回","返回柜台","柜台","想一想","回到刚才","选项设置","显示提示","隐藏提示","敲这块木片"]: return
	model.remember_event(view,value)

func button(value: String,x: float,y: float,w: float,action: Callable) -> Button:
	var b=host.button(host.overlay,value,Rect2(x,y,w,48),func(): track_action(value); action.call())
	b.add_theme_font_size_override("font_size",20)
	b.treatment="text"
	return b

func hot(value: String,points: Array,action: Callable,kind: String="inspect") -> Button:
	var poly=PackedVector2Array()
	for p in points: poly.append(Vector2(p[0],p[1]))
	var rect=Rect2(poly[0],Vector2.ZERO)
	for p in poly: rect=rect.expand(p)
	var b=Hit.new(); b.position=rect.position; b.size=rect.size
	for p in poly: b.outline.append(p-rect.position)
	b.caption=value; b.text=value; b.kind=kind
	b.discoverable=true; b.hint_host=host
	if value in ["拿起湿纸包裹","用钥匙打开","拉开背板","处理旧胶","沿着声音想起","解开布带","把唱片收进封套"]:
		b.hint_caption={"拿起湿纸包裹":"查看包裹","拆开包裹":"解开纸绳","用钥匙打开":"打开锁孔","拉开背板":"拉开背板","处理旧胶":"清理旧胶","沿着声音想起":"进入记忆","解开布带":"解开布带","把唱片收进封套":"收好唱片"}[value]
	b.simple_glass=true
	b.pressed.connect(func(): host.dispatch(func(): track_action(value); action.call(),b.get_global_rect().get_center()))
	preload("res://scripts/ui/object_contours_v7.gd").attach(b,view,value,model)
	host.overlay.add_child(b); return b

func rect_hot(value: String,r: Rect2,action: Callable,kind: String="inspect") -> Button:
	return hot(value,[[r.position.x,r.position.y],[r.end.x,r.position.y],[r.end.x,r.end.y],[r.position.x,r.end.y]],action,kind)

func show(next: String="room") -> void:
	rewind.capture(self)
	review_active=false
	controls_teaching=false
	if next=="file" and model.has("tag") and not model.has("filed") and model.climax.stage!="resolved": next="climax"
	if next=="climax" and not model.has("tag"): next="room"
	if next=="overload" and not model.has("filed"): next="room"
	if next!=view and next!="notes" and view!="notes" and not navigating_back:
		if next=="room": history.clear()
		else: history.append(view)
		if history.size()>12: history.pop_front()
	stop(); view=next; report_text=""
	clean_counter=null; input_phrase=null; speed_readout=null; stop_button=null
	if next!="notes": return_view=next
	model.view=return_view if next=="notes" else next; model.save()
	host.page="rain_"+next; host.page_serial+=1
	host.clear(host.overlay); host.clear(host.hud); host.clear(host.spots); host.dismiss_reward()
	host.world.visible=false; host.hud.visible=false; host.spots.visible=false
	if next=="climax":
		climax_screen=preload("res://scripts/ui/memory_climax.gd").new(); climax_screen.chapter=self
		host.overlay.add_child(climax_screen); mount_rewind(); host.call_deferred("update_layout"); return
	if next=="overload":
		overload_screen=preload("res://scripts/ui/overload_chapter.gd").new(); overload_screen.chapter=self
		host.overlay.add_child(overload_screen); mount_rewind(); host.call_deferred("update_layout"); return
	if next=="intro":
		opening=preload("res://scripts/ui/opening_sequence.gd").new(); opening.chapter=self
		host.overlay.add_child(opening); host.call_deferred("update_layout"); return
	art=Art.new(); art.chapter=self; art.mode=next
	var canvas=preload("res://scripts/ui/pixel_scene.gd").new(); canvas.source=art; canvas.host=host; host.overlay.add_child(canvas)
	var smoothing=preload("res://scripts/ui/scene_antialias.gd").new(); smoothing.host=host; host.overlay.add_child(smoothing)
	var pixels=preload("res://scripts/ui/scene_pixel.gd").new(); pixels.host=host; host.overlay.add_child(pixels)
	var chrome=preload("res://scripts/ui/reference_chrome.gd").new(); chrome.chapter=self; host.overlay.add_child(chrome)
	var titles={"intro":"雨停以前","room":"雨停以前","parcel":"无名包裹","box":"木盒的六个面","cabinet":"旧柜的暗格","shelf":"书脊上的断线","repair":"接起来的纹路","player":"接缝处的三下","memory":"门还开着","bell":"绑住的风铃","file":"把今天收好","ending":"雨停以前","photo":"旧照片","letter":"包裹里的纸条","ledger":"寄存单","notes":"想一想"}
	if next!="intro":
		if next=="player": titles.player="包裹里的旋律" if selected_record==1 or (selected_record==0 and not model.has("repaired")) else "两段录音的接点"
		label(titles.get(next,"雨停以前"),238 if next!="room" else 118,49,548,30)
		var parent_view=return_view if next=="notes" else history.back() if not history.is_empty() else "room"
		var trail="唱片店  /  "+(TITLES.get(parent_view,parent_view)+"  /  " if parent_view!="room" else "")+TITLES.get(next,next)
		label(trail if next!="room" else "第一章，雨停以前",238 if next!="room" else 119,94,590,16,Design.MUTED)
		guide=label(model.objective(),874,48,316,17,Design.ACCENT); guide.set_meta("guide_anchor",true)
		feedback=label("",874,93,316,18,Design.TEXT); feedback.set_meta("guide_anchor",true)
	if next=="parcel" and not model.has("parcel"):
		var manipulation=preload("res://scripts/ui/parcel_manipulation.gd").new(); manipulation.chapter=self; host.overlay.add_child(manipulation)
	if next in ["box","repair","file"] or (next=="shelf" and model.has("score")):
		var gesture_layer=Gesture.new(); gesture_layer.chapter=self; host.overlay.add_child(gesture_layer)
	match next:
		"intro": intro_ui()
		"room": room_ui()
		"parcel": parcel_ui()
		"box": box_ui()
		"cabinet": cabinet_ui()
		"shelf": shelf_ui()
		"repair": repair_ui()
		"player": player_ui()
		"memory": memory_ui()
		"bell": bell_ui()
		"photo": photo_ui()
		"letter":
			model.mark("letter","唱完以后，再多留一会儿，东西还放在原来的地方")
			label("唱完以后，再多留一会儿。",278,272,740,30,Design.PAPER_INK)
			label("东西还放在原来的地方。",278,383,740,24,Design.PAPER_INK)
		"ledger":
			label("寄存单",281,246,630,30,Color("#353c37"))
			label("物品，旧唱片与店内留存物件\n原物主，已故\n收件人，小满\n\n交付日期一栏没有填。",282,311,690,24,Color("#454c43"))
			model.mark("ledger","旧唱片与店内留存物件，原物主已故，收件人小满，交付日期未填")
		"notes": notes_ui()
		"file": file_ui()
		"ending": ending_ui()
	var cues=preload("res://scripts/ui/investigation_cues.gd").new(); cues.chapter=self; host.overlay.add_child(cues)
	if next!="ending" and next!="intro":
		var exit_button=button("返回柜台" if next!="room" else "柜台",74,641,258,func(): show("room"))
		exit_button.treatment="nav"; exit_button.selected=next=="room"
		button("回到刚才" if next=="notes" else "想一想",366,641,258,func(): show(return_view if view=="notes" else "notes"))
	if next!="intro" and next!="ending":
		var hints=button("隐藏提示" if host.preferences.interaction_hints else "显示提示",658,641,258,toggle_hints)
		hint_button=hints
		hints.tooltip_text="切换物件提示，电脑可按 Tab"; hints.treatment="nav"
		button("选项设置",950,641,258,func(): persist(); stop(); host.show_settings())
	if next=="notes":
		var assist_button=host.toggle(host.overlay,"声音辅助",Rect2(757,570,240,48),model.assist,func(value): model.assist=value; model.save(); show(view))
		assist_button.add_theme_font_size_override("font_size",20)
	# Keep back above the full-surface drag layer in GUI sibling order.
	if next!="room" and next!="intro":
		var back_button=button("返回",109,62,98,back)
		back_button.treatment="nav"; back_button.add_theme_font_size_override("font_size",20)
		back_button.tooltip_text="返回上一层"; back_button.set_meta("cursor_caption","返回上一层")
	if next!="intro":
		guide_card=preload("res://scripts/ui/guide_card_v5.gd").new(); host.overlay.add_child(guide_card); guide_card.setup(self)
	if next=="room" and not model.has("lifted"):
		var focus=preload("res://scripts/ui/first_focus_v5.gd").new(); focus.chapter=self; host.overlay.add_child(focus)
	host.call_deferred("update_layout")
	if next!="intro": mount_tutorial.call_deferred(host.page_serial)
	if next!="intro":
		rewind.read_text(view,guide.text)
		mount_rewind()

func mount_rewind() -> void:
	var controls=preload("res://scripts/ui/rewind_controls.gd").new()
	controls.chapter=self; host.overlay.add_child(controls)

func mount_tutorial(token: int) -> void:
	if token!=host.page_serial or not host.page.begins_with("rain_"): return
	tutorial=preload("res://scripts/ui/puzzle_tutorial.gd").new(); tutorial.chapter=self
	host.overlay.add_child(tutorial)

func teach(event: String) -> void:
	Lessons.event(self,event)

func intro_ui() -> void:
	var lines=["打烊以后，我把唱机的灯关了。","门铃没有响，柜台底下却多了一角湿纸。","我想不起是谁来过，先看看那件东西。"]
	label("第一章",100,299,220,18,Design.ACCENT)
	label("雨停以前",100,335,540,40,Design.TEXT)
	label(lines[model.prologue_step].trim_suffix("。"),100,411,630,26,Design.TEXT)
	if model.prologue_step<2:
		var next_button=button("继续",100,490,164,func():
			model.prologue_step+=1; model.save(); show("intro"))
		next_button.treatment="primary"
	else:
		var enter_button=button("看看柜台",100,490,164,func():
			model.prologue_step=3; model.view="room"; model.mark("intro_seen"); show("room"); speak("柜台下多了一个包裹。"))
		enter_button.treatment="primary"

func room_ui() -> void:
	if not model.has("lifted"):
		rect_hot("拿起湿纸包裹",Rect2(580,601,178,31),func():
			perform("lift",func(): teach("lift"); model.mark("lifted"); show("parcel"); speak("柜台下多了一个包裹。"),1.05),"take")
		if not model.has("intro_seen"):
			guide.text="打烊之前"
			speak("打烊关灯前，柜台下方出现了一个浸湿的包裹。")
		else: speak("点击柜台下方的包裹进行调查。")
	elif not model.has("parcel"):
		rect_hot("查看包裹",Rect2(570,479,181,119),func(): show("parcel"))
	else:
		rect_hot("查看木盒",Rect2(592,479,157,129),func(): show("box"))
		rect_hot("查看照片",Rect2(790,469,123,111),func(): show("photo"))
		rect_hot("查看纸条",Rect2(976,492,127,76),func(): show("letter"))
		if model.has("second"):
			rect_hot("处理第二张",Rect2(960,530,102,66),func(): show("repair"))
		if model.has("tag"):
			rect_hot("收好唱片" if not model.has("filed") else "重看归档",Rect2(786,586,133,42),func(): show("file" if not model.has("filed") else "ending"))
	rect_hot("查看唱机",Rect2(100,445,422,151),func():
		if model.has("parcel"): show("player")
		else: speak("柜台下方还有物品未调查。"))
	rect_hot("查看旧柜",Rect2(279,365,329,81),func(): show("cabinet"))
	rect_hot("查看书架",Rect2(832,235,335,80),func(): show("shelf"))
	hot("查看风铃",[[173,115],[210,115],[213,198],[182,214],[170,198]],func(): show("bell"))
	rect_hot("翻看寄存单",Rect2(1108,504,104,87),func(): show("ledger"))
	if model.has("joined") and not model.has("returned"): rect_hot("沿着声音想起",Rect2(313,524,84,56),func(): show("memory"))
	# Mount the chapter entry after object hit areas so the turntable cannot cover it.
	if model.has("filed"): button("午后的新包裹" if model.overload.stage=="arrival" else "继续，母盒里的记忆" if model.overload.stage!="waiting" else "查看寄出的母盒",83,550,400,func(): show("overload"))

func parcel_ui() -> void:
	if not model.has("parcel"):
		var directions=["抓住短绳头，往右拉","抓住松开的绳圈，往下抽","抓住上面的纸边，往上掀"]
		guide.text=directions[mini(model.parcel_step,2)]
		label(["露出的短绳头","还套着的绳圈","已经松开的纸边"][mini(model.parcel_step,2)],94,197,420,20,Design.MUTED)
		button("分步操作" if not step_controls else "收起操作",906,567,250,func(): step_controls=not step_controls; show("parcel"))
		if step_controls:
			var action=button(["拉出绳头","抽掉绳圈","掀开湿纸"][mini(model.parcel_step,2)],93,555,230,parcel_action)
			action.treatment="primary"
	else:
		rect_hot("第一张唱片",Rect2(315,280,222,222),func(): show("player"))
		rect_hot("旧照片",Rect2(590,276,172,146),func(): show("photo"))
		rect_hot("木盒",Rect2(781,358,144,154),func(): show("box"))
		rect_hot("读纸条",Rect2(797,530,203,67),func(): show("letter"))

func parcel_action() -> void:
	var step=model.parcel_step
	perform(["cord_end","cord_loop","unwrap"][mini(step,2)],func():
		teach("cord%d" % step); model.manipulate_parcel(step); track_action(["拉出绳头","抽掉绳圈","掀开湿纸"][mini(step,2)]); parcel_pull=0; show("parcel")
		speak(["绳头抽出来了，圈还套在纸上","绳圈落到了桌边，纸没有被扯破","一张唱片、一只木盒，还有一张旧照片"][mini(step,2)]),.58 if step<2 else .9)

func photo_ui() -> void:
	guide.text="点击门边、风铃、门槛可观察细节，点击“翻面”可看背面文字"
	button("翻到正面" if photo_back else "翻到背面",200,568,264,func():
		perform("photo_flip",func(): teach("flip_photo"); photo_back=not photo_back; show("photo"),.38))
	if photo_back:
		model.mark("photo_back","门别合太快，孩子还没进来")
		label("门别合太快",234,300,390,30,Design.PAPER_INK)
		label("孩子还没进来",234,363,390,25,Design.PAPER_INK)
		label("背面只有两行字，日期被水晕掉了",773,298,381,22)
		return
	var details={"hand":"这只手一直扶着门，给前面的小孩留着位置","ribbon":"风铃下面绑着浅色布带，铃舌被它包住了","threshold":"孩子站在木板尽头，还没迈过那道高门槛"}
	for entry in [["hand",Geometry.photo_detail("hand")],["ribbon",Geometry.photo_detail("ribbon")],["threshold",Geometry.photo_detail("threshold")]]:
		var id: String=entry[0]
		rect_hot({"hand":"查看扶门的手","ribbon":"查看布带","threshold":"查看门槛"}[id],entry[1],func():
			teach("inspect_photo"); photo_detail=id; model.mark("photo_"+id,details[id]); show("photo"))
	label("照片里留下的，是一个还没结束的动作",772,221,379,22,Design.MUTED)
	label(details.get(photo_detail,"先看门边的手与风铃\n再看孩子脚下的门槛"),773,297,375,26)
	label("已记下 %d 处细节" % (["hand","ribbon","threshold"].filter(func(id): return model.has("photo_"+id))).size(),773,475,370,18,Design.ACCENT)

func box_ui() -> void:
	if model.has("box"):
		guide.text="抽屉已弹开，取出钥匙去开旧柜" if not model.has("score") else "旧柜已打开，谱纸已收录"
		label("底抽屉里的钥匙",776,244,370,28)
		label("齿口磨得很亮，看起来常被使用",776,312,373,22)
		rect_hot("拿钥匙去旧柜",Rect2(389,534,143,47),func(): show("cabinet"),"take")
		button("去看看旧柜",775,457,290,func(): show("cabinet"))
		return
	if not model.has("parcel"): show("room"); return
	guide.text="左右切换木盒侧面，敲满 7 个音符后点击“试开底扣”"
	speak("连续敲满 7 个音符后，再点击“试开底扣”进行验证。")
	label(Model.NOTE_NAMES[face],778,270,370,28)
	input_phrase=label(model.recorded_phrase(),777,308,390,19)
	label("刚才敲下的声音",777,226,350,17,Design.MUTED)
	for i in range(6):
		var chosen=i
		var quick=button("La↑" if i==5 else Model.NOTE_NAMES[i].split(" / ")[0],228+i*70,576,68,func(): select_face(chosen))
		quick.add_theme_font_size_override("font_size",16)
		quick.selected=face==i
	button("上一面",234,529,140,func(): turn_face(-1))
	button("下一面",502,529,140,func(): turn_face(1))
	var face_hit=rect_hot("敲这块木片",Rect2(332,317,236,174),func(): tap_face(),"press")
	face_hit.mouse_filter=Control.MOUSE_FILTER_IGNORE; face_hit.discoverable=false
	button("重听第一张",759,548,280,func(): listen("first"))
	if not model.has("box"):
		button("撤掉最后一音",759,376,280,func(): teach("undo_note"); model.undo_note(); show("box"))
		button("重新敲一遍",759,420,280,func(): model.undo_note(true); show("box"))
		var latch=button("试开底扣",759,474,280,try_box)
		latch.treatment="primary"
	if model.has("box"):
		label("钥匙躺在弹出的底抽屉里。",775,416,375,23)
		rect_hot("拿钥匙去旧柜",Rect2(389,534,143,47),func(): show("cabinet"),"take")
	elif model.assist:
		label("录音，La → Do → La → Mi → Sol → Mi → La" if model.has("melody") else "完整试听后，可以用音名对照录音",754,182,440,17)

func select_face(value: int) -> void:
	if busy or value==face: return
	previous_face=face; book_moves=[value-face]
	perform("turn",func(): teach("turn"); face=value; track_action("转到 %s 面" % Model.NOTE_NAMES[face]); show("box"),.24)

func turn_face(direction: int) -> void:
	if busy: return
	previous_face=face; book_moves=[direction]
	perform("turn",func(): teach("turn"); face=posmod(face+direction,6); track_action("转到 %s 面" % Model.NOTE_NAMES[face]); show("box"),.42)

func tap_face() -> void:
	if model.has("box"): speak("已拿到钥匙，去打开右侧旧柜。" if not model.has("score") else "木盒机关已解开。"); return
	host.audio.effect("rain_note_%d" % face,-8)
	var before=model.knock.size(); model.tap(face)
	if model.knock.size()>before:
		model.remember_event("box",Model.NOTE_NAMES[face]+"，"+model.recorded_phrase())
		teach("tap_note")
	art.pulse=1
	if is_instance_valid(input_phrase): input_phrase.text=model.recorded_phrase()
	speak("已输入 %d / 7 个音符" % model.knock.size() if model.knock.size()<7 else "7 个音符已输满，点击“试开底扣”进行验证。")

func try_box() -> void:
	if model.try_box(): perform("drawer",func(): show("box"); speak("底抽屉弹开了，里面是一把柜门钥匙。"),.75)
	else: speak(model.error)

func cabinet_ui() -> void:
	if model.has("score"):
		label("暗格里留着一张谱纸。\n左下角的墨痕，\n书脊上好像也有。",816,287,352,25)
		rect_hot("带谱纸看书架",Rect2(347,305,339,127),func(): show("shelf"),"take")
	else:
		label("柜门很旧，锁孔却常被擦拭。",776,207,398,21)
		var b=rect_hot("用钥匙打开",Rect2(580,368,65,91),func():
			if model.has("box"): perform("cabinet",func(): teach("unlock"); model.unlock(); show("cabinet"); speak("旧柜暗格打开了，里面有一张折叠的谱纸。"),1.0)
			else: speak("柜门锁着，需要对应的钥匙。"))
		b.disabled=false
		if not model.has("box"): speak("先看看包裹里的木盒。")

func shelf_ui() -> void:
	if not model.has("score"):
		guide.text="书脊线条未连通，先从旧柜中获取谱纸线索"
		speak("用刚才拿到的钥匙打开旧柜。" if model.has("box") else "先解开木盒谜题拿到钥匙。" if model.has("parcel") else "先调查柜台下方的包裹。")
		label("还没找到对照用的谱纸",95,253,330,24)
		button("去开旧柜" if model.has("box") else "回到木盒" if model.has("parcel") else "先看纸包",95,324,280,func(): show("cabinet" if model.has("box") else "box" if model.has("parcel") else "room"))
		for i in range(5):
			rect_hot("查看书脊%d"%i,Rect2(491+i*114,254,88,257),func(): speak("书脊上的线条需要排成连贯通路，先从旧柜中获取谱纸。"))
		return
	label("谱纸只留下了两端",105,202,328,22)
	guide.text="线条已连通，点击右侧卡扣拉开背板" if model.has("shelf") else "点击两本书互换位置，选中可点击“翻面”，连通左右端点"
	if not model.has("shelf"): add_book_flip()
	label("连续接通 %d / 5 段" % model.connected_books(),107,388,320,18,Design.ACCENT)
	if model.has("shelf"):
		rect_hot("拉开背板" if not model.has("second") else "查看第二张",Rect2(1080,250,47,262),func():
			perform("shelf",func(): model.take_second(); show("repair"); speak("书籍是中空的，夹层里放着第二张唱片。"),1.15))
		speak("书脊线条已接通，点击右侧卡扣拉开背板。")

func add_book_flip() -> void:
	button("把选中的书翻面",90,442,327,func():
		if selected_book<0: speak("先点一本书，看看它的两端")
		else: perform("book_flip",func(): teach("flip_book"); model.flip_book(selected_book); track_action("第 %d 本书翻面" % (selected_book+1)); selected_book=-1; show("shelf"),.36))

func book_at(p: Vector2) -> int:
	for i in range(5):
		if Rect2(491+i*114,254,88,257).has_point(p): return i
	return -1

func select_book(index: int) -> void:
	if not model.has("score") or model.has("shelf"): return
	if selected_book<0: teach("select_book"); selected_book=index; track_action("选中第 %d 本书" % (index+1))
	else:
		swap_books(selected_book,index); return
	show("shelf")

func swap_books(a: int,b: int) -> void:
	if not model.has("score") or model.has("shelf"): return
	book_moves=[a,b]
	perform("books",func(): teach("swap_books"); model.swap_books(a,b); track_action("交换第 %d、%d 本书，当前顺序 %s" % [a+1,b+1,str(model.books)]); selected_book=-1; show("shelf"),.55)

func tray_center(id: int) -> Vector2:
	# Match target sector orientation but separate pieces on the work mat.
	return Vector2(804+(id%2)*204,262+floori(id/2.0)*124)

func piece_at(p: Vector2) -> int:
	for i in range(6):
		if model.pieces.has(i): continue
		var d=p-tray_center(i)
		var start=i*TAU/6-PI/2+model.rotations[i]*TAU/3
		if d.length()<94 and fposmod(d.angle()-start,TAU)<=TAU/6: return i
	return -1

func target_sector(p: Vector2) -> int:
	var d=p-Vector2(420,389)
	if d.length()>170: return -1
	return int(fposmod(d.angle()+PI/2,TAU)/(TAU/6))%6

func repair_ui() -> void:
	if not model.has("second"): show("shelf"); return
	if not model.has("loosened"):
		guide.text="按住接缝从内向外划动刮除旧胶" if cleaning else "接缝被旧胶封死，点击右侧清理工具开始清理"
		if not cleaning: rect_hot("拿起清理工具",Rect2(825,421,186,100),func(): teach("tool"); cleaning=true; show("repair"),"take")
		else:
			clean_counter=label("已清理 %d / 6 条接缝" % model.clean_seams.count(true),816,267,345,24)
			button("分步清理一条",805,548,286,func():
				var seam=model.clean_seams.find(false)
				perform("glue",func(): teach("scrape"); model.clean_seam(seam); track_action("清理第 %d 条接缝，已完成 %d / 6" % [seam+1,model.clean_seams.count(true)]); show("repair"),.55))
	elif model.has("repaired"):
		label("这些纹路接上了。\n颜色倒不一样。",792,267,376,28)
		guide.text="修复完成，把第二张放到唱机上"
		button("放到唱机上",810,467,269,func(): selected_record=2; show("player"))
	else:
		guide.text="点击拿起碎片，滚轮可旋转角度，点击底盘对应位置放下"
		button("放回托盘",1071,566,123,func(): cancel_piece()).tooltip_text="也可以点空白、按 Esc 或右键取消"
		button("接缝放大",91,194,157,func(): inspected_seam=posmod(inspected_seam+1,6); show("repair"))
		label("接缝 %d / 6" % (inspected_seam+1),272,205,250,17,Design.MUTED)
		label("比较接缝两侧\n纹路的高度",91,309,150,17,Design.MUTED)
		button("旋转碎片",820,566,236,func():
			if selected_piece>=0: perform("rotate",func(): teach("rotate_piece"); var piece=selected_piece; model.rotate_piece(piece); track_action("第 %d 片旋转到角度 %d" % [piece+1,model.rotations[piece]]); show("repair"),.35)
			else: speak("先选一片碎片。"))
		var trial=button("轻推唱片试转",197,566,425,func():
			trial_seam=model.first_record_gap()
			if trial_seam>=0: inspected_seam=trial_seam
			if model.verify_record(): perform("test_record",func(): trial_seam=-1; show("repair"); speak("唱片表面沟槽已完全闭合，拼接成功！"),1.05)
			else:
				var problem=model.error
				perform("record_jam",func(): show("repair"); speak(problem),.72))
		trial.treatment="primary"

func cancel_piece() -> bool:
	if view!="repair" or selected_piece<0: return false
	selected_piece=-1; held_piece=-1; dragging=false
	track_action("碎片放回托盘")
	show("repair"); speak("放回托盘了，已经摆好的碎片会保留")
	return true

func begin_piece_drag(at: Vector2) -> int:
	var id=piece_at(at)
	if id>=0: return id
	var slot=target_sector(at)
	if slot>=0: return int(model.pieces[slot])
	return -1

func archive_record() -> void:
	if busy or model.has("filed") or not model.has("tag"): return
	if model.climax.stage!="resolved": show("climax"); return
	perform("file",func(): teach("archive"); model.finish(); show("ending"); speak("今天就收到这里"),1.25)

func flip_tag() -> void:
	tag_previous_back=tag_back
	perform("tag_flip",func():
		teach("tag_flip"); tag_back=not tag_back
		if tag_back: model.mark("next_hint","取件签背面有被旧笔尖压出的三号柜，正面的字是后来写的")
		show("ending"); speak("旧笔迹压透了纸，三号柜" if tag_back else "正面的两行字还留在这里"),.62)

func gesture(from: Vector2,to: Vector2,item: int) -> void:
	if host.carry.busy or busy: return
	match view:
		"box":
			if not Rect2(290,215,390,355).has_point(from): return
			if absf(to.x-from.x)>35: turn_face(1 if to.x>from.x else -1)
			elif to.distance_to(from)<18: tap_face()
		"shelf":
			var target=book_at(to)
			if item>=0 and target>=0:
				if item!=target: swap_books(item,target)
				else: select_book(item)
		"repair":
			if not model.has("loosened") or model.has("repaired"): return
			var target=target_sector(to)
			var moved=from.distance_to(to)>18
			if moved and item>=0:
				teach("select_piece"); selected_piece=item
				if model.pieces.has(item): model.remove_piece(model.pieces.find(item))
				track_action("拿起第 %d 片碎片" % (item+1))
			elif item>=0 and (target<0 or selected_piece<0):
				if selected_piece==item: cancel_piece(); return
				teach("select_piece"); selected_piece=item
				if model.pieces.has(item): model.remove_piece(model.pieces.find(item))
				track_action("拿起第 %d 片碎片" % (item+1))
				show("repair"); speak("拿起来了，滚轮可以旋转，点空白放回托盘"); return
			if selected_piece>=0 and target>=0:
				teach("place_piece"); var displaced=model.exchange_piece(selected_piece,target)
				if displaced==-2: return
				track_action("第 %d 片放入第 %d 扇区%s" % [selected_piece+1,target+1,"，换出第 %d 片" % (displaced+1) if displaced>=0 else ""])
				selected_piece=displaced
				show("repair"); speak("两片换过来了，手里这片也可以继续放" if displaced>=0 else "放下了，可以点起来重排")
			elif item<0 or moved: cancel_piece()
		"file":
			if not Rect2(348,124,272,272).has_point(from): return
			if to.distance_to(from)<18 or Rect2(235,345,432,225).has_point(to): archive_record()
			else: speak("把唱片拖到封套的开口，或点一下唱片收好")

func scrape_glue(from: Vector2,to: Vector2) -> void:
	if not cleaning or model.has("loosened"): return
	for sample in range(1+ceili(from.distance_to(to)/8)):
		var p=from.lerp(to,float(sample)/maxf(1,ceili(from.distance_to(to)/8)))-Vector2(420,389)
		var radius=p.length()
		if radius<40 or radius>168: continue
		var seam=posmod(roundi((p.angle()+PI/2)/TAU*6),6)
		var direction=Vector2.from_angle(Geometry.seam_angle(seam))
		if absf(p.cross(direction))>13 or model.clean_seams[seam]: continue
		clean_trace[seam][0]=minf(clean_trace[seam][0],radius); clean_trace[seam][1]=maxf(clean_trace[seam][1],radius)
		if clean_trace[seam][1]-clean_trace[seam][0]>65: teach("scrape"); model.clean_seam(seam); track_action("清理第 %d 条接缝，已完成 %d / 6" % [seam+1,model.clean_seams.count(true)])
	if is_instance_valid(clean_counter): clean_counter.text="已清理 %d / 6 条接缝" % model.clean_seams.count(true)
	if model.has("loosened"): show("repair"); speak("接缝旧胶已刮除干净，现在可以开始拼合唱片了。")

func player_ui() -> void:
	if not model.has("parcel"): show("room"); return
	if selected_record==0: selected_record=2 if model.has("repaired") else 1
	var audition="播放第一张" if selected_record==1 else "合起来试听"
	rect_hot(audition,Rect2(655,245,81,205),func():
		if listening: stop(); speak("唱针抬起来了。")
		else: listen("first" if selected_record==1 else speed_mode()),"use")
	stop_button=button("停止试听",197,561,190,func(): stop(); speak("唱针抬起来了"))
	stop_button.disabled=not listening
	var assist_switch=host.toggle(host.overlay,"声音辅助",Rect2(170,190,245,40),model.assist,toggle_assist)
	assist_switch.tooltip_text="将录音显示成可比较的文字，不会自动解开机关"
	guide.text="点击唱臂落针播放，再次点击抬起暂停"
	if model.has("repaired"):
		rect_hot("换上第一张",Rect2(855,235,123,147),func(): selected_record=1; perform("record",func(): show("player"),.6))
		rect_hot("换上第二张",Rect2(1010,235,123,147),func(): selected_record=2; perform("record",func(): show("player"),.6))
		if selected_record==2:
			var lever=preload("res://scripts/rain_speed.gd").new(); lever.chapter=self; host.overlay.add_child(lever)
			label("慢",496,524,44,16); label("快",723,524,44,16)
			speed_readout=label("转速，%d / 100" % model.speed,498,558,219,17)
			button("减速",398,546,86,func(): adjust_speed(model.speed-5); track_action("转速调整为 %d" % model.speed); model.save())
			button("加速",707,546,86,func(): adjust_speed(model.speed+5); track_action("转速调整为 %d" % model.speed); model.save())
			button("只听深色侧",824,402,179,func(): listen("low"))
			button("只听浅色侧",1010,402,179,func(): listen("high"))
			if not model.has("joined"): add_offset_control()
		guide.text="点击封套更换唱片，点击唱臂落针，拖动拨杆调节转速"
		if selected_record==2: guide.text="先分别试听两侧录音，再调节转速与起点使敲击声重合"
		rect_hot("翻看维修夹",Rect2(857,468,273,70),func(): speak(model.sync_feedback()))
		if model.has("joined") and selected_record==2:
			guide.text="两侧录音已完全对齐，点击进入回忆"
			rect_hot("沿着声音想起",Rect2(363,343,86,86),func(): show("memory"))
			var enter=button("沿着脚步进入回忆",829,543,335,func(): show("memory"))
			enter.treatment="primary"
			speak("两侧录音已完全对齐！")
	else:
		label("唱片标签上的木盒，\n与包裹里那只一样",855,249,317,24)
		rect_hot("回到木盒",Rect2(889,416,159,146),func(): show("box"))
	if model.assist:
		label("第一张，La → Do → La → Mi → Sol → Mi → La" if selected_record==1 and model.has("melody") else "第二张，深色与浅色的敲击可在维修纸上对照" if selected_record==2 else "完整试听后，会记下录音中的声音",178,240,625,17)

func add_offset_control() -> void:
	button("浅色起点，%d" % (model.record_offset+1),834,558,330,func():
				teach("offset"); model.set_offset(model.record_offset+1); track_action("浅色录音起点调整为 %d" % (model.record_offset+1)); stop(); show("player"); speak("已调整浅色录音起点，再次试听比对敲击位置。"))

func adjust_speed(value: float) -> void:
	if not is_equal_approx(value,model.speed): teach("speed")
	model.speed=clampf(roundf(value/5)*5,0,100)
	if listening and playback_kind=="middle":
		# Audition position remains continuous as the lever selects an authored mix.
		var at=host.audio.record_player.get_playback_position()
		host.audio.play_record(mix_name(),1,false,at)
	if is_instance_valid(speed_readout): speed_readout.text="转速，%d / 100" % model.speed
	speak(model.sync_feedback())

func mix_name() -> String:
	return "rain_sync_%02d_%d" % [clampi(roundi(model.speed/5),0,20),model.record_offset]

func speed_mode() -> String:
	return "middle"

func listen(mode: String) -> void:
	if mode=="first": teach("listen_first")
	stop(); listening=true; playback_kind=mode
	if is_instance_valid(stop_button): stop_button.disabled=false
	var current=serial
	var names={"first":"rain_melody","low":"rain_side_dark","high":"rain_side_light","middle":"rain_middle","route":"rain_route","bell":"rain_bell"}
	host.audio.play_record(mix_name() if mode=="middle" else names[mode],1,false)
	var descriptions={"first":"La → Do → La → Mi → Sol → Mi → La，末尾留着一拍","low":"深色侧留下脚步，还有间隔不同的三下敲击","high":"浅色侧留下门铃，三下敲击却从另一处开始","middle":"两侧的敲击正在对照","route":"摩擦声 → 短敲声 → 带余响的敲声 → 半声铃响","bell":"风铃轻轻响了一次"}
	speak(descriptions[mode] if model.assist else "正在播放试听，点击停止可随时中断")
	host.get_tree().create_timer(host.audio.record_player.stream.get_length()).timeout.connect(func():
		if serial!=current or not host.rain_active: return
		listening=false
		if is_instance_valid(stop_button): stop_button.disabled=true
		var heard=mode
		if heard in ["low","high"]: teach("heard_"+heard)
		model.hear(heard)
		if heard=="middle" and model.has("joined"):
			show("player"); speak("先这样听。门后的那一段，好像就在眼前。")
		elif heard=="middle": speak("敲击声未重合：请调速度控制间隔，调起点对齐位置。" if model.has("low") and model.has("high") else "请先分别完整试听深色侧和浅色侧录音。")
		else:
			if view=="player" and mode=="first": show("player")
			speak(descriptions[mode] if model.assist else "听完了，这一段已记进调查记录"))

func route_choices() -> Array:
	return ["grass","wood","threshold"]

func memory_ui() -> void:
	if not model.has("joined"): show("player"); return
	if not model.has("door"):
		button("重听那段脚步",79,190,250,func(): listen("route"))
		guide.text="点击地面试听声音，与录音一致时再次点击确认前进"
		for i in range(3):
			var index=i
			var title="迈出这一步" if route_preview==i else ["试踏草地","试踏木板","试踏门槛"][i]
			var points=[]
			for p in Geometry.ROUTE_POLYGONS[i]: points.append([p.x,p.y])
			hot(title,points,func():
				if route_preview==index:
					teach("walk"); var okay=model.walk(route_choices()[index]); route_preview=-1
					track_action("走向%s，%s，已走 %d / 3 步" % [["草地","木板","门槛"][index],"通过" if okay else "未通过",model.route_step])
					perform("step" if okay else "misstep",func(): show("memory"); speak("" if okay else model.error),.85)
				else:
					teach("preview_step"); route_preview=index; track_action("试踏%s，听到%s" % [["草地","木板","门槛"][index],["摩擦声","短敲声","空响"][index]]); host.audio.effect("rain_"+route_choices()[index],-6)
					show("memory")
					speak({"grass":"草叶擦过鞋边。","wood":"实木板上，一声短促的脚步。","threshold":"门槛里面有一点空响。"}[route_choices()[index]] if model.assist else "再点这里，往前走。"))
		var route_assist=host.toggle(host.overlay,"声音辅助",Rect2(79,244,245,40),model.assist,toggle_assist)
		if model.assist and model.has("route_heard"): label("录音，摩擦声 → 短敲声 → 带余响的敲声",350,203,763,20)
		elif model.assist: label("先重听录音，再对照各处的声音",350,203,690,20)
		label("已经走过 %d / 3 步" % model.route_step,81,318,285,20,Design.MUTED)
	else:
		if model.has("memory_exchange"):
			guide.text="已经走进店里，门还替我留着"
			label("门槛已经在身后",820,287,350,27)
			label("雨声留在外面，风铃没有再响",820,339,353,22)
			button("回到店里",824,535,284,func():
				if model.return_shop(): show("room"); speak("已回到店内，门边风铃上系着一条布带。"))
			return
		rect_hot("看那只手",Geometry.MEMORY_HAND,func(): memory_detail("hand","他一只手扶着门，另一只手空着，门还挺重"))
		rect_hot("看门缝",Geometry.MEMORY_GAP,func(): memory_detail("gap","雨没有落进来。"))
		rect_hot("看门槛",Geometry.MEMORY_STEP,func(): memory_detail("step","以前要抬很高的脚。"))
		rect_hot("看风铃",Geometry.MEMORY_BELL,func(): memory_detail("bell","铃舌被布带裹住了，刚才只响了一半"))
		label("门边的人",79,444,280,26)
		label({"hold":"他留在门边等着","guard":"他重新扶稳了门","invite":"门槛前空出了位置","yield":"我接住了门的重量"}[model.npc_last],79,488,312,21)
		if not model.has("memory_exchange"):
			button("等一等",824,345,284,func(): npc_action("wait"))
			button("退后半步",824,400,284,func(): npc_action("back"))
			if model.has("memory_hand"): button("伸手扶门",824,455,284,func(): npc_action("support"))
			button("走进门里" if model.npc_last in ["yield","invite"] else "试着靠近",824,514,284,func(): npc_action("step"))
		else:
			button("回到店里",824,535,284,func():
				if model.return_shop(): show("room"); speak("已回到店内，门边风铃上系着一条布带。"))

func npc_action(action: String) -> void:
	if busy or model.has("memory_exchange"): return
	previous_npc=model.npc_last
	var was_inside=model.has("memory_exchange")
	var context=director.prepare(model,action)
	if context.is_empty(): return
	busy=true; speak("手停了一下")
	var token=serial
	last_decision=await director.choose(host,context)
	busy=false
	if token!=serial or view!="memory": return
	teach("npc_action"); var reply=director.apply(model,last_decision,action)
	var entering=model.has("memory_exchange") and not was_inside
	perform("enter_door" if entering else "npc_"+model.npc_last,func(): show("memory"); speak(reply),1.45 if entering else 1.35 if model.npc_last=="yield" else .7)

func memory_detail(id: String,value: String) -> void:
	teach("observe"); model.inspect_memory(id); show("memory"); speak(value)

func bell_ui() -> void:
	if not model.has("returned"):
		label("铃舌被一条浅色布带绑住了。\n先前好像没有留意过。",827,247,343,25)
		if model.has("parcel"): button("对照旧照片",832,521,269,func(): show("photo"))
	elif not model.has("tag"):
		label("照片上的，也是这条布带。",812,231,362,25)
		rect_hot("解开布带",Rect2(496,327,123,169),func():
			perform("untie",func(): teach("untie"); model.untie(); show("bell"); speak("给小满。下雨就晚一点，东西给你留着。"),1.2))
	else:
		label("给小满",779,395,291,28,Color("#343f38"))
		label("下雨就晚一点，\n东西给你留着。",779,444,290,23,Color("#454c40"))
		label("取件签背后还夹着三格胶片",748,553,340,18,Design.MUTED)
		button("轻轻摇一下",338,590,238,func(): listen("bell"))
		button("带回柜台",780,590,300,func(): show("file"))

func file_ui() -> void:
	if not model.has("tag"): show("room"); return
	label(model.Climax.MEMORIES[model.climax.choice] if model.climax.choice>=0 else "末尾空了一拍\n原样保留",791,320,289,26,Color("#333d37"))
	label("选中的记忆放在旁边\n一起收进封套",770,470,357,24)
	guide.text="点击或拖动唱片放入封套完成归档"
	var record=rect_hot("把唱片收进封套",Rect2(348,190,270,206),archive_record)
	record.mouse_filter=Control.MOUSE_FILTER_IGNORE

func ending_ui() -> void:
	tag_content()
	label("第一章，已归档",770,471,350,28)
	# The tag itself is the action. There is no detached target below the paper.
	var tag=rect_hot("翻回取件签正面" if tag_back else "翻看取件签背面",Rect2(764,283,318,151),flip_tag,"inspect")
	tag.set_meta("tutorial_target","tag_flip")
	tag.hint_caption=tag.text
	tag.marker_position=Vector2(295,130)
	tag.visual_contours=[PackedVector2Array([Vector2.ZERO,Vector2(318,0),Vector2(318,151),Vector2(0,151)])]
	var actions=[
		["再看看店里",func(): show("room")],
		["查看另一面的记忆",func(): show("climax")],
		["午后的新包裹" if model.overload.stage=="arrival" else "继续，母盒里的记忆" if model.overload.stage!="waiting" else "查看寄出的母盒",func(): show("overload")],
		["选项设置",func(): persist(); stop(); host.show_settings()],
		["回到主界面",func(): persist(); host.show_title()]
	]
	for i in range(actions.size()):
		button(actions[i][0],24+i*246,641,232,actions[i][1])

func tag_content() -> void:
	if tag_back: label("背面，旧字留下的压痕",780,445,340,18,Design.MUTED)

func notes_ui() -> void:
	var clues_tab=button("线索",753,187,113,func(): notes_tab="clues"; show("notes"))
	var actions_tab=button("操作",875,187,113,func(): notes_tab="actions"; show("notes"))
	var hints_tab=button("提示",997,187,113,func(): notes_tab="hints"; show("notes"))
	clues_tab.selected=notes_tab=="clues"
	actions_tab.selected=notes_tab=="actions"
	hints_tab.selected=notes_tab=="hints"
	var scroll=ScrollContainer.new(); scroll.position=Vector2(97,189); scroll.size=Vector2(597,417); host.overlay.add_child(scroll)
	var content=RichTextLabel.new(); content.custom_minimum_size=Vector2(564,0); content.fit_content=true; content.scroll_active=false
	content.add_theme_font_size_override("normal_font_size",20); scroll.add_child(content)
	if notes_tab=="clues":
		content.bbcode_enabled=true
		content.text="已经记下的事\n\n"
		for entry in model.entered_notes():
			content.text+="[url=%s][color=#d3a367]%s[/color][/url]\n%s\n\n" % [entry.id,entry.title,Copy.wrap(entry.text,Design.FONT,20,540,true)]
		content.meta_clicked.connect(func(id):
			for entry in model.entered_notes():
				if entry.id==str(id): open_source(entry.id,entry.view); return)
		if model.notes.is_empty(): content.text+="柜台下面露出一角湿纸。"
	else:
		content.bbcode_enabled=true
		content.text=("操作回看" if notes_tab=="actions" else "提示回看")+"\n\n"
		var count=0
		for i in range(model.event_log.size()):
			var entry=model.event_log[i]
			if notes_tab=="hints" and entry.kind!="hint": continue
			count+=1
			content.text+="[url=%d][color=#d3a367]%s%s[/color][/url]\n%s\n\n" % [i,TITLES.get(entry.view,entry.view),"，提示" if entry.kind=="hint" else "",Copy.wrap(entry.text,Design.FONT,20,540,true)]
		content.meta_clicked.connect(func(index): open_history_entry(int(index)))
		if count==0: content.text+="还没有记录"
	label("点记录标题，可以回到对应场景",747,260,430,20)
	button("给我一点提示",753,339,363,reveal_hint)
	if model.has("parcel"): button("重听第一张",753,439,363,func(): listen("first"))
	if model.has("joined"): button("重听脚步",753,507,363,func(): listen("route"))

func open_history_entry(index: int) -> void:
	if index<0 or index>=model.event_log.size(): return
	var target: String=model.event_log[index].view
	if target in ["climax","overload"] or TITLES.has(target):
		remember_record_return(target)
		show(target)

func reveal_hint() -> void:
	var stage=model.objective()
	if hint_stage!=stage: model.hint_level=0; hint_stage=stage
	model.hint_level=mini(3,model.hint_level+1); model.save()
	var hints=[stage,stage,stage]
	if model.has("parcel") and not model.has("box"):
		hints=["先去唱机完整听完唱片，音符为 Do-Re-Do-Sol-La-Sol-Do","木盒六面对应不同音符，正反转动可切换，敲击正面发音","完整敲满 7 个音符后，点击“试开底扣”即可弹开抽屉获得钥匙"]
	elif model.has("score") and not model.has("shelf"):
		hints=["旧柜里的谱纸标注了通路的最左端和最右端高度","书脊上的线条高度必须首尾相连，选中书本可点击“翻面”颠倒两端","先找出能连上最左侧圆点的书，再逐本往右对接，全部接通后卡扣弹开"]
	elif model.has("second") and not model.has("repaired"):
		if not model.has("loosened"):
			hints=["接缝被旧胶封住：点击右侧清理工具，沿接缝从内向外划动刮除旧胶","刮除全部 6 条缝隙里的旧胶后，才能开始拿取碎片","清理进度会自动保留，可分步逐条刮除"]
		else:
			hints=["旧胶已清除，比较每片碎片边缘的沟槽纹路","点击碎片可拿起，滑动鼠标滚轮或点击旋转调整角度，使其与相邻沟槽对齐","点击“试转”可测试唱针通路，若卡住会显示断开缝隙，调整对应碎片即可"]
	elif model.has("repaired") and not model.has("joined"):
		hints=["深色与浅色录音均包含 3 声敲击：调节转速可缩放敲击间隔，调整起点可平移位置","先调整转速让两边的敲击间隔一致，再调整起点使敲击声完全重合","两边敲击声完全重合后，点击合听即可进入回忆场景"]
	elif model.has("joined") and not model.has("door"):
		hints=["重听脚步录音，依次为：湿草沙沙声 → 实木短促声 → 门槛空心咚声","点击路面不同位置可试听声音，与录音顺序匹配时再次点击确认迈步","走错会停留在当前路口，不会重置已走过的正确路线"]
	elif model.has("door") and not model.has("memory_exchange"):
		hints=["先点击观察门边的人、门缝和风铃获取线索","对方处于防备状态：先选择等待或退后降低对方戒备","当对方动作松动后，选择配合接门或迈步，即可顺利进门"]
	model.remember_event(return_view,hints[model.hint_level-1],"hint")
	speak(hints[model.hint_level-1])
