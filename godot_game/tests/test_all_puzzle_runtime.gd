extends SceneTree
const Rain=preload("res://scripts/rain_state.gd")
var h: Control
var c: RefCounted
var checks=0
var failures=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func _initialize() -> void: call_deferred("run")
func wait_real(seconds: float) -> void:
	var until=Time.get_ticks_usec()+int(seconds*1000000)
	while Time.get_ticks_usec()<until: await process_frame
func touch(screen: Control, point: Vector2, id: int, pressed: bool, canceled: bool=false) -> void:
	var e=InputEventScreenTouch.new(); e.index=id; e.pressed=pressed; e.canceled=canceled
	e.position=screen.get_global_transform_with_canvas()*point; screen._input(e)
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true; h.preferences.reduced_motion=true; h.preferences.rewind_learned=true
	c=preload("res://scripts/rain_chapter.gd").new(h); h.rain=c; h.rain_active=true; h.started=true
	c.model.path="user://all_puzzle_runtime.json"; c.model.flags={"lifted":true,"parcel":true}
	c.rewind.reset(c)
	# Shorten the in-memory cached resource only: no game asset is written.
	var melody=load("res://assets/audio/rain_melody.wav")
	var original=melody.data; var original_format=melody.format
	var short=PackedByteArray(); short.resize(4800); melody.format=AudioStreamWAV.FORMAT_16_BITS; melody.data=short
	c.listen("first"); h.audio.pause_record()
	await wait_real(melody.get_length()+.15)
	check(c.listening and not c.model.has("melody"),"Background-paused audition cannot complete through a wall-clock timer")
	h.audio.resume_record(); await wait_real(.4)
	check(not c.listening and c.model.has("melody"),"Audition is recorded only after actual playback finishes")
	c.model.flags.erase("melody"); c.listen("first"); c.stop(); h.audio.record_player.finished.emit()
	check(not c.model.has("melody"),"A canceled audition has no leftover completion callback")
	melody.format=original_format; melody.data=original
	var timing=[]
	for speed in range(21):
		for offset in range(4):
			c.model.speed=speed*5; c.model.record_offset=offset; c.listen("high")
			var file=c.light_mix_name()
			check(h.audio.record_player.stream.resource_path.ends_with(file+".wav"),"Isolated light audition uses the currently selected speed and offset")
			check(absf(h.audio.record_player.stream.get_length()-7.4)<.001,"All isolated takes have matching duration")
			timing.append({"file":file,"speed":speed*5,"offset":offset,"pulses":c.model.recording_pulses(true),"mix":c.mix_name()})
	c.model.speed=0; c.listen("high"); c.adjust_speed(65)
	check(h.audio.record_player.stream.resource_path.contains("rain_light_sync_13_"),"Adjusting speed updates isolated light playback as well as mixed playback")
	check(h.audio.record_player.finished.get_connections().size()==1,"Switching audition repeatedly keeps only one active completion callback")
	c.stop()
	c.model.flags={"parcel":true,"box":true,"score":true,"second":true,"loosened":true,"repaired":true,"tag":true,"filed":true}
	c.model.climax.stage="align"; c.model.climax.slots=[2,0,4]; c.model.climax.heard=[true,true,true,true,true]; c.model.climax.named=[true,true,true,true,true]
	c.show("climax"); var screen=c.climax_screen; screen.capture_mode=true
	touch(screen,Vector2(300,350),0,true)
	touch(screen,Vector2(500,470),1,true)
	check(screen.drag_track==1 and screen.drag_pointer==0,"Second finger cannot steal a first-finger track drag")
	touch(screen,Vector2(374,350),0,false)
	check(c.model.climax.shifts==[0,1,0],"Releasing the original finger shifts only its intended track once")
	touch(screen,Vector2(500,470),1,false)
	check(c.model.climax.shifts==[0,1,0],"Other finger release cannot apply another shift")
	touch(screen,Vector2(300,350),0,true)
	screen.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	touch(screen,Vector2(520,350),0,false)
	check(c.model.climax.shifts==[0,1,0] and screen.drag_track==-1,"Backgrounding cancels an uncommitted track drag")
	touch(screen,Vector2(300,350),0,true); touch(screen,Vector2(520,350),0,false,true)
	check(c.model.climax.shifts==[0,1,0] and screen.drag_track==-1,"A canceled native touch never commits a track displacement")
	c.selected_record=2; c.show("player")
	var lever=null
	for child in h.overlay.get_children():
		if child.get_script()==preload("res://scripts/rain_speed.gd"): lever=child
	check(lever!=null,"Speed lever exists on the second recording")
	var down=InputEventMouseButton.new(); down.button_index=MOUSE_BUTTON_LEFT; down.pressed=true; down.position=Vector2(200,25)
	lever._gui_input(down); var held_speed=c.model.speed
	lever.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var move=InputEventMouseMotion.new(); move.position=Vector2(20,25); lever._gui_input(move)
	check(not lever.dragging and c.model.speed==held_speed,"A resumed pointer cannot continue a stale speed drag")
	c.model.overload.stage="rings"; c.model.overload.rings=[0,2,5]; c.model.tutorials["overload_rings"]=1
	c.show("overload"); var copper=c.overload_screen; copper.lesson_open=false; copper.capture_mode=true
	var start=InputEventMouseButton.new(); start.button_index=MOUSE_BUTTON_LEFT; start.pressed=true
	start.position=copper.get_global_transform_with_canvas()*Vector2(608,172); copper._input(start)
	var drag=InputEventMouseMotion.new(); drag.position=copper.get_global_transform_with_canvas()*Vector2(782,346); copper._input(drag)
	print("RING_DRAG_TEST state=",c.model.overload.rings," grasp=",copper.grasp," rest=",copper.accumulated_angle," busy=",h.carry.busy," teaching=",c.controls_teaching)
	check(c.model.overload.rings[0]==2,"A quarter-circle drag rotates two actual 45-degree ring steps, not one")
	check(absf(copper.accumulated_angle)<.0001,"Ring drag preserves only the remaining sub-step movement")
	var outdir="E:/LoseToLoop/playtest/v0.9.5/all-puzzles/"; DirAccess.make_dir_recursive_absolute(outdir)
	var out=FileAccess.open(outdir+"audio-timings.json",FileAccess.WRITE); out.store_string(JSON.stringify(timing)); out.close()
	out=FileAccess.open(outdir+"runtime.json",FileAccess.WRITE); out.store_string(JSON.stringify({"checks":checks,"failures":failures},"  ")); out.close()
	await process_frame; await process_frame
	h.music.shutdown(); c.stop(); h.audio.shutdown(); h.rain=null; h.free(); c.host=null; c=null
	await wait_real(.2)
	print("ALL_PUZZLE_RUNTIME_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
