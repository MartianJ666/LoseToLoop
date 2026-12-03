extends SceneTree

const Rain=preload("res://scripts/rain_chapter.gd")
var host: Control
var chapter: RefCounted

func _initialize() -> void:
	call_deferred("run")

func hold(frames: int) -> void:
	for _frame in range(frames): await process_frame

func transition(view: String) -> void:
	host.dispatch(func(): chapter.show(view))
	await hold(42)

func run() -> void:
	host=load("res://scenes/main.tscn").instantiate()
	root.add_child(host); current_scene=host
	await process_frame
	host.test_mode=true
	host.preferences.path="user://qa_flicker_transitions.cfg"
	host.preferences.fullscreen=false
	host.preferences.reduced_motion=false
	host.preferences.set_resolution(Vector2i(1920,1080))
	host.preferences.apply(root)
	host.music.shutdown(); host.music.set_process(false)
	host.clear(host.overlay)
	chapter=Rain.new(host); host.rain=chapter; host.rain_active=true; host.started=true
	chapter.model.path="user://qa_flicker_transitions.json"
	chapter.model.flags={"lifted":true,"parcel":true,"box":true,"score":true,"shelf":true,"second":true,"repaired":true,"joined":true,"returned":true,"tag":true,"filed":true}
	chapter.model.climax.stage="resolved"
	chapter.model.climax.choice=0
	chapter.model.overload.stage="waiting"
	chapter.show("room")
	await hold(36)
	for view in ["parcel","room","photo","room","player","room","overload","room","climax","room","door","room"]:
		await transition(view)
	print("FLICKER_TRANSITION_CAPTURE_OK: ordinary scene carries")
	chapter.stop(); host.audio.shutdown(); host.music.shutdown()
	await process_frame
	quit()
