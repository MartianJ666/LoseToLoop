extends Node
## Windows does not emit Window.dpi_changed. Poll display topology as well.
var host: Control
var observed: Array=[]
var pending: bool=false
var stable_for: float=0.0
var elapsed: float=0.0
var recovering: bool=false
var enabled: bool=true
var recovery_count: int=0

func _ready() -> void:
	enabled=OS.get_name()=="Windows" and not host.preferences.is_mobile() and not host.test_mode
	if not enabled: set_process(false); return
	observed=topology()
	get_window().dpi_changed.connect(request_recovery)
	get_window().focus_entered.connect(check_display)

func topology() -> Array:
	var result: Array=[]
	for index in DisplayServer.get_screen_count():
		result.append([DisplayServer.screen_get_position(index),DisplayServer.screen_get_size(index),
			DisplayServer.screen_get_dpi(index),DisplayServer.screen_get_scale(index)])
	return result

func sample(value: Array, delta: float) -> bool:
	# Wait for a stable topology, rather than fight successive unplug/plug events.
	if value.is_empty(): stable_for=0.0; return false
	if value!=observed:
		observed=value.duplicate(true); pending=true; stable_for=0.0
	elif pending: stable_for+=delta
	return pending and stable_for>=0.6

func request_recovery() -> void:
	pending=true; stable_for=0.0

func check_display() -> void:
	if not enabled or recovering: return
	var value=topology()
	if value!=observed: sample(value,0.0)
	var window=get_window()
	var count=DisplayServer.get_screen_count()
	if count<=0: return
	var screen=clampi(window.current_screen,0,count-1)
	if host.preferences.fullscreen and window.mode==Window.MODE_FULLSCREEN:
		if window.size!=DisplayServer.screen_get_size(screen):
			if not pending: request_recovery()

func _process(delta: float) -> void:
	if recovering: return
	elapsed+=delta
	if elapsed<0.2: return
	var interval=elapsed; elapsed=0.0
	check_display()
	if sample(topology(),interval) and get_window().has_focus():
		recover.call_deferred()

static func reachable_position(position: Vector2i, size: Vector2i, area: Rect2i) -> Vector2i:
	# Keep the top and left reachable, even if the requested window is oversized.
	return Vector2i(clampi(position.x,area.position.x,area.position.x+maxi(0,area.size.x-size.x)),
		clampi(position.y,area.position.y,area.position.y+maxi(0,area.size.y-size.y)))

func recover() -> void:
	if recovering or not pending: return
	var count=DisplayServer.get_screen_count()
	if count<=0: return
	recovering=true; pending=false
	var window=get_window()
	var screen=clampi(window.current_screen,0,count-1)
	if host.preferences.fullscreen:
		# Reset the native HWND bounds too; relayout alone cannot repair a stale clip.
		window.mode=Window.MODE_WINDOWED
		await get_tree().process_frame
		window.current_screen=screen
		window.position=DisplayServer.screen_get_position(screen)
		window.size=DisplayServer.screen_get_size(screen)
		window.mode=Window.MODE_FULLSCREEN
	else:
		window.current_screen=screen
		window.position=reachable_position(window.position,window.size,DisplayServer.screen_get_usable_rect(screen))
	window.content_scale_size=host.preferences.resolution_size
	await get_tree().process_frame
	await get_tree().process_frame
	host.fit()
	observed=topology(); stable_for=0.0; recovering=false; recovery_count+=1
	print("DISPLAY_RECOVERED: screen=",screen," output=",window.size," buffer=",window.content_scale_size)
