extends SceneTree

const OUT="E:/LoseToLoop/playtest/localization/layout/"

func _initialize() -> void:
	call_deferred("run")

func parse_size() -> Vector2i:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--localization-size="):
			var parts=arg.trim_prefix("--localization-size=").split("x")
			return Vector2i(int(parts[0]),int(parts[1]))
	return Vector2i(1280,720)

func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT)
	root.get_texture().get_image().save_png(OUT+name+".png")

func run() -> void:
	var target=parse_size()
	root.size=target
	var host=load("res://scenes/main.tscn").instantiate()
	host.test_mode=true
	root.add_child(host)
	current_scene=host
	host.preferences.language="en"
	host.preferences.language_selected=true
	host.preferences.mobile_override="--localization-mobile" in OS.get_cmdline_user_args()
	Localization.set_language("en")
	root.size=target
	host.fit()
	await create_timer(4.7).timeout
	host.fit()
	await create_timer(.35).timeout
	var suffix="%dx%d" % [target.x,target.y]
	await shot("title-"+suffix+"-en")
	host.show_settings()
	await create_timer(.75).timeout
	var footer=host.settings_footer
	assert(footer!=null and footer.buttons.size()==4,"Settings footer must contain four grouped controls")
	assert(host.content_bounds.encloses(host.settings_page.get_rect()),"Settings scroll area leaves the visible content bounds")
	assert(footer.position.y>=host.settings_preferences.position.y+host.settings_preferences.size.y+20,"Settings footer overlaps the preference controls")
	for i in range(footer.buttons.size()):
		var control=footer.buttons[i]
		assert(control.size.is_equal_approx(footer.buttons[0].size),"Settings footer buttons have unequal sizes")
		assert(Rect2(Vector2.ZERO,footer.size).encloses(control.get_rect()),"Settings footer child leaves its group")
		for j in range(i): assert(not control.get_rect().intersects(footer.buttons[j].get_rect()),"Settings footer controls overlap")
	await shot("settings-"+suffix+"-en")
	var chapter=load("res://scripts/rain_chapter.gd").new(host)
	host.rain=chapter
	host.rain_active=true
	host.started=true
	host.preferences.rewind_learned=true
	host.preferences.rewind_words_seen=true
	chapter.model.path="user://localization-layout.json"
	chapter.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true,"box":true,"score":true,"second":true,"loosened":true,"repaired":true,"joined":true}
	chapter.model.tutorials={"explore":99,"parcel":99,"photo":99,"melody":99,"cabinet":99,"books":99,"clean":99,"assemble":99,"listen":99,"sync":99,"steps":99,"door":99,"bell":99,"archive":99,"tag":99}
	chapter.show("room")
	await create_timer(.45).timeout
	await shot("room-"+suffix+"-en")
	print("LOCALIZATION_LAYOUT_OK requested=",target," window=",root.size," viewport=",root.get_texture().get_size()," bounds=",host.content_bounds)
	chapter.stop()
	host.music.set_process(false)
	host.audio.set_process(false)
	host.music.shutdown()
	host.audio.shutdown()
	await create_timer(.15).timeout
	host.free()
	await process_frame
	quit()
