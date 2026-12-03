extends SceneTree

const Rain=preload("res://scripts/rain_chapter.gd")
const OUT="E:/LoseToLoop/playtest/v070/alignment-review/"
var host: Control

func _initialize() -> void:
	call_deferred("capture_screens")

func capture(name: String) -> void:
	for _frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	var frame=host.get_viewport().get_texture().get_image()
	assert(frame.save_png(OUT+name+".png")==OK,"Could not save "+name)
	print("CAPTURED_LAYOUT: ",name," ",frame.get_size())

func capture_screens() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	host.test_mode=true
	host.preferences.path="user://qa_visual_review.cfg"
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720))
	host.preferences.apply(host.get_window(),false)
	host.clear(host.overlay)
	var chapter=Rain.new(host)
	chapter.model.path="user://qa_visual_review.json"
	host.rain=chapter; host.rain_active=true
	chapter.model.mark("parcel"); chapter.model.mark("returned")
	chapter.show("bell")
	await capture("01-bell-tutorial")
	chapter.model.mark("tag"); chapter.model.mark("filed")
	chapter.model.climax.stage="resolved"; chapter.model.climax.choice=1
	chapter.model.tutorials["tag"]=99
	chapter.tag_back=false; chapter.show("ending")
	await capture("02-ending-front-16x9")
	host.get_window().mode=Window.MODE_WINDOWED
	host.get_window().size=Vector2i(1440,1080)
	host.fit()
	await capture("03-ending-front-4x3")
	chapter.model.tutorials.erase("assemble")
	chapter.model.flags.erase("repaired")
	chapter.model.mark("second"); chapter.model.mark("loosened")
	chapter.show("repair")
	await capture("04-assemble-tutorial")
	host.audio.shutdown()
	quit()
