extends SceneTree
const Recovery=preload("res://scripts/display_recovery.gd")
var checks: int=0
var failed: bool=false
func check(value: bool, message: String) -> void:
	checks+=1
	if not value: push_error(message); failed=true
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var watch=Recovery.new()
	var single=[[Vector2i.ZERO,Vector2i(1920,1080),96,1.0]]
	watch.observed=single.duplicate(true)
	check(not watch.sample(single,1.0),"Stable monitor must not force a fullscreen reset")
	check(not watch.sample([],1.0),"No monitor must not trigger recovery")
	var changed=[[Vector2i.ZERO,Vector2i(2560,1600),144,1.5]]
	check(not watch.sample(changed,1.0),"New topology must settle first")
	check(not watch.sample(changed,.4),"Transient topology waits")
	check(watch.sample(changed,.21),"Stable changed resolution/DPI must recover")
	check(not watch.sample(single,.4),"Replug during debounce resets the wait")
	check(watch.sample(single,.7),"Reconnect to original monitor still recovers")
	check(Recovery.reachable_position(Vector2i(3000,-400),Vector2i(1280,720),Rect2i(0,0,1920,1040))==Vector2i(640,0),"Lost window returns to usable screen")
	watch.free()
	var host=preload("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	current_scene=host
	await create_timer(4.6).timeout
	for viewport_size in [Vector2i(1280,720),Vector2i(2560,1600),Vector2i(1920,1080)]:
		root.content_scale_size=viewport_size
		await process_frame; await process_frame
		host.fit()
		check(host.size.is_equal_approx(root.get_visible_rect().size),"Root clip covers resized viewport")
	var desired=host.preferences.resolution_size
	if DisplayServer.get_name()!="headless":
		host.preferences.fullscreen=true
		host.display_recovery.pending=true
		await host.display_recovery.recover()
		check(root.content_scale_size==desired,"Recovery preserves requested render resolution")
		check(root.size==DisplayServer.screen_get_size(root.current_screen),"Recovery covers the native monitor")
		check(host.size.is_equal_approx(root.get_visible_rect().size),"Recovery refreshes root clipping")
	host.music.shutdown(); host.audio.shutdown(); host.free()
	await process_frame; await process_frame; await create_timer(.2).timeout
	if not failed: print("DISPLAY_RECOVERY_OK: ",checks," checks, display=",DisplayServer.get_name())
	quit(1 if failed else 0)
