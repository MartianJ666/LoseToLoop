extends RefCounted
const RESOLUTIONS=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),
	Vector2i(1024,768),Vector2i(1280,960),Vector2i(1440,1080),Vector2i(1600,1200),
	Vector2i(1920,1440),Vector2i(2048,1536),Vector2i(1920,1200),Vector2i(2304,1440),
	Vector2i(2560,1440),Vector2i(2560,1600),Vector2i(3200,1800),Vector2i(3840,2160),
	Vector2i(1536,864),Vector2i(2400,1080)]
var resolution: int=1
var resolution_size=Vector2i(1280,720)
var fullscreen: bool=true
var migrated: bool=false
var vsync: bool=true
var quality: int=2
var safe_margin: int=0
var antialiasing: int=2
var mobile_override: bool=false
var volume: float=.90
var music_volume: float=.85
var level_music_volume: float=.85
var level_music_restore_volume: float=.85
var level_sfx_volume: float=.90
var reduced_motion: bool=false
var rewind_learned: bool=false
var rewind_words_seen: bool=false
var rewind_anchor=Vector2(-1,-1)
var custom_cursor: bool=true
var pixel_scene: bool=false
var interaction_hints: bool=true
var language: String=""
var language_selected: bool=false
var credits_seen: bool=false
var path: String="user://preferences.cfg"
var next_window_poll: int=0
var android_multi_state: int=-1

func native_size(screen: int=-1) -> Vector2i:
	var value=DisplayServer.screen_get_size(screen)
	return value if value.x>0 and value.y>0 else Vector2i(1920,1080)

func set_resolution(value: Vector2i) -> void:
	resolution_size=value
	resolution=RESOLUTIONS.find(value)

func resolution_choices(screen: int=-1) -> Array[Vector2i]:
	var values: Array[Vector2i]=[]
	for value in RESOLUTIONS: values.append(value)
	for value in [native_size(screen),resolution_size]:
		if value not in values: values.append(value)
	values.sort_custom(func(a,b): return a.x*a.y>b.x*b.y)
	return values

func load_settings() -> void:
	migrated=false
	var cfg=ConfigFile.new()
	if cfg.load(path)!=OK:
		set_resolution(native_size()); fullscreen=true; migrated=true
		language=default_language(); language_selected=false
		return
	var legacy=clampi(int(cfg.get_value("display","resolution",1)),0,RESOLUTIONS.size()-1)
	var value=cfg.get_value("display","resolution_size",RESOLUTIONS[legacy])
	if value is Vector2i and value.x>=960 and value.y>=540 and value.x<=7680 and value.y<=4320: set_resolution(value)
	else: set_resolution(RESOLUTIONS[legacy])
	if OS.has_feature("mobile") and not cfg.has_section_key("display","resolution_size"): set_resolution(native_size())
	fullscreen=bool(cfg.get_value("display","fullscreen",true))
	# Version 0.4.2 silently reduced large window resolutions while displaying the requested size.
	# Migrate these requests to fullscreen; subsequent explicit window choices are retained.
	if int(cfg.get_value("display","layout_version",0))<3:
		migrated=true
		if not fullscreen and (resolution_size.x>=2560 or resolution_size.y>=1440): fullscreen=true
	vsync=bool(cfg.get_value("display","vsync",true))
	quality=clampi(int(cfg.get_value("display","quality",2)),0,2)
	safe_margin=clampi(int(cfg.get_value("display","safe_margin",0)),0,100)
	antialiasing=clampi(int(cfg.get_value("display","antialiasing",2)),0,2)
	volume=clampf(float(cfg.get_value("audio","volume",.90)),0,1)
	music_volume=clampf(float(cfg.get_value("audio","music_volume",.85)),0,1)
	# Existing saves inherit their old music level for scene scores. The separate
	# control then lets players rebalance narration and puzzles without a reset.
	level_music_volume=clampf(float(cfg.get_value("audio","level_music_volume",music_volume)),0,1)
	var restore=clampf(float(cfg.get_value("audio","level_music_restore_volume",level_music_volume if level_music_volume>0 else .85)),0,1)
	level_music_restore_volume=restore if restore>0 else .85
	level_sfx_volume=clampf(float(cfg.get_value("audio","level_sfx_volume",.90)),0,1)
	# Upgrade untouched legacy defaults only; custom levels and mute stay intact.
	if int(cfg.get_value("audio","defaults_version",0))<1 and is_equal_approx(volume,.65) and is_equal_approx(music_volume,.70) and is_equal_approx(level_music_volume,.70) and is_equal_approx(level_sfx_volume,.85):
		volume=.90; music_volume=.85; level_music_volume=.85; level_music_restore_volume=.85; level_sfx_volume=.90
		migrated=true
	reduced_motion=bool(cfg.get_value("accessibility","reduced_motion",false))
	rewind_learned=bool(cfg.get_value("accessibility","rewind_learned",false))
	rewind_words_seen=bool(cfg.get_value("accessibility","rewind_words_seen",false))
	var anchor=cfg.get_value("accessibility","rewind_anchor",Vector2(-1,-1))
	if anchor is Vector2 and anchor.is_finite() and anchor.x>=0 and anchor.y>=0:
		rewind_anchor=anchor.clamp(Vector2.ZERO,Vector2.ONE)
	custom_cursor=bool(cfg.get_value("accessibility","custom_cursor",true))
	pixel_scene=bool(cfg.get_value("display","pixel_scene",false))
	interaction_hints=bool(cfg.get_value("accessibility","interaction_hints",true))
	language=str(cfg.get_value("settings","language",default_language()))
	if language not in ["zh","en"]: language=default_language()
	language_selected=bool(cfg.get_value("settings","language_selected",false))
	credits_seen=bool(cfg.get_value("story","credits_seen",false))

func save_settings() -> void:
	var cfg=ConfigFile.new()
	cfg.set_value("display","resolution",resolution)
	cfg.set_value("display","resolution_size",resolution_size)
	cfg.set_value("display","layout_version",3)
	cfg.set_value("display","fullscreen",fullscreen)
	cfg.set_value("display","vsync",vsync)
	cfg.set_value("display","quality",quality)
	cfg.set_value("display","safe_margin",safe_margin)
	cfg.set_value("display","antialiasing",antialiasing)
	cfg.set_value("audio","volume",volume)
	cfg.set_value("audio","defaults_version",1)
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","level_music_volume",level_music_volume)
	cfg.set_value("audio","level_music_restore_volume",level_music_restore_volume)
	cfg.set_value("audio","level_sfx_volume",level_sfx_volume)
	cfg.set_value("accessibility","reduced_motion",reduced_motion)
	cfg.set_value("accessibility","custom_cursor",custom_cursor)
	cfg.set_value("accessibility","rewind_learned",rewind_learned)
	cfg.set_value("accessibility","rewind_words_seen",rewind_words_seen)
	cfg.set_value("accessibility","rewind_anchor",rewind_anchor)
	cfg.set_value("display","pixel_scene",pixel_scene)
	cfg.set_value("accessibility","interaction_hints",interaction_hints)
	cfg.set_value("settings","language",language if language in ["zh","en"] else default_language())
	cfg.set_value("settings","language_selected",language_selected)
	cfg.set_value("story","credits_seen",credits_seen)
	cfg.save(path)

func default_language() -> String:
	return "en" if OS.get_locale_language().to_lower().begins_with("en") else "zh"

func apply(window: Window, display: bool=true) -> void:
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume)))
	# No player-facing frame cap; sync follows the display, legacy caps are ignored.
	Engine.max_fps=0
	# GLES compatibility has no 2D MSAA. Scene-only FXAA runs before UI text.
	window.msaa_2d=Viewport.MSAA_DISABLED
	if not display: return
	var mobile=is_mobile()
	if not mobile:
		window.mode=Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if not fullscreen:
			var area=DisplayServer.screen_get_usable_rect(window.current_screen)
			window.size=resolution_size
			window.position=area.position+Vector2i(maxi(0,(area.size.x-window.size.x)/2),maxi(0,(area.size.y-window.size.y)/2))
	# Both modes use an exact pixel buffer; the UI root handles physical aspect and layout.
	window.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	window.content_scale_size=window.size if mobile else resolution_size
	if mobile: window.min_size=Vector2i(1,1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED,window.get_window_id())

func is_mobile() -> bool:
	return OS.has_feature("mobile") or mobile_override

func sync_mobile_surface(window: Window) -> bool:
	if not is_mobile(): return false
	var pixels=window.size
	if pixels.x<2 or pixels.y<2: return false
	var changed=false
	if OS.get_name()=="Android" and Time.get_ticks_msec()>=next_window_poll:
		next_window_poll=Time.get_ticks_msec()+200
		changed=refresh_android_window_mode()
	if window.content_scale_size==pixels: return changed
	# Android freeform/split-screen changes the drawable surface after startup.
	# Updating the buffer first makes drawing, pixel scaling and touch use one size.
	window.content_scale_size=pixels
	return true

func refresh_android_window_mode() -> bool:
	if not Engine.has_singleton("AndroidRuntime"): return false
	var runtime=Engine.get_singleton("AndroidRuntime")
	var activity=runtime.getActivity()
	if not activity: return false
	var multi=1 if activity.isInMultiWindowMode() else 0
	if Engine.has_singleton("JavaClassWrapper") and Engine.get_singleton("JavaClassWrapper").get_exception(): return false
	if multi==android_multi_state: return false
	android_multi_state=multi
	# Android's immersive request hides caption geometry even when the freeform
	# shell keeps its controls visible. Let the native bridge reserve decorations
	# in multi-window mode, then restore immersive fullscreen on return.
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if multi==1 else DisplayServer.WINDOW_MODE_FULLSCREEN)
	return true

func safe_rect(screen: Vector2, detected: Rect2) -> Rect2:
	if not is_mobile() or safe_margin==0: return Rect2(Vector2.ZERO,screen)
	if detected.size.x<=0 or detected.size.y<=0: detected=Rect2(Vector2.ZERO,screen)
	var amount=safe_margin/100.0
	# At maximum, reserve 5.5–8% per side, never a large letterbox.
	var left=clampf(maxf(screen.x*.055,detected.position.x),0,screen.x*.08)*amount
	var right=clampf(maxf(screen.x*.055,screen.x-detected.end.x),0,screen.x*.08)*amount
	return Rect2(left,0,screen.x-left-right,screen.y)

func effects_density() -> float:
	return [0.3,0.65,1.0][quality] if is_mobile() else 1.0
