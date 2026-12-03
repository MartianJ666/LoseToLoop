extends SceneTree

func _initialize() -> void:
	# Isolated APPDATA supplied by the runner; exercise normal startup, not QA overrides.
	var cfg=ConfigFile.new()
	cfg.set_value("display","resolution_size",Vector2i(2560,1600))
	cfg.set_value("display","fullscreen",false)
	cfg.save("user://preferences.cfg")
	call_deferred("verify")

func verify() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await create_timer(4.6).timeout
	await RenderingServer.frame_post_draw
	var wanted=Vector2i(2560,1600)
	var native=game.preferences.native_size(root.current_screen)
	var saved=ConfigFile.new(); saved.load("user://preferences.cfg")
	var passed=root.mode==Window.MODE_FULLSCREEN and root.size==native
	passed=passed and Vector2i(root.get_texture().get_size())==wanted
	passed=passed and saved.get_value("display","layout_version",0)==3
	passed=passed and saved.get_value("display","fullscreen",false)
	var mapping=root.get_screen_transform(); mapping.origin=Vector2.ZERO
	var bounds=(mapping*game.root.get_global_transform())*game.content_bounds
	passed=passed and bounds.position.length()<1 and bounds.size.distance_to(Vector2(native))<1
	print("MIGRATION_ACTUAL: mode=",root.mode," selected=",game.preferences.resolution_size," buffer=",root.get_texture().get_size()," output=",root.size," coverage=",bounds)
	game.music.shutdown(); game.audio.shutdown(); game.free()
	await process_frame; await process_frame; await create_timer(.2).timeout
	if passed: print("DISPLAY_STARTUP_OK: legacy 2560x1600 window launches and persists native fullscreen with an exact render buffer")
	else: push_error("Normal legacy startup did not produce native fullscreen")
	quit(0 if passed else 1)
