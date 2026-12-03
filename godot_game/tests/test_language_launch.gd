extends SceneTree

const OUT="E:/LoseToLoop/playtest/localization/"
const PREF_PATH="user://qa_preferences.cfg"

func _initialize() -> void:
	call_deferred("run")

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_texture().get_image().save_png(OUT+name+".png")

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func run() -> void:
	var absolute=ProjectSettings.globalize_path(PREF_PATH)
	if FileAccess.file_exists(PREF_PATH):
		DirAccess.remove_absolute(absolute)
	var first=load("res://scenes/main.tscn").instantiate()
	root.add_child(first)
	current_scene=first
	assert(first.preferences.default_language()==Localization.system_language(),"System-language default is not applied consistently")
	await wait(3.8)
	assert(first.find_button(first,"English")==null,"Language chooser appeared before the logo sequence finished")
	await wait(.9)
	var language_button=first.find_button(first,"English")
	assert(language_button!=null,"Language chooser did not appear after the two splash logos")
	await shot("10-language-chooser")
	language_button.pressed.emit()
	await wait(.8)
	var cfg=ConfigFile.new()
	assert(cfg.load(PREF_PATH)==OK,"Language selection was not persisted")
	assert(str(cfg.get_value("settings","language",""))=="en","English selection was not saved")
	assert(bool(cfg.get_value("settings","language_selected",false)),"First-launch selection flag was not saved")
	await shot("11-language-selected-title")
	first.music.set_process(false)
	first.audio.set_process(false)
	first.music.shutdown()
	first.audio.shutdown()
	await wait(.15)
	root.remove_child(first)
	first.queue_free()
	await process_frame
	var second=load("res://scenes/main.tscn").instantiate()
	root.add_child(second)
	current_scene=second
	await wait(4.7)
	assert(second.find_button(second,"English")==null,"Language chooser appeared again on the second launch")
	await shot("12-language-persisted-title")
	print("LANGUAGE_LAUNCH_OK language=",Localization.language)
	second.music.set_process(false)
	second.audio.set_process(false)
	second.music.shutdown()
	second.audio.shutdown()
	await wait(.15)
	second.free()
	await process_frame
	quit()
