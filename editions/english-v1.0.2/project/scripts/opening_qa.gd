extends RefCounted
var checks: int=0
var failures: Array[String]=[]
var host: Control
var out: String=""

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message); push_error("OPENING_QA: "+message)

func shot(name: String) -> void:
	if out.is_empty() or DisplayServer.get_name()=="headless": return
	await host.get_tree().process_frame
	await RenderingServer.frame_post_draw
	host.get_viewport().get_texture().get_image().save_png(out+"/"+name+".png")

func settled(sequence: Control, beat: int, seconds: float=3.5) -> void:
	sequence.capture_mode=true; sequence.paused=false; sequence.beat=beat
	sequence.elapsed=seconds; sequence.fade=0; sequence.changing=false
	sequence.subtitle.text=sequence.LINES[beat]; sequence.refresh_visuals()
	await host.get_tree().process_frame
	await host.get_tree().process_frame

func run(owner: Control) -> void:
	host=owner
	if "--opening-film" in OS.get_cmdline_user_args():
		await film(); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="): out=arg.trim_prefix("--capture=")
	if not out.is_empty(): DirAccess.make_dir_recursive_absolute(out)
	# Splash timing follows the render clock; wait for the actual scene handoff.
	var started=Time.get_ticks_msec()
	while host.page!="rain_intro" and Time.get_ticks_msec()-started<8000:
		await host.get_tree().create_timer(.05).timeout
	check(OS.get_user_data_dir().replace("\\","/").ends_with("Godot/app_userdata/失谐周期 · Lose To Loop"),"Official profile retains the shipped Windows save directory")
	# The build runs in a fresh QA APPDATA directory for the first-launch assertion.
	check(host.page=="rain_intro","First launch goes from logos directly to the narrative: "+host.page)
	if host.page!="rain_intro": host.new_game()
	var s=host.rain.opening
	s.capture_mode=true
	check(s.beat==0,"First launch starts at first shot")
	s.elapsed=0; s.fade=1; s.refresh_visuals()
	check(s.subtitle.modulate.a==0 and s.shade.color.a==1,"Opening begins in darkness without a text flash")
	await shot("00-black")
	for i in range(5):
		await settled(s,i)
		check(s.subtitle.text==s.LINES[i] and s.subtitle.get_line_count()==1,"Shot %d has exactly one readable line" % i)
		check(s.subtitle.modulate.a>0.99,"Shot %d holds full caption contrast" % i)
		check(s.viewport.canvas_item_default_texture_filter==Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST,"Shot %d pixel art stays separate from font rasterization" % i)
		await shot("0%d-shot" % (i+1))
	await settled(s,0,.3)
	s.last_input_msec=-1000; s.request_next()
	check(s.beat==0 and s.elapsed==2.8 and not s.changing,"Early click reveals the line before advancing")
	s.request_next()
	check(not s.changing,"Touch/mouse duplicate or rapid second click cannot skip a shot")
	s.last_input_msec=-1000; s.request_next()
	check(s.changing,"Deliberate second click transitions to next shot")
	s.capture_mode=false; s.auto_play=false
	await host.get_tree().create_timer(.8).timeout
	s.capture_mode=true
	check(s.beat==1 and host.rain.model.opening_beat==1,"Transition commits the next shot to the save")
	s.toggle_pause(); var frozen=s.elapsed
	s.capture_mode=false
	await host.get_tree().create_timer(.3).timeout
	check(s.paused and is_equal_approx(s.elapsed,frozen),"Pause freezes the narrative timer")
	s.capture_mode=true; await shot("06-paused")
	host.show_title(); host.continue_game()
	s=host.rain.opening; s.capture_mode=true
	check(s.beat==1,"Continue resumes the saved shot, never silently restarts the opening")
	host.new_game(); s=host.rain.opening; s.capture_mode=true
	check(s.beat==0 and not host.rain.model.has("intro_seen"),"New save always replays the opening")
	await settled(s,2)
	s.request_skip(); check(s.skip_armed and not s.ending,"Skip needs a separate confirmation")
	s.request_skip(); check(s.ending,"Confirmed skip has a room handoff")
	s.capture_mode=false
	await host.get_tree().create_timer(1.6).timeout
	check(host.rain.view=="room" and host.rain.model.has("intro_seen"),"Skip enters playable chapter without bypassing the parcel puzzle")
	check(not host.rain.model.has("lifted"),"Skipping story grants no puzzle progress")
	check(host.rain.report_text.is_empty(),"Handoff leaves one objective, without repeating it as feedback")
	await shot("07-playable-counter")
	host.show_title(); host.continue_game()
	check(host.rain.view=="room","Completed introduction does not replay on Continue")
	host.new_game(); s=host.rain.opening
	for dimensions in [Vector2i(1440,1080),Vector2i(2340,1080),Vector2i(1920,1080)]:
		host.preferences.fullscreen=false; host.preferences.set_resolution(dimensions); host.preferences.apply(host.get_window())
		await host.get_tree().create_timer(.3).timeout
		await settled(s,3)
		check(s.subtitle.get_line_count()==1,"Caption is one line at %s" % dimensions)
		check(host.content_bounds.encloses(Rect2(s.subtitle.position,s.subtitle.size)),"Caption stays in safe bounds at %s" % dimensions)
		await shot("08-aspect-%dx%d" % [dimensions.x,dimensions.y])
	host.preferences.reduced_motion=true
	await settled(s,1,3)
	var still_position=s.camera.position
	await settled(s,1,7)
	check(still_position==s.camera.position and s.art.shot_time==4.5,"Reduced motion freezes camera and label spin")
	host.preferences.reduced_motion=false
	host.preferences.set_resolution(Vector2i(1280,720)); host.preferences.apply(host.get_window())
	await settled(s,4,7.9)
	s.auto_play=true; s.capture_mode=false
	await host.get_tree().create_timer(1.6).timeout
	check(host.rain.view=="room","Automatic playback hands over at the last shot")
	var input_qa=preload("res://scripts/rain_qa.gd").new(); input_qa.host=host; input_qa.chapter=host.rain
	await input_qa.welcome_controls()
	await host.click_ui("拿起湿纸包裹"); await host.await_idle()
	check(host.rain.view=="parcel" and host.rain.model.has("lifted"),"The final counter is playable and leads into the existing parcel puzzle")
	await shot("09-first-interaction")
	var report={"checks":checks,"failures":failures,"scope":"Godot v0.6.4 official opening, automatic input/state and GPU frames; no Android hardware claim"}
	if not out.is_empty():
		var f=FileAccess.open(out+"/report.json",FileAccess.WRITE); f.store_string(JSON.stringify(report,"  ")); f.close()
	print("OPENING_QA_OK: ",checks," checks" if failures.is_empty() else str(failures))
	if is_instance_valid(host.rain): host.rain.stop()
	host.audio.shutdown(); host.music.shutdown()
	var tree=host.get_tree()
	host.rain=null; tree.current_scene=null; host.queue_free()
	tree.quit(0 if failures.is_empty() else 1)

func film() -> void:
	# Movie Writer advances at a fixed 30fps; this is a recording of the actual Godot scene.
	await host.get_tree().create_timer(4.3).timeout
	if host.page!="rain_intro": host.new_game()
	var count=0
	while host.page=="rain_intro" and count<1500:
		host.rain.opening.paused=false
		await host.get_tree().process_frame
		count+=1
	await host.get_tree().create_timer(2).timeout
	host.audio.shutdown(); host.get_tree().quit()
