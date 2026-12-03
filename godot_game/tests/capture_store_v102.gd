extends SceneTree

const OUT="E:/LoseToLoop/store_assets/v1.0.2/游戏截图/"
var host: Control
var chapter: RefCounted

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var capture_prefs=preload("res://scripts/preferences.gd").new()
	capture_prefs.fullscreen=false; capture_prefs.vsync=false; capture_prefs.language="zh"; capture_prefs.language_selected=true
	capture_prefs.set_resolution(Vector2i(1920,1080)); capture_prefs.save_settings()
	host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host); current_scene=host
	await create_timer(5.0).timeout
	host.test_mode=true
	Localization.set_language("zh")
	host.preferences.path="user://store_capture_preferences.cfg"
	host.preferences.fullscreen=false
	host.preferences.mobile_override=false
	host.preferences.interaction_hints=false
	host.preferences.custom_cursor=false
	host.preferences.rewind_learned=true
	host.preferences.rewind_words_seen=true
	host.preferences.set_resolution(Vector2i(1920,1080))
	host.preferences.apply(root)
	host.music.shutdown(); host.music.set_process(false)
	host.clear(host.overlay)
	chapter=preload("res://scripts/rain_chapter.gd").new(host)
	host.rain=chapter; host.rain_active=true; host.started=true
	chapter.model.path="user://store_v101_capture.json"
	chapter.model.flags={"intro_seen":true,"lifted":true,"parcel":true,"melody":true}
	for id in ["explore","parcel","photo","melody","cabinet","books","clean","assemble","listen","sync","steps","door","bell","archive","tag"]:
		chapter.model.tutorials[id]=99
	chapter.model.knock=[0,1,0]
	chapter.last_note=0
	chapter.face=3
	chapter.show("box")
	await shot("01-旋律木盒")
	chapter.model.flags.merge({"box":true,"score":true,"shelf":true,"second":true,"loosened":true,"repaired":true,"low":true,"high":true})
	chapter.selected_record=2; chapter.model.speed=45; chapter.model.record_offset=1
	chapter.show("player")
	await shot("02-双侧录音同步")
	chapter.model.flags["tag"]=true
	chapter.model.climax.heard=[true,true,true,true,true]
	chapter.model.climax.named=[true,true,true,true,true]
	chapter.model.climax.slots=[2,0,-1]
	chapter.show("climax")
	await shot("03-录音与记忆配对")
	chapter.model.flags["filed"]=true
	chapter.model.tutorials["overload_rings"]=1
	chapter.model.tutorials["overload_routing"]=1
	chapter.model.overload.stage="rings"; chapter.model.overload.rings=[0,2,3]
	chapter.show("overload")
	await shot("04-铜环导槽")
	chapter.model.overload.stage="routing"
	chapter.model.overload.routes=[0,1,0,0,0,0]
	chapter.show("overload")
	await shot("05-记忆导线分配")
	chapter.stop(); host.audio.shutdown(); host.music.shutdown()
	await process_frame
	print("STORE_V102_CAPTURE_OK: five native 1920x1080 gameplay screenshots")
	quit()

func shot(label: String) -> void:
	host.fit()
	await create_timer(3.0).timeout
	if is_instance_valid(chapter.tutorial) and chapter.tutorial.active:
		chapter.tutorial.dismiss()
	await process_frame; await process_frame
	await RenderingServer.frame_post_draw
	var image=host.get_viewport().get_texture().get_image()
	assert(image.get_size()==Vector2i(1920,1080))
	assert(image.save_png(OUT+label+".png")==OK)
	print("STORE_CAPTURE ",label," ",image.get_size())
