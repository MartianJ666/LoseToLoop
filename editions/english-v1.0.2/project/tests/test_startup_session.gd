extends SceneTree
const Main=preload("res://scripts/main.gd")
const State=preload("res://scripts/rain_state.gd")
var checks=0
var failures=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func run() -> void:
	if not OS.get_environment("APPDATA").contains("qa-v095-startup"):
		push_error("Run only with an isolated qa-v095-startup APPDATA directory"); quit(1); return
	var cfg=ConfigFile.new()
	cfg.set_value("session","mobile_open",true)
	cfg.set_value("audio","volume",.37)
	cfg.set_value("display","fullscreen",false)
	cfg.set_value("display","layout_version",3)
	check(cfg.save("user://preferences.cfg")==OK,"Old mobile-session flag fixture saved")
	var saved=State.new()
	saved.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true}
	saved.view="box"; saved.knock=[0,1,0]
	check(saved.save(),"Partial puzzle fixture saved")
	var original=FileAccess.get_file_as_string(saved.path)
	var h=Main.new(); root.add_child(h)
	current_scene=h
	check(h.page=="splash" and not h.started,"Cold start with stale mobile_open=true shows logos instead of auto-loading")
	check(is_equal_approx(h.preferences.volume,.37),"Existing user settings still load")
	check(FileAccess.get_file_as_string(saved.path)==original,"Startup does not overwrite the save")
	var splash=h.overlay.get_child(0)
	splash.set_process(false); splash._process(4.1)
	await process_frame
	check(h.page=="title" and not h.started,"After logos, existing save goes to the main menu")
	check(FileAccess.get_file_as_string(saved.path)==original,"Main menu leaves puzzle progress untouched")
	h.continue_game()
	check(h.page=="rain_box" and h.started,"Only explicit Continue enters the saved puzzle")
	check(h.rain.model.knock==[0,1,0],"Continue preserves partial note sequence")
	h._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	h._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(h.page=="rain_box" and h.started,"Ordinary background/resume stays in the current puzzle")
	check(h.rain.model.knock==[0,1,0],"Background/resume preserves live puzzle input")
	h.preferences.save_settings()
	var migrated=ConfigFile.new(); migrated.load("user://preferences.cfg")
	check(not migrated.has_section_key("session","mobile_open"),"New settings no longer persist a fake active session")
	h.audio.shutdown(); h.music.shutdown(); h.queue_free(); await process_frame
	print("STARTUP_SESSION_RESULT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
