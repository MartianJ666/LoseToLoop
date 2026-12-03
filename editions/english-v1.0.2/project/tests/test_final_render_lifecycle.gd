extends SceneTree

const Antialias=preload("res://scripts/ui/scene_antialias.gd")
const PixelScene=preload("res://scripts/ui/pixel_scene.gd")

var checks=0
var failed=false

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failed=true
		push_error("FINAL_RENDER_LIFECYCLE: "+message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host)
	await process_frame
	host.test_mode=true
	host.preferences.mobile_override=false
	host.preferences.antialiasing=2
	var aa=Antialias.new(); aa.host=host; host.overlay.add_child(aa)
	await process_frame
	check(aa.visible,"desktop fine FXAA is enabled")
	check(aa.copy.copy_mode==BackBufferCopy.COPY_MODE_VIEWPORT,"desktop FXAA copies the scene buffer")
	host.preferences.antialiasing=0
	await process_frame
	check(not aa.visible and aa.copy.copy_mode==BackBufferCopy.COPY_MODE_DISABLED,"desktop hard-edge mode disables the pass")
	host.preferences.mobile_override=true
	host.preferences.quality=2
	await process_frame
	check(not aa.visible,"mobile keeps authored hard pixel edges")

	var pixel=PixelScene.new()
	root.add_child(pixel)
	await process_frame
	pixel._process(0.0)
	check(not pixel.is_processing(),"orphaned pixel canvas stops processing")
	host.audio.shutdown()
	host.queue_free()
	aa.queue_free()
	pixel.queue_free()
	await process_frame
	await process_frame
	print("FINAL_RENDER_LIFECYCLE_OK: ",checks," checks")
	quit(1 if failed else 0)
