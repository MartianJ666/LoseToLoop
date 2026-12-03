extends SceneTree
const Prefs=preload("res://scripts/preferences.gd")
const Rain=preload("res://scripts/rain_state.gd")
const Audio=preload("res://scripts/ui/climax_audio.gd")
class AudioHost extends Node:
	var preferences=Prefs.new()
var checks=0
var failures=0
func check(ok: bool, why: String) -> void:
	checks+=1
	if not ok: failures+=1; push_error(why)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	check(OS.get_user_data_dir().replace("\\","/").begins_with("E:/LoseToLoop/.tools/audit-g2-profile/"),"Isolated audit profile")
	for scenario in ["legacy","custom","muted","versioned"]:
		var p=Prefs.new(); p.path="user://audit-g2-"+scenario+".cfg"
		var cfg=ConfigFile.new(); cfg.set_value("display","layout_version",3)
		for entry in [["volume",.65],["music_volume",.70],["level_music_volume",.70],["level_sfx_volume",.85]]: cfg.set_value("audio",entry[0],entry[1])
		if scenario=="custom": cfg.set_value("audio","volume",.42)
		if scenario=="muted": cfg.set_value("audio","level_music_volume",0)
		if scenario=="versioned": cfg.set_value("audio","defaults_version",1)
		check(cfg.save(p.path)==OK,"Write settings fixture")
		p.load_settings()
		check(is_equal_approx(p.volume,.90 if scenario=="legacy" else .42 if scenario=="custom" else .65),"Migration preserves custom/versioned master: "+scenario)
		check(p.level_music_volume==0 if scenario=="muted" else is_equal_approx(p.level_music_volume,.85 if scenario=="legacy" else .70),"Migration preserves mute: "+scenario)
		p.save_settings(); var again=Prefs.new(); again.path=p.path; again.load_settings()
		check(is_equal_approx(again.volume,p.volume) and is_equal_approx(again.level_music_volume,p.level_music_volume),"Migration roundtrip: "+scenario)
	check(Rain.local_completion_time(0,480)=="1970-01-01 08:00:00","UTC+8 conversion")
	check(Rain.local_completion_time(0,-300)=="1969-12-31 19:00:00","Negative offset crosses date boundary")
	var s=Rain.new(); s.path="user://audit-g2-completion.json"; s.mark("story_complete")
	var first=s.completed_at_unix; s.mark("story_complete")
	var restored=Rain.new(); restored.path=s.path
	check(first>0 and s.completed_at_unix==first and restored.load_save() and restored.completed_at_unix==first,"First completion persists across replay/load")
	var host=AudioHost.new(); root.add_child(host)
	var audio=Audio.new(); host.add_child(audio); audio.set_process(false)
	var player=audio.layers[0]; audio.level(player,-9)
	for gain in [.5,0.0,1.0,.25,.9]:
		host.preferences.level_sfx_volume=gain
		for frame in range(5): audio._process(0)
		check(is_equal_approx(player.volume_linear,db_to_linear(-9.0)*gain),"Live gain never compounds and recovers from mute: "+str(gain))
	player.volume_db=-12; audio._process(0); audio._process(0)
	check(is_equal_approx(player.volume_linear,db_to_linear(-12.0)*.9),"Direct authored trim remains compatible")
	audio.silence(); host.free()
	print("AUDIT_GROUP2_V101 checks=",checks," failures=",failures)
	quit(1 if failures else 0)
