extends SceneTree
const Preferences=preload("res://scripts/preferences.gd")
const Layout=preload("res://scripts/ui/screen_layout.gd")
var checks: int=0
var failures: int=0

func check(value: bool, message: String) -> void:
	checks+=1
	if not value: failures+=1; push_error(message)

func _initialize() -> void:
	var prefs=Preferences.new(); prefs.path="user://qa_display_migration.cfg"
	var legacy=ConfigFile.new(); legacy.set_value("display","resolution",3); legacy.save(prefs.path)
	prefs.load_settings(); check(prefs.resolution_size==Vector2i(1920,1080),"Old preference IDs migrate correctly")
	prefs.set_resolution(Vector2i(2712,1220)); prefs.quality=1; prefs.safe_margin=73; prefs.antialiasing=1; prefs.save_settings()
	var restored=Preferences.new(); restored.path=prefs.path; restored.load_settings()
	check(restored.resolution_size==Vector2i(2712,1220) and restored.quality==1 and restored.safe_margin==73 and restored.antialiasing==1,"Nonstandard native sizes persist")
	legacy.clear(); legacy.set_value("display","resolution_size",Vector2i(2560,1600)); legacy.set_value("display","fullscreen",false); legacy.save(prefs.path)
	prefs.load_settings(); check(prefs.fullscreen and prefs.migrated,"Legacy large windows migrate to fullscreen")
	prefs.fullscreen=false; prefs.save_settings()
	restored=Preferences.new(); restored.path=prefs.path; restored.load_settings()
	check(not restored.fullscreen and not restored.migrated,"Explicit window choice is retained after migration")
	for physical in [Vector2i(1920,1080),Vector2i(2048,1536),Vector2i(2712,1220),Vector2i(2560,1600),Vector2i(3840,2160)]:
		var screen=Vector2(physical)
		var safe=Rect2(Vector2(70,14),screen-Vector2(110,32))
		var layout=Layout.frame(screen,safe)
		var content=Rect2(layout.origin,Layout.DESIGN*layout.scale)
		check(safe.grow(.1).encloses(content),"Designed content avoids cutouts")
		check(layout.bounds.size.x>=1279.9 and layout.bounds.size.y>=719.9,"Safe layout retains all gameplay content")
		for buffer in [Vector2i(3840,2160),Vector2i(2560,1600),Vector2i(2048,1536)]:
			var stretch=Vector2(physical)/Vector2(buffer)
			var basis=Vector2(layout.scale/stretch.x,layout.scale/stretch.y)
			check(is_equal_approx(basis.x*stretch.x,basis.y*stretch.y),"Cross-aspect render buffers preserve final physical geometry")
	prefs.mobile_override=true
	for physical in [Vector2(2400,1080),Vector2(2048,1536)]:
		var previous=0.0
		for margin in [0,25,50,75,100]:
			prefs.safe_margin=margin
			var area=prefs.safe_rect(physical,Rect2())
			check(area.position.x>=previous,"Safe margin increases monotonically")
			check(area.size.x>=physical.x*.84,"Maximum black borders remain modest")
			check(is_equal_approx(area.position.x,physical.x-area.end.x),"Unknown cutouts use symmetric margins")
			if margin==0: check(area==Rect2(Vector2.ZERO,physical),"Zero is edge-to-edge")
			previous=area.position.x
	legacy.clear(); legacy.set_value("display","frame_limit",30); legacy.save(prefs.path)
	prefs.load_settings(); prefs.apply(root,false)
	check(Engine.max_fps==0,"Legacy frame caps no longer limit the game")
	DirAccess.remove_absolute(prefs.path)
	if failures==0: print("DISPLAY_RULES_OK: %d checks" % checks)
	quit(1 if failures else 0)
