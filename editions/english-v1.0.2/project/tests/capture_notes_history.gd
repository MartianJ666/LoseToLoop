extends SceneTree

const Rain=preload("res://scripts/rain_chapter.gd")
const OUT="E:/LoseToLoop/playtest/v070/action-history/"

func _initialize() -> void:
	call_deferred("capture_screens")

func capture(host: Control, name: String) -> void:
	for _frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	var frame=host.get_viewport().get_texture().get_image()
	assert(frame.save_png(OUT+name+".png")==OK)
	print("CAPTURED_HISTORY: ",name," ",frame.get_size())

func capture_screens() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	host.test_mode=true
	host.preferences.path="user://qa_notes_history.cfg"
	host.preferences.fullscreen=false
	host.preferences.set_resolution(Vector2i(1280,720))
	host.preferences.apply(host.get_window(),false)
	host.clear(host.overlay)
	var chapter=Rain.new(host)
	chapter.model.path="user://qa_notes_history.json"
	host.rain=chapter; host.rain_active=true
	chapter.model.flags={"parcel":true,"melody":true}
	chapter.model.notes["melody"]="唱片里是一句七音旋律，某些音再次出现，最后还有一段留白"
	chapter.model.remember_event("box","重听第一张")
	chapter.model.remember_event("box","Do / 1，Do")
	chapter.model.remember_event("box","Do / 1，Do → Re → Do")
	chapter.model.remember_event("box","先去唱机完整听完唱片，音符为 Do-Re-Do-Sol-La-Sol-Do","hint")
	chapter.show("notes")
	await capture(host,"01-clues")
	chapter.notes_tab="actions"
	chapter.show("notes")
	await capture(host,"02-actions")
	chapter.notes_tab="hints"
	chapter.show("notes")
	await capture(host,"03-hints")
	chapter.open_history_entry(1)
	assert(chapter.view=="box","History entry returns to its source scene")
	chapter.back()
	assert(chapter.view=="room","Back returns to the puzzle left before reviewing history")
	host.audio.shutdown()
	quit()
