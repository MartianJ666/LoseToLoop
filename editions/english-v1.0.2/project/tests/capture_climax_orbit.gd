extends SceneTree

const Rain=preload("res://scripts/rain_chapter.gd")
const OUT="E:/LoseToLoop/playtest/v070/climax-orbit/"

func _initialize() -> void:
	call_deferred("capture_screens")

func capture(host: Control, name: String) -> void:
	for _frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	var frame=host.get_viewport().get_texture().get_image()
	assert(frame.save_png(OUT+name+".png")==OK)
	print("CAPTURED_CLIMAX: ",name," ",frame.get_size())

func capture_screens() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	host.test_mode=true
	host.preferences.path="user://qa_climax_orbit.cfg"
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720))
	host.preferences.apply(host.get_window(),false)
	host.clear(host.overlay)
	var chapter=Rain.new(host)
	chapter.model.path="user://qa_climax_orbit.json"
	host.rain=chapter; host.rain_active=true
	chapter.model.mark("tag")
	chapter.model.climax.stage="heartbeat"
	chapter.model.climax.taps=1
	chapter.show("climax")
	var screen=chapter.climax_screen
	screen.capture_mode=true
	screen.paused=false
	screen.rebuild()
	screen.stage_clock=2.5
	screen.pulse_age=2.0
	screen.queue_redraw()
	await capture(host,"01-first-photo")
	chapter.model.climax.taps=2
	screen.pulse_age=2.0
	screen.queue_redraw()
	await capture(host,"02-two-photos")
	chapter.model.climax.taps=3
	chapter.model.climax.stage="reveal"
	screen.stage_clock=8.5
	screen.pulse_age=2.0
	screen.rebuild()
	screen.queue_redraw()
	await capture(host,"03-full-ring")
	for i in range(6):
		var frame=screen.orbit_frame(i)
		assert(not frame.intersects(Rect2(520,230,240,240)),"Orbit frame hides central light: "+str(i))
	chapter.model.climax.stage="collect"
	chapter.model.climax.heard=[true,true,true,true,true]
	screen.rebuild()
	for child in screen.ui.get_children():
		if not child is Label: continue
		var font_size=child.get_theme_font_size("font_size")
		var lines=child.text.split("\n")
		for line in lines:
			assert(screen.D.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x<=child.size.x+1,"Climax text escaped horizontally: "+child.text)
		assert(lines.size()*screen.D.FONT.get_height(font_size)+(lines.size()-1)*2<=child.size.y+1,"Climax text escaped vertically: "+child.text)
	await capture(host,"04-all-listened")
	host.audio.shutdown()
	quit()
