extends SceneTree
const OUT="E:/LoseToLoop/editions/english-v1.0.2/qa/"
var checks=0
var failures: Array[String]=[]
var h: Control

func _initialize() -> void: call_deferred("run")
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok: failures.append(message)
func shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT+name+".png")

func run() -> void:
	Localization.ensure_initialized()
	check(Localization.system_language()=="en","OS language cannot change the edition")
	Localization.set_language("zh")
	check(Localization.language=="en" and TranslationServer.get_locale().begins_with("en"),"Chinese selection cannot change the edition")
	check(ProjectSettings.get_setting("application/config/name")=="Lose To Loop","English application name")
	check(ProjectSettings.get_setting("application/config/custom_user_dir_name")=="Godot/app_userdata/Lose To Loop English","Separate save directory")
	var cfg=ConfigFile.new()
	cfg.set_value("settings","language","zh"); cfg.set_value("settings","language_selected",false)
	cfg.save("user://imported-chinese-preferences.cfg")
	var prefs=preload("res://scripts/preferences.gd").new()
	prefs.path="user://imported-chinese-preferences.cfg"; prefs.load_settings()
	check(prefs.language=="en" and prefs.language_selected,"Old Chinese preferences cannot reopen the language picker")
	prefs.language="zh"; prefs.save_settings(); cfg.load(prefs.path)
	check(cfg.get_value("settings","language","")=="en","Saved settings stay English")
	h=load("res://scenes/main.tscn").instantiate(); root.add_child(h); current_scene=h
	await create_timer(2.8).timeout
	await shot("startup-english-logo")
	await create_timer(1.6).timeout
	check(not Localization.cjk.search(root.title),"English window title at startup")
	check(h.page=="title","Test launch reaches title without a language picker")
	root.size=Vector2i(1920,1080); h.preferences.set_resolution(root.size); h.preferences.fullscreen=false; h.fit()
	h.test_mode=false; h.release_smoke=false
	h._finish_splash()
	await create_timer(3).timeout
	check(h.page=="rain_intro" and is_instance_valid(h.rain.opening),"Fresh installation starts the English opening")
	var opening=h.rain.opening
	for i in range(opening.LINES.size()):
		check(not Localization.cjk.search(Localization.tr_text(opening.LINES[i])),"Opening line translated: "+str(i))
	await shot("startup-english-opening")
	var lesson_source=preload("res://scripts/ui/puzzle_lessons.gd")
	for key in ["explore","parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag"]:
		for item in lesson_source.lessons(key,h.rain):
			for field in ["title","copy","aside"]:
				check(not Localization.cjk.search(Localization.tr_text(item[field])),"Untranslated lesson: "+key+" "+item[field])
	var credits=preload("res://scripts/ui/ending_credits.gd")
	for line in credits.LINES:
		check(not Localization.cjk.search(Localization.tr_text(line[1])),"Untranslated credit")
	check(not Localization.cjk.search(Localization.tr_text(credits.FINAL_TEXT)),"English final thanks")
	h.rain.stop(); h.music.shutdown(); h.audio.shutdown(); h.queue_free()
	await create_timer(.2).timeout
	for failure in failures: print("ENGLISH_STARTUP_ISSUE ",failure)
	print("ENGLISH_STARTUP: ",checks," checks, ",failures.size()," issues")
	quit(1 if failures else 0)
