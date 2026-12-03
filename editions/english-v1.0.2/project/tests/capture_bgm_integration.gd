extends SceneTree
var h: Control
var failed=false
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok: failed=true; push_error(message)
func wait(seconds: float) -> void: await create_timer(seconds).timeout
func shot(id: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/playtest/bgm-integration/"+id+".png")
func run() -> void:
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	h.test_mode=true
	h.preferences.fullscreen=false; h.preferences.set_resolution(Vector2i(1280,720)); h.preferences.apply(h.get_window())
	await wait(5)
	h.show_title(); await wait(2)
	check(h.music.current.id=="intro1","Main game menu uses intro1")
	h.show_settings(); await wait(.5); await shot("settings-windows")
	var panel=h.settings_preferences
	panel.music_slider.value=23; await wait(.2)
	check(is_equal_approx(h.preferences.music_volume,.23),"Real settings slider updates music gain")
	panel.music_slider.value=70
	panel.level_music_slider.value=41
	check(is_equal_approx(h.preferences.level_music_volume,.41),"Real settings slider updates level music gain")
	panel.level_sfx_slider.value=83
	check(is_equal_approx(h.preferences.level_sfx_volume,.83),"Real settings slider updates level effect gain")
	h.preferences.mobile_override=true; h.show_settings(); await wait(.5); await shot("settings-mobile")
	check(h.settings_preferences.music_slider.get_global_rect().end.x<h.settings_preferences.get_global_rect().end.x,"Music control remains inside safe layout")
	check(h.settings_preferences.level_sfx_slider.get_global_rect().end.x<h.settings_preferences.get_global_rect().end.x,"Level effect control remains inside safe layout")
	h.preferences.mobile_override=false
	h.rain=h.RainChapter.new(h); h.rain.start(true)
	await wait(.25)
	check(h.music.region=="opening","Actual new game enters the opening score region")
	h.rain.show("room"); await wait(.25)
	check(h.music.region=="a","Entering the shop selects the main story score region")
	h.rain.model.flags.parcel=true
	h.rain.show("box"); await wait(.4)
	check(h.music.gain==0,"Actual wood box ducks score")
	h.rain.show("room"); await wait(2)
	check(h.music.gain>0,"Actual room restores score")
	var music_generation=h.music.generation
	h.rain.model.flags.returned=true; await wait(.15)
	check(h.music.generation==music_generation,"Story flags do not restart the active phrase")
	h.show_title(); await wait(1)
	check(h.music.current.id=="intro1" and h.music.voices.size()==1,"Returning to menu releases previous score")
	h.audio.shutdown(); h.music.shutdown()
	print("BGM_INTEGRATION_", "FAILED" if failed else "OK")
	h.queue_free(); await process_frame; await process_frame
	quit(1 if failed else 0)
