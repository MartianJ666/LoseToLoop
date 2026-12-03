extends SceneTree

const Rain=preload("res://scripts/rain_chapter.gd")
const D=preload("res://scripts/ui/chapter_design.gd")
const OUT="E:/LoseToLoop/playtest/v070/text-layout/"

func _initialize() -> void:
	call_deferred("capture_screens")

func audit(screen: Control) -> void:
	var problems=[]
	for child in screen.ui.get_children():
		if not child is Label or not child.visible: continue
		var label: Label=child
		var size=label.get_theme_font_size("font_size")
		var lines=label.text.split("\n")
		for line in lines:
			if D.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>label.size.x+1:
				problems.append("width: "+label.text)
				break
		if lines.size()*D.FONT.get_height(size)+(lines.size()-1)*2>label.size.y+1:
			problems.append("height: "+label.text)
	assert(problems.is_empty(),"Text escaped its box: "+str(problems))

func capture(host: Control, name: String) -> void:
	for _frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	var frame=host.get_viewport().get_texture().get_image()
	assert(frame.save_png(OUT+name+".png")==OK)
	print("CAPTURED_TEXT: ",name," ",frame.get_size())

func capture_screens() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	host.test_mode=true
	host.preferences.path="user://qa_overload_text.cfg"
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720))
	host.preferences.apply(host.get_window(),false)
	host.clear(host.overlay)
	var chapter=Rain.new(host)
	chapter.model.path="user://qa_overload_text.json"
	host.rain=chapter; host.rain_active=true
	chapter.model.flags={"tag":true,"filed":true}
	chapter.model.tutorials["overload_routing"]=1
	chapter.model.overload.stage="routing"
	chapter.show("overload")
	var screen=chapter.overload_screen
	screen.capture_mode=true
	screen.hint="内圈 A 承载超额\n（当前 6 段，上限 3 段）\n请调整接点分流到另一条内圈"
	screen.rebuild()
	audit(screen)
	await capture(host,"01-routing-hint")
	screen.lesson_open=true
	screen.rebuild()
	audit(screen)
	await capture(host,"02-routing-lesson")
	for stage in ["arrival","unwrap","contents","rings","needle","lake","awakening","threshold","retreat","surge","heartbeat","develop","routing","etch","seal","waiting"]:
		chapter.model.overload.stage=stage
		chapter.model.tutorials["overload_"+stage]=1
		screen.lesson_open=false
		screen.hint=""
		screen.rebuild()
		audit(screen)
	print("OVERLOAD_TEXT_LAYOUT_OK: 16 stages checked")
	host.audio.shutdown()
	quit()
