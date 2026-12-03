extends "res://tests/record_store_gameplay.gd"
# Controlled music audition in the real game, with a prepared wooden-box save.
# Normal mouse inputs perform every note and unlock; production code/assets unchanged.
const DEMO="E:/LoseToLoop/audio_study/木盒调式试听-2026-10-16/"
var variant="A"
var bed: AudioStreamPlayer
var start_frame=0
var events=[]

func move(p: Vector2, seconds: float=.22, held: bool=false) -> void:
	var from=cursor
	for i in range(1,maxi(1,roundi(seconds*60))+1):
		var u=float(i)/maxi(1,roundi(seconds*60))
		cursor=from.lerp(p,u*u*(3-2*u))
		var e=InputEventMouseMotion.new(); e.position=h.root.get_global_transform_with_canvas()*cursor
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if held else 0
		h.get_viewport().push_input(e,true); await process_frame

func press(down: bool) -> void:
	var e=InputEventMouseButton.new(); e.button_index=MOUSE_BUTTON_LEFT; e.pressed=down
	e.position=h.root.get_global_transform_with_canvas()*cursor
	h.get_viewport().push_input(e,true); await process_frame

func point(p: Vector2, hold: float=.1) -> void:
	await h.await_idle(); await move(p)
	await press(true); await rest(.06); await press(false)
	await h.await_idle(); await rest(hold)

func click(caption: String, hold: float=.1) -> void:
	await h.await_idle()
	var b=h.find_button(h.root,caption)
	if b==null: push_error("Missing music-demo control: "+caption); quit(1); return
	var at=b.center_point() if b.has_method("center_point") else b.size*.5
	await point(h.root.get_global_transform_with_canvas().affine_inverse()*b.get_global_transform_with_canvas()*at,hold)

func finish_audio() -> void:
	await rest(h.audio.record_player.stream.get_length()+.3); await h.await_idle()

func stamp(action: String) -> void:
	var seconds=(Engine.get_process_frames()-start_frame)/60.0
	events.append({"time":seconds,"event":action})
	print("DEMO_EVENT ",variant," ",seconds," ",action)

func wait_at(seconds: float) -> void:
	while (Engine.get_process_frames()-start_frame)/60.0<seconds: await process_frame

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--variant="): variant=arg.trim_prefix("--variant=")
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	await rest(.4)
	h.test_mode=true; h.preferences.path="user://pentatonic-demo.cfg"
	h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.reduced_motion=false; h.preferences.fullscreen=false
	h.preferences.vsync=false; h.preferences.volume=.9
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.apply(root)
	h.music.set_process(false); h.music.shutdown()
	h.audio.shutdown(); h.audio.queue_free()
	h.audio=preload("res://tests/pentatonic_demo/demo_sound.gd").new()
	h.audio.sample_folder=DEMO+variant; h.add_child(h.audio)
	h.audio.set_mute(false)
	chapter=(load("res://tests/pentatonic_demo/minor_chapter.gd") if variant=="B" else load("res://scripts/rain_chapter.gd")).new(h)
	h.rain=chapter; h.rain_active=true; h.started=true
	chapter.model.path="user://pentatonic-demo-"+variant+".json"
	chapter.model.flags={"parcel":true,"lifted":true,"opening_complete":true}
	chapter.model.assist=false
	for lesson in ["explore","parcel","melody","listen"]: chapter.model.tutorials[lesson]=99
	chapter.show("box"); await h.await_idle(); await rest(.6)
	bed=AudioStreamPlayer.new(); root.add_child(bed)
	bed.stream=AudioStreamWAV.load_from_file(DEMO+"相同伴奏-intro2-80BPM.wav")
	bed.volume_db=-2; bed.play()
	start_frame=Engine.get_process_frames(); stamp("start")
	chapter.guide.text="A，现版音阶 C D E G A C" if variant=="A" else "B，A 小调音阶 A C D E G A"
	await wait_at(3.0)
	# First a six-note scale. Clear the exploratory input before the actual puzzle.
	for i in range(6):
		await wait_at(3.0+i*2.25)
		if chapter.face!=i:
			await click((["Do","Re","Mi","Sol","La","Do↑"] if variant=="A" else ["La","Do","Re","Mi","Sol","La↑"])[i],.06)
		await point(Vector2(450,392),.08); stamp("scale-"+str(i))
	await wait_at(16.5); await click("重新敲一遍",.1)
	await wait_at(18.0); stamp("reference-melody"); await click("重听第一张",.1)
	await finish_audio()
	require(chapter.model.has("melody"),"Reference melody must finish before puzzle")
	await wait_at(27.0)
	for i in range(7):
		await wait_at(27.0+i*2.25)
		var note=chapter.model.MELODY[i]
		if chapter.face!=note:
			await click((["Do","Re","Mi","Sol","La","Do↑"] if variant=="A" else ["La","Do","Re","Mi","Sol","La↑"])[note],.06)
		await point(Vector2(450,392),.08); stamp("answer-"+str(i))
	await wait_at(43.5); await click("试开底扣",.1)
	require(chapter.model.has("box"),"The real latch must unlock after the matching seven notes")
	stamp("unlocked"); await wait_at(48.0)
	bed.stop(); h.audio.shutdown(); stamp("end")
	var f=FileAccess.open(DEMO+variant+"-时间记录.json",FileAccess.WRITE); f.store_string(JSON.stringify(events,"  ")); f.close()
	print("PENTATONIC_DEMO_OK ",variant," resolution=",root.size," audio_frames=",bed.stream.get_length())
	h.queue_free(); h=null; chapter=null; bed.queue_free(); await process_frame; quit()
