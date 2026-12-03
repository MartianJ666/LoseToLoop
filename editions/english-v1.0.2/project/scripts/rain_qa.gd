extends RefCounted
var host: Control
var chapter: RefCounted
var captures: String=""
var checks: int=0
var touch: bool=false
var legacy_before: String=""

func run_release(owner: Control) -> void:
	host=owner
	check(not OS.has_feature("rebuild_preview"),"Official export excludes independent preview feature")
	check(host.VERSION==str(ProjectSettings.get_setting("application/config/version")),"Exported game identifies the current release")
	check(OS.get_user_data_dir().replace("\\","/").ends_with("Godot/app_userdata/Lose To Loop English"),"English export uses its isolated save directory")
	await host.get_tree().create_timer(4.7).timeout
	var expected_title=("Lose To Loop v"+host.VERSION) if Localization.language=="en" else ("失谐周期 Lose To Loop v"+host.VERSION)
	check(host.get_window().title==expected_title,"Window title uses spaces and the active language")
	check(host.preferences.path=="user://preferences.cfg","Official preferences path")
	check(host.state.save_path=="user://chapter_demo.json","Official legacy save path")
	host.show_title(); host.new_game(); chapter=host.rain
	check(chapter.model.path=="user://rain_chapter_v1.json","Official chapter save path")
	chapter.opening.request_skip(); chapter.opening.request_skip()
	await host.get_tree().create_timer(1.6).timeout
	await welcome_controls()
	for caption in ["拿起湿纸包裹","分步操作","拉出绳头"]: await click(caption)
	check(chapter.view=="parcel" and chapter.model.parcel_step==1,"Official embedded scenes and actual input work")
	await click("操作与回顾")
	if not chapter.rewind_expanded:
		rewind_surface().set_expanded(true,false)
	await host.get_tree().create_timer(.5).timeout
	rewind_surface().undo_button.pressed.emit()
	await host.get_tree().process_frame
	check(chapter.model.parcel_step==0,"Official export undoes the rope action")
	rewind_surface().redo_button.pressed.emit()
	await host.get_tree().process_frame
	check(chapter.model.parcel_step==1,"Official export redoes the rope action")
	chapter.rewind.read_text("parcel","Previous test entry")
	chapter.rewind.read_text("parcel","Current test entry")
	rewind_surface().review_button.pressed.emit()
	await host.get_tree().process_frame
	check(chapter.review_active,"Official export opens previous text review")
	await click("回到当前")
	check(not chapter.review_active and chapter.model.parcel_step==1,"Review closes without changing puzzle progress")
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.model.parcel_step==1,"Official save resumes partial progress")
	print("RELEASE_EXPORT_OK: ",checks," checks, title, features, save directories, embedded resources and real input")
	chapter.stop()
	host.music.set_process(false); host.audio.set_process(false)
	host.music.shutdown(); host.audio.shutdown()
	await host.get_tree().create_timer(.15).timeout
	host.get_tree().quit()

func run_preview(owner: Control) -> void:
	host=owner
	check(OS.has_feature("rebuild_preview"),"Export contains independent preview feature")
	await host.get_tree().create_timer(4.7).timeout
	check(host.get_window().title.contains("主线重构预览"),"Window identifies preview")
	check(host.preferences.path=="user://rebuild_preview_preferences.cfg","Separate settings")
	check(host.state.save_path=="user://rebuild_preview_campaign.json","Separate legacy save")
	host.new_game(); chapter=host.rain
	check(chapter.model.path=="user://rain_rebuild_preview.json","Separate chapter save")
	chapter.opening.request_skip(); chapter.opening.request_skip()
	await host.get_tree().create_timer(1.6).timeout
	await welcome_controls()
	for caption in ["拿起湿纸包裹","分步操作","拉出绳头"]: await click(caption)
	check(chapter.view=="parcel" and chapter.model.parcel_step==1,"Embedded assets and physical manipulation work")
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.model.parcel_step==1,"Exported save resumes")
	print("PREVIEW_EXPORT_OK: embedded resources, actual UI, independent profiles, resume")
	chapter.stop(); host.music.set_process(false); host.audio.set_process(false)
	host.music.shutdown(); host.audio.shutdown()
	await host.get_tree().create_timer(.15).timeout
	host.get_tree().quit()

func welcome_controls() -> void:
	var controls=host.overlay.get_children().filter(func(n): return n.has_method("capsule_rect"))
	if not controls.is_empty() and chapter.controls_teaching:
		await click("操作与回顾")
		await host.get_tree().create_timer(.5).timeout
		await click("知道了")
		await host.get_tree().create_timer(.4).timeout

func rewind_surface() -> Control:
	for control in host.overlay.get_children():
		if control.has_method("set_expanded") and "undo_button" in control:
			return control
	check(false,"Rewind controls were not mounted")
	return null

func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: push_error("RAIN_QA: "+message); host.get_tree().quit(1)

func click(value: String) -> void:
	await host.await_idle()
	var target: Button=null
	# Scene rebuilds mount tutorials with call_deferred(); allow that UI to settle
	# before declaring a real player control missing.
	for _frame in range(20):
		await host.get_tree().process_frame
		target=host.find_button(host.root,value)
		if target!=null: break
	check(target!=null,"Target exists: "+value)
	if target==null: return
	var local=target.center_point() if target.has_method("center_point") else target.size*.5
	var local_point=host.root.get_global_transform_with_canvas().affine_inverse()*target.get_global_transform_with_canvas()*local
	print("QA_CLICK ",value," ",chapter.view)
	await point(local_point)

func inject(event: InputEvent) -> void:
	if touch:
		Input.parse_input_event(event); Input.flush_buffered_events()
	else: host.get_viewport().push_input(event,true)

func point(p: Vector2,release_at: Vector2=Vector2(-1,-1)) -> void:
	await host.await_idle()
	var transform=host.root.get_global_transform_with_canvas()
	var at=transform*p
	if touch:
		var down=InputEventScreenTouch.new(); down.index=0; down.pressed=true; down.position=at; inject(down)
	else:
		var motion=InputEventMouseMotion.new(); motion.position=at; inject(motion)
		var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; down.position=at; inject(down)
	if release_at.x>=0:
		for i in range(1,13):
			var previous=at; at=transform*p.lerp(release_at,i/12.0)
			if touch:
				var drag=InputEventScreenDrag.new(); drag.index=0; drag.position=at; drag.relative=at-previous; inject(drag)
			else:
				var motion=InputEventMouseMotion.new(); motion.position=at; motion.relative=at-previous; motion.button_mask=MOUSE_BUTTON_MASK_LEFT; inject(motion)
	if touch:
		var up=InputEventScreenTouch.new(); up.index=0; up.position=at; up.pressed=false; inject(up)
	else:
		var up=InputEventMouseButton.new(); up.button_index=MOUSE_BUTTON_LEFT; up.pressed=false; up.position=at; inject(up)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	await host.await_idle()

func shot(name: String) -> void:
	if captures.is_empty() or DisplayServer.get_name()=="headless": return
	await host.await_idle(); await host.get_tree().create_timer(.25).timeout
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(captures+"/"+name+".png")

func finish_listening() -> void:
	await host.get_tree().create_timer(host.audio.record_player.stream.get_length()+.2).timeout
	await host.await_idle()

func run(owner: Control) -> void:
	host=owner; touch="--touch" in OS.get_cmdline_user_args()
	Input.use_accumulated_input=false
	host.state.save_game(); legacy_before=FileAccess.get_file_as_string(host.state.save_path)
	await host.get_tree().create_timer(.3).timeout
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): captures=arg.trim_prefix("--capture=")
	if not captures.is_empty(): DirAccess.make_dir_recursive_absolute(captures)
	if touch:
		host.preferences.fullscreen=false; host.preferences.set_resolution(Vector2i(1440,1080)); host.preferences.apply(host.get_window()); host.fit()
	host.show_title(); host.new_game(); chapter=host.rain
	check(chapter.view=="intro","Fresh game enters story prologue")
	await shot("00-prologue")
	chapter.opening.capture_mode=true; chapter.opening.elapsed=3; chapter.opening.auto_play=false
	chapter.opening.last_input_msec=-1000; chapter.opening.request_next()
	chapter.opening.capture_mode=false
	await host.get_tree().create_timer(.8).timeout
	check(chapter.model.opening_beat==1,"Opening progresses and saves the shot")
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.view=="intro" and chapter.model.opening_beat==1,"Opening resumes its saved shot")
	chapter.opening.request_skip(); chapter.opening.request_skip()
	await host.get_tree().create_timer(1.6).timeout
	check(chapter.view=="room" and chapter.model.has("intro_seen"),"Opening reaches playable counter")
	await welcome_controls()
	if "--silent" in OS.get_cmdline_user_args(): chapter.model.assist=true; host.audio.set_mute(true); chapter.show("room")
	if "--mobile-layout" in OS.get_cmdline_user_args():
		host.preferences.mobile_override=true; host.preferences.safe_margin=100; host.preferences.apply(host.get_window()); host.fit()
	await shot("01-room"); await click("拿起湿纸包裹")
	await point(Vector2(642,357),Vector2(670,357))
	check(chapter.model.parcel_step==0,"Short pull can be released without opening package")
	await point(Vector2(642,357),Vector2(746,357))
	check(chapter.model.parcel_step==1,"Pulling exposed cord advances one physical step")
	await shot("02-cord")
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.view=="parcel" and chapter.model.parcel_step==1,"Partial parcel survives actual resume")
	await point(Vector2(610,343),Vector2(610,450))
	await point(Vector2(500,244),Vector2(500,136))
	check(chapter.model.has("parcel"),"Three real drags open wet parcel")
	await shot("03-parcel"); await click("旧照片")
	await click("查看扶门的手"); await click("翻到背面"); await click("翻到正面")
	for value in ["查看扶门的手","查看布带","查看门槛"]: await click(value)
	check(chapter.model.has("photo_hand") and chapter.model.has("photo_ribbon") and chapter.model.has("photo_threshold"),"Photo details are selectable and recorded")
	await shot("04-photo"); await click("翻到背面"); await shot("05-photo-back")
	await click("返回"); await click("木盒")
	await click("下一面"); await point(Vector2(450,392)); await click("撤掉最后一音"); await click("上一面")
	print("QA_MELODY_STATE ",chapter.model.tutorials.get("melody")," notes=",chapter.model.knock)
	await shot("06-box-lesson")
	check(chapter.model.tutorials.get("melody")==3,"Real flip, note and undo complete the wood-box lesson")
	await point(Vector2(450,392)); await point(Vector2(450,392))
	check(chapter.model.knock==[0,0] and not chapter.model.has("box"),"Partial phrase stays editable without revealing correctness")
	await click("重新敲一遍"); await click("重听第一张"); await finish_listening()
	check(chapter.model.has("melody"),"Full first-record listening is remembered")
	await shot("06-box")
	for n in chapter.model.MELODY:
		while chapter.face!=n: await click("下一面")
		await point(Vector2(450,392))
	check(not chapter.model.has("box"),"Full phrase waits for a latch trial")
	await click("试开底扣")
	check(chapter.model.has("box"),"Latch opens from complete phrase")
	await click("拿钥匙去旧柜"); await click("用钥匙打开"); await click("带谱纸看书架")
	await shot("07-shelf")
	await point(Vector2(532,391))
	for i in range(5):
		var j=chapter.model.books.find(chapter.model.BOOK_ORDER[i])
		if j!=i: await point(Vector2(532+i*114,391),Vector2(532+j*114,391))
	check(not chapter.model.has("shelf"),"Order alone does not bypass endpoint orientation")
	for i in [1,4]:
		await point(Vector2(532+i*114,391)); await click("把选中的书翻面")
	check(chapter.model.has("shelf"),"Continuous oriented connections release backboard")
	await shot("08-shelf-connected"); await click("拉开背板"); await click("拿起清理工具")
	for i in range(6):
		var direction=Vector2.from_angle(preload("res://scripts/rain_geometry.gd").seam_angle(i))
		await point(Vector2(420,389)+direction*48,Vector2(420,389)+direction*150)
	check(chapter.model.has("loosened"),"Tool drags clear six real glue seams")
	await shot("09-fragments")
	for i in range(6):
		var c=chapter.tray_center(i)
		var a=i*TAU/6-PI/2+PI/6+chapter.model.rotations[i]*TAU/6
		await point(c+Vector2.from_angle(a)*40)
		check(chapter.selected_piece==i,"Tray input selects the material of the intended fragment")
		for turn in range(6):
			if chapter.model.rotations[i]==0: break
			await click("旋转碎片")
		check(chapter.model.rotations[i]==0,"Fragment turns finish within one full revolution")
		var target=Vector2(420,389)+Vector2.from_angle(i*TAU/6-PI/2+PI/6)*110
		await point(chapter.tray_center(i)+Vector2.from_angle(i*TAU/6-PI/2+PI/6)*40,target)
	check(not chapter.model.has("repaired"),"Placement is separate from whole-groove verification")
	await click("轻推唱片试转")
	check(chapter.model.has("repaired"),"Complete groove trial commits repair")
	var progress=chapter.model.flags.duplicate()
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.model.flags==progress,"Resume keeps exact repaired checkpoint")
	await click("放到唱机上"); await click("换上第一张"); await click("播放第一张")
	check(host.audio.record_player.playing and chapter.listening,"Physical tonearm starts playback")
	await click("停止试听"); check(not host.audio.record_player.playing,"Stopping leaves no background sound")
	await click("换上第二张")
	await click("只听深色侧"); await finish_listening(); await click("只听浅色侧"); await finish_listening()
	await point(Vector2(508+232*.65,506))
	await click("起点 +"); await click("起点 +")
	check(chapter.model.speed==65 and chapter.model.record_offset==2,"Lever and start control independently adjust interval and phase")
	await shot("10-player"); await click("合起来试听"); await finish_listening()
	check(chapter.model.has("joined"),"Matching two listened sides unlocks recollection")
	await click("沿着声音想起"); await shot("11-route")
	await click("试踏木板"); await click("迈出这一步")
	check(chapter.model.route_step==0,"Wrong path keeps current checkpoint")
	for target in chapter.model.ROUTE:
		var i=chapter.route_choices().find(target)
		await click(["试踏草地","试踏木板","试踏门槛"][i]); await click("迈出这一步")
	check(chapter.model.has("door"),"Three identified footsteps lead to doorway")
	await click("看那只手"); await click("试着靠近")
	check(not chapter.model.has("memory_exchange"),"Observation and rushed approach do not automatically finish encounter")
	await click("退后半步"); await click("伸手扶门"); await shot("12-memory")
	await click("走进门里")
	check(chapter.model.has("memory_exchange"),"NPC reacts to action history and cooperation")
	await click("回到店里"); await click("查看风铃"); await click("解开布带"); await shot("13-bell")
	await click("带回柜台")
	await load("res://scripts/climax_qa.gd").new().play(self)
	await click("把唱片收进封套")
	check(chapter.model.has("filed"),"Physical filing finishes chapter")
	await shot("14-ending"); await click("翻看取件签背面")
	check(chapter.tag_back and chapter.model.has("next_hint"),"Tag actually turns over and records its source")
	await shot("15-tag-back")
	chapter.persist(); host.show_title(); host.continue_game(); chapter=host.rain
	check(chapter.model.has("filed") and chapter.view=="ending","Completed save resumes ending")
	await click("选项设置"); await click("返回")
	check(chapter.view=="ending" and host.rain_active,"Settings return to correct chapter layer")
	check(FileAccess.get_file_as_string(host.state.save_path)==legacy_before,"Legacy chapter save stays byte-identical")
	for lesson in ["explore","parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag"]:
		check(int(chapter.model.tutorials.get(lesson,0))>=preload("res://scripts/ui/puzzle_lessons.gd").lessons(lesson,chapter).size(),"Practice completed: "+lesson)
	if not captures.is_empty():
		var report=FileAccess.open(captures+"/chapter-report.json",FileAccess.WRITE)
		report.store_string(JSON.stringify({"checks":checks,"touch_emulation":touch,"tutorials":chapter.model.tutorials,"complete":chapter.model.has("filed")},"  ")); report.close()
	print("RAIN_CHAPTER_QA_OK: %d checks, full input-driven chapter, touch=%s" % [checks,touch])
	chapter.stop(); host.music.set_process(false); host.audio.set_process(false)
	host.music.shutdown(); host.audio.shutdown()
	await host.get_tree().create_timer(.15).timeout
	host.get_tree().quit()
