extends SceneTree
const Rain=preload("res://scripts/rain_chapter.gd")
var checks=0
var failed=false
var host: Control
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failed=true; push_error("MEMORY_MOTION: "+message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	host=load("res://scenes/main.tscn").instantiate(); root.add_child(host)
	await process_frame
	host.music.set_process(false); host.music.shutdown()
	host.test_mode=true; host.preferences.path="user://qa_memory_motion.cfg"
	host.preferences.fullscreen=false; host.preferences.reduced_motion=false
	host.clear(host.overlay)
	var chapter=Rain.new(host); chapter.model.path="user://qa_memory_motion.json"
	host.rain=chapter; host.rain_active=true
	chapter.model.flags={"tag":true,"filed":true}
	for view in ["climax","overload"]:
		var model=chapter.model.climax if view=="climax" else chapter.model.overload
		model.stage="heartbeat"; model.taps=0
		chapter.show(view)
		var screen=chapter.climax_screen if view=="climax" else chapter.overload_screen
		screen.capture_mode=true; screen.paused=false; screen.resume_required=false
		screen.rebuild(); screen.clock=10; screen.stage_clock=0; screen.audio.heartbeat()
		var automatic="reveal" if view=="climax" else "develop"
		var spacing=2.0 if view=="climax" else 1.5
		var duration=9.0 if view=="climax" else 6.0
		check(screen.pulse_button.focus_mode==Control.FOCUS_NONE,view+": invisible tap surface cannot draw a focus underline")
		for i in range(3):
			screen.clock+=1.173; screen.heartbeat_tap()
			check(not host.carry.busy,view+": tap does not start full-screen screenshot/wipe")
			check(screen.memory_opacity(i,automatic,spacing,duration)==0.0,view+": new image starts transparent")
			if i>0: check(screen.memory_opacity(i-1,automatic,spacing,duration)>.99,view+": previous image retained at checkpoint")
			var previous=0.0
			for frame in range(1,35):
				screen.clock+=1.0/60.0
				var alpha=screen.memory_opacity(i,automatic,spacing,duration)
				check(alpha>=previous and alpha-previous<.06,view+": bounded monotone fade-in")
				previous=alpha
		check(model.stage==automatic,view+": third tap advances normally")
		check(screen.audio.active=="heart",view+": third tap preserves heartbeat transport")
		for i in range(3,6):
			screen.stage_clock=spacing*.5+(i-3)*spacing
			check(is_zero_approx(screen.memory_opacity(i,automatic,spacing,duration)),view+": auto image does not pop in")
			screen.stage_clock+=.275
			check(absf(screen.memory_opacity(i,automatic,spacing,duration)-.5)<.001,view+": auto image halfway faded")
			screen.stage_clock+=.275
			check(screen.memory_opacity(i,automatic,spacing,duration)>.99,view+": auto image fully visible")
		for frame in range(40):
			screen.stage_clock=duration-.65+frame/60.0
			for i in range(6):
				check(screen.memory_opacity(i,automatic,spacing,duration)>=0 and screen.memory_opacity(i,automatic,spacing,duration)<=1,view+": bounded fade-out")
		screen.stage_clock=duration
		for i in range(6): check(screen.memory_opacity(i,automatic,spacing,duration)==0,view+": every image gone before next stage")
		# Reloaded checkpoints keep existing pictures visible, and pause freezes exposure.
		screen.memory_births.assign([-100.0,-100.0,-100.0]); screen.stage_clock=0
		check(screen.memory_opacity(0,automatic,spacing,duration)==1,view+": checkpoint photo remains developed")
		screen.capture_mode=false; screen.paused=true
		var before=screen.clock; screen._process(.5)
		check(screen.clock==before,view+": pause freezes timeline")
		screen.paused=false; screen.capture_mode=true
		host.preferences.reduced_motion=true
		screen.stage_clock=spacing*.5+.09
		check(absf(screen.memory_opacity(3,automatic,spacing,duration)-.5)<.001,view+": reduced motion retains short opacity fade")
		host.preferences.reduced_motion=false
		screen.stage_clock=duration; screen.capture_mode=false; screen._process(1.0/60.0); screen.capture_mode=true
		check(model.stage==("choose" if view=="climax" else "routing"),view+": next puzzle advances at original time")
		check(host.carry.texture==null,view+": no old viewport screenshot at exit")
		host.carry.cancel(); screen.stop_audio()
	host.audio.shutdown(); host.music.shutdown()
	await process_frame
	await process_frame
	host.queue_free()
	await process_frame
	await create_timer(.15).timeout
	print("MEMORY_MOTION_OK: ",checks," checks")
	quit(1 if failed else 0)
