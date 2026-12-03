extends SceneTree
# Read-only visual inventory of production screens. All saves stay in capture output.
const Main=preload("res://scenes/main.tscn")
const State=preload("res://scripts/state.gd")
const Prefs=preload("res://scripts/preferences.gd")
var h
var out="E:/LoseToLoop/场景文字差分_v0.4.6"
var entries:Array=[]
var group=""
var checkpoint=0

func _initialize() -> void:
	call_deferred("run")

func settle(seconds:float=.13) -> void:
	await create_timer(seconds).timeout
	await process_frame
	await RenderingServer.frame_post_draw

func texts(node:Node, values:Array) -> void:
	if node is CanvasItem and not node.is_visible_in_tree(): return
	if node is Label or node is Button or node is RichTextLabel:
		var value=str(node.text).strip_edges()
		if not value.is_empty() and value not in values: values.append(value)
	for child in node.get_children(): texts(child,values)

func shot(name:String, note:String="") -> void:
	await h.await_idle()
	await settle()
	var filename="%03d_%s_%s.png" % [entries.size()+1,group,name]
	var img=h.get_viewport().get_texture().get_image()
	var err=img.save_png(out+"/"+filename)
	if err!=OK: push_error("Screenshot failed: "+filename); quit(1); return
	var visible:Array=[]; texts(h.root,visible)
	entries.append({"file":filename,"group":group,"variant":name,"note":note,"page":h.page,"checkpoint":checkpoint,"size":[img.get_width(),img.get_height()],"visible_ui_text":visible,"flags":h.state.flags.duplicate(),"day":h.state.day})
	var f=FileAccess.open(out+"/截图索引.json",FileAccess.WRITE); f.store_string(JSON.stringify(entries,"\t")); f.close()
	print("CAPTURE ",entries.size()," ",filename)

func clean_lab() -> void:
	if is_instance_valid(h.puzzle_lab):
		h.puzzle_lab.stop_transient()
		h.puzzle_lab.get_parent().remove_child(h.puzzle_lab)
		h.puzzle_lab.queue_free(); h.puzzle_lab=null

func set_checkpoint(level:int) -> void:
	clean_lab(); h.stop_playback(); h.heard_reads.clear(); h.pending_reward=-1
	h.clear(h.overlay); h.dismiss_reward()
	h.state=State.new(); h.state.save_path=out+"/capture-save.json"; h.state.muted=true
	h.audio.set_mute(true); h.started=true; h.reveal_objects=false; h.memory_time=-1
	checkpoint=level
	if level>=1: h.state.mark("parcel")
	if level>=2: h.state.complete_puzzle(0)
	if level>=3: h.state.complete_puzzle(1)
	if level>=4: h.state.complete_puzzle(2)
	if level>=5:
		h.state.mark("needle_box"); h.state.mark("sleeve")
		h.state.rpm=33; h.state.needle=1
	if level>=6: h.state.save_fragment("a",6)
	if level>=7: h.state.match_musicbox(1)
	if level>=8: h.state.close_day()
	if level>=9: h.state.environment=true; h.state.save_fragment("b",6)
	if level>=10: h.state.offset=1; h.state.save_fragment("compare",6)
	if level>=11: h.state.complete_puzzle(3)
	if level>=12: h.state.link_evidence("photo","musicbox")
	if level>=13: h.state.complete_puzzle(4)
	if level>=14: h.state.complete_puzzle(5)
	if level>=15: h.state.install_core()
	if level>=16: h.state.mark("memory_started")
	if level>=17:
		for piece in ["keys","stool","hand"]: h.state.observe_memory(piece)
	if level>=18: h.state.remember_as(0)
	if level>=19: h.state.finish_chapter()
	h.location="counter"; h.world.visible=true; h.page="room"; h.refresh_room()
	assert(checkpoint==level and (level==0 or h.state.has("parcel")),"Capture checkpoint failed")

func room(id:String) -> void:
	h.clear(h.overlay); h.page="room"; h.location=id; h.refresh_room()

func press(caption:String) -> void:
	var b=h.find_button(h.root,caption)
	if b==null: push_error("MISSING BUTTON: "+caption); quit(2); return
	b.pressed.emit()
	await h.await_idle(); await settle()

func show(method:String,name:String) -> void:
	h.call(method); await shot(name)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--text-output="): out=arg.trim_prefix("--text-output=")
	DirAccess.make_dir_recursive_absolute(out)
	var p=Prefs.new(); p.path=out+"/capture-preferences.cfg"; p.fullscreen=false; p.set_resolution(Vector2i(1920,1080)); p.reduced_motion=true; p.custom_cursor=false; p.volume=0; p.save_settings()
	h=Main.instantiate(); h.preferences.path=p.path; h.state.save_path=out+"/capture-save.json"
	root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true; h.game_cursor.hide(); h.game_cursor.set_process(false)
	Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
	var motion=InputEventMouseMotion.new(); motion.position=Vector2(5,5); h.get_viewport().push_input(motion,true)
	await settle(.4)
	group="开屏"
	var splash=h.overlay.get_child(0)
	splash.set_process(false); splash.elapsed=1; splash.queue_redraw(); await shot("Quastars")
	splash.elapsed=3; splash.queue_redraw(); await shot("失谐周期")
	h.show_title()
	group="主菜单"
	await shot("无存档")
	set_checkpoint(8); h.state.save_game(); h.show_title()
	for i in range(3): h.menu.select(i); await shot("已有存档_"+str(i+1))
	h.menu_chosen(0); await shot("重新开始确认")
	group="主线场景"
	var names=["初到雨夜","拆开包裹","取得录音机","取得圆片","打开锁扣","取得细针与读法","记录空拍","音乐盒对应","次日开店","记录敲击","两盘对齐","取得照片","关联音乐盒","打开后室","带回机芯","装回机芯","回忆开始","回忆完整","命名便笺","第一张归档"]
	for level in range(names.size()):
		set_checkpoint(level)
		for id in ["counter","workbench","archive"]:
			room(id); await shot("%02d_%s_%s" % [level,names[level],id])
		await show("show_hint","%02d_想一想" % level)
	group="物件特写"
	for level in [0,1,4,19]:
		set_checkpoint(level); await show("show_parcel","包裹_阶段%d" % level)
	for level in [0,1,8]:
		set_checkpoint(level); await show("show_letter","纸条_阶段%d" % level)
	for level in [0,5,8]:
		set_checkpoint(level); await show("show_customer","柜台委托_阶段%d" % level)
		if level==0: await press("先调整转速"); await shot("柜台委托_错误判断")
	for level in [0,5]:
		set_checkpoint(level); await show("show_needles","唱针盒_阶段%d" % level)
	set_checkpoint(5); await show("show_sleeve","封套内页")
	room("workbench"); set_checkpoint(0); room("workbench"); h.show_sleeve(); await shot("封套未解锁反馈")
	set_checkpoint(11); await show("show_drawer","旧抽屉打开")
	for level in [11,12]:
		set_checkpoint(level); await show("show_photo","旧照片_阶段%d" % level)
	set_checkpoint(12); await show("memory_lead","机芯架签线索")
	for i in range(3): h.show_ledger(i); await shot("账本_"+["维修单","寄存单","后室架签"][i])
	for level in [0,6,7,14,15,18,19]:
		set_checkpoint(level); await show("show_musicbox","音乐盒_阶段%d" % level)
		if level==0:
			for caption in ["旋律速度相同","停在同一个地方","来自相同年份"]:
				h.show_musicbox(); await press(caption); await shot("音乐盒反馈_"+caption)
	set_checkpoint(7); h.close_shop(); await shot("第一日收店")
	group="场景反馈"
	for day_level in [0,8]:
		set_checkpoint(day_level); room("counter")
		h.say("雨已经停了，窗上还挂着昨天的水痕" if day_level==8 else "我没听见门铃，纸箱的底却已经湿透了")
		await shot("雨窗_阶段%d" % day_level)
	set_checkpoint(0); h.close_shop(); await shot("收店条件不足")
	set_checkpoint(19)
	for i in range(6):
		room(["counter","archive","workbench","archive","archive","archive"][i]); h.open_puzzle(i); await shot("机关已完成%d" % (i+1))
	for level in [0,3,5]:
		set_checkpoint(level); room("workbench"); h.show_repair("b"); await shot("唱片读取限制_阶段%d" % level)
	group="证据册"
	for level in [0,6,7,9,10,11,12,17]:
		set_checkpoint(level); h.show_journal(); await shot("收集进度_阶段%d" % level)
		for key in h.state.evidence:
			h.selected.assign([key]); h.build_journal(); await shot("阶段%d_详情_%s" % [level,key])
	set_checkpoint(12)
	for a in range(h.state.evidence.size()):
		for b in range(a+1,h.state.evidence.size()):
			h.selected.assign([h.state.evidence[a],h.state.evidence[b]]); h.build_journal(); await shot("双选_%s_%s" % [h.selected[0],h.selected[1]])
	h.selected.assign(["pause","knock"]); h.build_journal(); await press("尝试关联"); await shot("关联失败")
	group="唱片工作台"
	for level in [4,5]:
		for speed in [33,45]:
			for needle in [0,1]:
				if level==4 and needle==1: continue
				set_checkpoint(level); h.state.rpm=speed; h.state.needle=needle; h.show_repair("a")
				await shot("唱片01_阶段%d_%d转_针%d" % [level,speed,needle])
				h.listened=6; h.commit_fragment(); await shot("唱片01_记录反馈_%d_%d_%d" % [level,speed,needle])
	set_checkpoint(5); h.show_repair("a"); h.listened=2; h.commit_fragment(); await shot("试听不足")
	for item in [[5,"a",1.0],[5,"a",3.5],[4,"a",1.0],[8,"b",1.0],[9,"b",6.0],[9,"compare",1.0],[10,"compare",6.0]]:
		set_checkpoint(item[0]); h.show_repair(item[1]); h.playing=true; h.loop_time=item[2]; h.listened=item[2]; h._process(0)
		h.playing=false; await shot("试听中_%s_阶段%d_时间%.1f" % [item[1],item[0],item[2]])
	set_checkpoint(5); h.show_repair("a"); h.loop_time=2; h.listened=2; h.update_audition_ui(); await shot("暂停后继续试听")
	for env in [false,true]:
		set_checkpoint(8); h.state.environment=env; h.show_repair("b"); await shot("唱片02_"+str(env)); h.listened=6; h.commit_fragment(); await shot("唱片02_记录反馈_"+str(env))
	for offset in range(-2,3):
		set_checkpoint(9); h.state.offset=offset; h.show_repair("compare"); await shot("两盘比较_偏移%+d" % offset); h.listened=6; h.commit_fragment(); await shot("两盘比较_反馈%+d" % offset)
	set_checkpoint(8); h.show_repair("compare"); h.listened=6; h.commit_fragment(); await shot("比较_缺少敲击线索")
	group="回忆与结尾"
	for mask in range(8):
		set_checkpoint(15)
		for i in range(3):
			if mask & (1<<i): h.state.observe_memory(["keys","stool","hand"][i])
		h.start_memory(); await shot("回忆_已观察组合%d" % mask)
		for piece in ["keys","stool","hand"]:
			set_checkpoint(15)
			for i in range(3):
				if mask & (1<<i): h.state.observe_memory(["keys","stool","hand"][i])
			h.start_memory(); h.observe_memory(piece); await shot("回忆_组合%d_查看%s" % [mask,piece])
	set_checkpoint(17); await show("show_keepsake","命名前")
	for choice in [0,1]:
		set_checkpoint(17); h.state.remember_as(choice); h.show_keepsake(); await shot("便笺命名_"+h.state.record_name())
		for ledger in [false,true]:
			if ledger: h.state.mark("ledger_1")
			h.state.finished=true; h.state.mark("record_filed"); h.show_ending(); await shot("结尾_%s_读过寄存单%s" % [h.state.record_name(),str(ledger)])
			h.show_next_record(); await shot("第三张_未展开_"+h.state.record_name())
			h.state.mark("third_note"); h.show_next_record(); await shot("第三张_展开_"+h.state.record_name())
			h.state.flags.erase("third_note")
	group="机关差分"
	await puzzles()
	group="设置与许可"
	set_checkpoint(8); h.show_settings(); await shot("游戏内设置")
	h.started=false; h.show_settings(); await shot("主菜单设置")
	h.display_settings.open_frames(); await shot("帧率下拉选项"); h.display_settings.close_dropdown()
	h.display_settings.open_resolutions(); await settle()
	var scroll=h.display_settings.popup_scroll
	var bar=scroll.get_v_scroll_bar()
	var extent=maxf(0,bar.max_value-bar.page)
	for n in range(int(ceil(extent/200.0))+1):
		scroll.scroll_vertical=mini(int(extent),n*200); await shot("分辨率列表_%02d" % (n+1))
	h.display_settings.close_dropdown()
	h.preferences.fullscreen=true; h.preferences.volume=1; h.preferences.vsync=false; h.preferences.custom_cursor=true
	h.show_settings(); await shot("设置开关另一状态")
	h.preferences.fullscreen=false; h.preferences.volume=0; h.preferences.custom_cursor=false; h.show_settings()
	h.display_settings.mobile_override=true; h.clear(h.display_settings); h.display_settings.build(); h.update_layout(); await shot("移动端设置文字")
	h.show_credits(); await settle(.3)
	for child in h.overlay.get_children():
		if child is ScrollContainer:
			var sb=child.get_v_scroll_bar(); var last=maxf(0,sb.max_value-sb.page)
			for n in range(int(ceil(last/360.0))+1):
				child.scroll_vertical=mini(int(last),n*360); await shot("许可全文_%02d" % (n+1))
	var done=FileAccess.open(out+"/完成标记.txt",FileAccess.WRITE); done.store_string("v0.4.6\n截图数量：%d\n1920×1080 PNG\n" % entries.size()); done.close()
	print("TEXT_CAPTURE_COMPLETE ",entries.size()); quit()

func lab_report(value:String,name:String) -> void:
	h.puzzle_lab.report(value); h.puzzle_lab.build(); await shot(name)

func puzzles() -> void:
	var levels=[1,2,3,10,12,13]
	for i in range(6):
		set_checkpoint(levels[i]); h.open_puzzle(i); await shot("%d_初始" % (i+1))
		var l=h.puzzle_lab
		l.hint_shown=true; l.report(l.HINTS[i]); l.build(); await shot("%d_展开提示" % (i+1))
		l.hint_shown=false; l.report("先看看物件的变化，再听听声音"); l.build(); await shot("%d_收起提示" % (i+1))
		l.handle_back(); await shot("%d_暂停" % (i+1)); l.handle_back()
		l.m.muted=false; l.build(); await shot("%d_声音已开启" % (i+1)); l.m.muted=true; h.audio.set_mute(true)
		l.message=""; l.build()
		match i:
			0:
				await lab_report(l.m.knock(0),"1_敲普通木板")
				await lab_report(l.m.knock(4),"1_发现空腔")
				l.m.tool=true; await lab_report("这片金属够薄，应该能伸进木板缝里","1_取得金属片")
				l.m.tool_selected=true; l.build(); await shot("1_使用金属片")
				await lab_report(l.m.knock(0),"1_撬错位置")
				l.m.knock(4); l.win("暗格里藏着一台录音机，磁带竟然还能转"); await shot("1_完成")
			1:
				await lab_report("一步跨不了那么远，先走旁边那块","2_跨越失败")
				await lab_report("这块板钉得很牢，再听听那段脚步","2_掀板失败")
				l.start_listening(); l.listen_at=l.clock+100; l.build(); await shot("2_录音门铃")
				var words:Array=[]
				for kind in l.Model.ROUTE:
					words.append(l.MAT_NAMES[kind]); await lab_report("录音："+" → ".join(words),"2_录音提示%d" % words.size())
				l.listen_at=-1
				for cell in [Vector2i(1,2),Vector2i(1,1),Vector2i(2,1),Vector2i(2,0),Vector2i(3,0)]:
					l.m.walk(cell); var kind=l.Model.FLOOR[cell.y][cell.x]
					await lab_report("脚下是"+l.MAT_NAMES[kind]+"，走了 %d 步" % l.m.steps.size(),"2_路线第%d步" % l.m.steps.size())
				l.m.lift_floor(); l.win("就是这里，下面压着三张透明圆片"); await shot("2_完成")
				l.m.tile=Vector2i(0,2); l.m.steps=[]; l.m.visited=[l.m.tile]; await lab_report("回到门口了，重新走一遍吧","2_回到门口")
				for kind in ["glass","metal","water"]: await lab_report("脚下是"+l.MAT_NAMES[kind]+"，走了 1 步","2_脚步材质_"+kind)
			2:
				await lab_report("还没连成一条线，再转转看","3_过早输入")
				await lab_report("再看看缺口和同色箭头的位置","3_旋转未对齐")
				l.m.rotations=[2,5,1]; await lab_report("线连上了，从左往右读","3_圆片对齐")
				for k in [1,0]:
					l.m.symbol_input(k); await lab_report("记下了 %d 个图形" % l.m.symbols.size(),"3_图形进度%d" % l.m.symbols.size())
				l.m.symbol_input(0); await lab_report("顺序不对，沿亮线从左往右读","3_图形顺序错误")
				for k in [1,0,2]: l.m.symbol_input(k)
				l.win("听见卡扣响了，唱片终于能拿出来了"); await shot("3_完成")
			3:
				l.start_listening(); l.listen_at=l.clock+100; l.build(); await shot("4_开始录音")
				var words:Array=[]
				for word in ["杯沿轻碰","短摩擦 / 抽屉半开","铃响","长摩擦 / 抽屉全开"]:
					words.append(word); await lab_report("录音："+" → ".join(words),"4_录音提示%d" % words.size())
				l.listen_at=-1
				for act in ["cup","half","bell"]: l.reenact(act); await shot("4_复现%d" % l.m.sequence.size())
				l.reenact("cup"); await shot("4_复现顺序错误")
				for act in ["cup","half","bell","full"]: l.reenact(act)
				await shot("4_完成")
			4:
				await lab_report("门还没开，得让接收器一直听到铃声","5_过门失败")
				l.m.armed=true; await lab_report("录音机准备好了，按住铃，录两秒","5_开始采样")
				l.m.ringing=true; l.m.capture_time=1; l.set_process(false)
				await lab_report("松手铃声就停了，这样没法走过去","5_采样50百分比")
				l.m.sample=true; l.m.armed=false; l.m.capture_time=2; l.m.ringing=false
				await lab_report("录好了！试试让它循环，再搬到接收器旁边","5_采样完成")
				l.m.loop_on=true; await lab_report("把录音机拖近接收器","5_循环太远")
				l.m.machine_pos=Vector2(480,440); l.visual_gate=1; l.build(); await shot("5_接收器开门")
				l.m.loop_on=false; l.visual_gate=0; await lab_report("录音机停下了","5_停止循环")
				l.m.loop_on=true; l.m.cross_gate(); l.win("铃声留在了门边，你终于腾出了手"); await shot("5_完成")
			5:
				await lab_report("门还关着，让 A 在循环里一直响着试试","6_进门失败")
				l.m.record_source("A"); await lab_report("录下了 A，那边的机关动了","6_槽1采样A")
				l.m.slot=1; l.m.record_source("B"); await lab_report("录下了 B，那边的机关动了","6_槽2采样B")
				l.m.move_inside(); await lab_report("里面有个门闩，可以把门固定住","6_进入下层")
				l.m.enabled[1]=false; await lab_report("平台还没动，让 B 一直响着试试","6_B停止上楼失败")
				l.m.enabled[0]=false; await lab_report("门关了，插上门闩或者重新播放 A","6_A停止出门失败")
				l.m.enabled=[true,true]; l.m.latch(); await lab_report("门固定好了，A 可以腾出来了","6_固定门闩")
				l.m.ascend(); await lab_report("上来了，柜锁的声源就在这里","6_到达上层")
				await lab_report("C 管柜锁，B 管平台，两段都得留着","6_取芯失败")
				l.m.slot=1; l.m.record_source("C"); await lab_report(l.m.feedback,"6_替换B平台回落")
				l.m.record_source("B"); l.m.ascend(); l.m.slot=0; l.m.record_source("C"); await lab_report("录下了 C，那边的机关动了","6_保留B和C")
				l.m.open_cabinet(); await lab_report("拿到了，下楼把它带出去","6_拿到机芯")
				l.m.zone=1; await lab_report("回到下层了","6_机芯带回下层")
				l.m.leave(); l.win("机芯还完好，音乐盒应该又能转起来了"); await shot("6_完成")
		room("counter"); clean_lab(); h.refresh_room(); h.reward(i); await shot("%d_取得奖励通知" % (i+1))
	clean_lab()
