extends SceneTree
const Rain=preload("res://scripts/rain_state.gd")
const Prefs=preload("res://scripts/preferences.gd")
const OUT="E:/LoseToLoop/playtest/release-polish-v101/"
var h: Control
var checks=0
var failures=0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(why)
func wait(t: float=.15) -> void: await create_timer(t).timeout
func shot(name: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	check(Rain.local_completion_time(0,480)=="1970-01-01 08:00:00","UTC timestamp converts to UTC+8")
	check(Rain.local_completion_time(0,-300)=="1969-12-31 19:00:00","Negative local timezone offset")
	var p=Prefs.new(); p.path="user://polish-audio.cfg"
	check(is_equal_approx(p.volume,.90) and is_equal_approx(p.music_volume,.85),"Higher fresh-install defaults")
	var cfg=ConfigFile.new()
	for entry in [["volume",.65],["music_volume",.70],["level_music_volume",.70],["level_sfx_volume",.85]]: cfg.set_value("audio",entry[0],entry[1])
	cfg.save(p.path); p.load_settings()
	check(is_equal_approx(p.volume,.90),"Untouched old defaults are upgraded")
	p.volume=.42; p.level_music_volume=0; p.save_settings()
	var custom=Prefs.new(); custom.path=p.path; custom.load_settings()
	check(is_equal_approx(custom.volume,.42) and custom.level_music_volume==0,"Custom gain and mute survive load")
	var saved=Rain.new(); saved.path="user://polish-completion.json"
	saved.mark("story_complete"); var first=saved.completed_at_unix
	check(first>0,"First completion creates timestamp")
	saved.mark("story_complete"); saved.mark("door_opened")
	check(saved.completed_at_unix==first,"Replay does not overwrite completion")
	var reloaded=Rain.new(); reloaded.path=saved.path
	check(reloaded.load_save() and reloaded.completed_at_unix==first,"Completion timestamp roundtrips")
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	await wait(5.0)
	h.test_mode=true; h.preferences.fullscreen=false; h.preferences.rewind_learned=true; h.preferences.rewind_words_seen=true
	h.preferences.set_resolution(Vector2i(1920,1080)); h.preferences.apply(root)
	Localization.set_language("zh")
	# Exercise the real title loader, rather than injecting a label directly.
	var menu_save=Rain.new(); menu_save.path="user://qa_rain_chapter.json"; menu_save.save()
	h.show_title(); await wait(.3)
	check(not is_instance_valid(h.menu.save_caption),"Unfinished save has no title-corner caption")
	await shot("01-unfinished-title")
	menu_save.mark("story_complete"); h.show_title(); await wait(.3)
	check(is_instance_valid(h.menu.save_caption) and h.menu.save_caption.visible,"Completed title shows time")
	check(h.menu.save_caption.text.contains(Rain.local_completion_time(menu_save.completed_at_unix)),"Title uses persisted local completion time")
	await shot("02-completed-time")
	await wait(5.3)
	check(not h.menu.save_caption.visible,"Completion caption disappears after five seconds and fade")
	await shot("03-completed-title-clean")
	# Reopening the title after completing (including a later app launch) uses
	# the same persisted save and must never leave the notice visible permanently.
	h.show_title(); await wait(.2)
	check(h.menu.save_caption.visible and is_equal_approx(h.menu.save_caption.modulate.a,1.0),"Re-entering completed title starts a fresh notice")
	await wait(4.5)
	check(h.menu.save_caption.visible and is_equal_approx(h.menu.save_caption.modulate.a,1.0),"Completion notice remains visible during its five-second hold")
	await wait(1.0)
	check(not h.menu.save_caption.visible,"Re-entered completion notice fades away again")
	h.clear(h.overlay)
	h.rain=preload("res://scripts/rain_chapter.gd").new(h); h.rain_active=true; h.started=true
	var c=h.rain; c.model.path="user://polish-layout.json"; c.model.flags={"tag":true}
	c.model.climax.heard=[true,true,true,true,true]; c.model.climax.named=[true,true,true,true,true]
	for locale in ["zh","en"]:
		Localization.set_language(locale)
		for resolution in [Vector2i(1920,1080),Vector2i(1440,1080),Vector2i(2608,1200)]:
			h.preferences.set_resolution(resolution); h.preferences.apply(root); h.fit()
			c.model.climax.stage="collect"; c.show("climax"); await wait(.3)
			var s=c.climax_screen
			for i in range(5):
				var card=s.ui.get_node("RecordingCard%d"%i)
				var preview=s.ui.get_node("RecordingPreview%d"%i)
				check(card.get_rect().encloses(preview.get_rect()),"Preview hit area remains inside card")
				check(is_equal_approx(preview.get_rect().get_center().y,544),"Preview shares status-text centerline")
			var splice=h.find_button(h.root,"接好这三段")
			check(splice.treatment=="primary" and splice.size==Vector2(192,44),"One compact primary button surface: %s %s"%[locale,splice.size])
			await shot("collect-%s-%dx%d"%[locale,resolution.x,resolution.y])
			c.model.climax.stage="align"; c.show("climax"); await wait(.3)
			for child in c.climax_screen.ui.get_children():
				if child is Button and child.text in ["← 提前","延后 →"]:
					check(child.size==Vector2(104,48),"Track adjustment buttons have uniform geometry")
			await shot("align-%s-%dx%d"%[locale,resolution.x,resolution.y])
	c.stop(); h.audio.shutdown(); h.music.shutdown()
	h.queue_free(); await wait(.3)
	print("RELEASE_POLISH_OK: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
