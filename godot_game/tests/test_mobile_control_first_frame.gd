extends SceneTree

# New functional controls must be readable even while a scene transition pauses
# their processing; reproduces the empty bordered buttons seen on Android.
func _initialize() -> void: call_deferred("run")

func run() -> void:
	preload("res://scripts/localization.gd").set_language("zh")
	for caption in ["等一等","退后半步","伸手扶门","走进门里","带回柜台","合起来试听"]:
		var button=preload("res://scripts/ui/action_button.gd").new()
		button.text=caption; button.size=Vector2(284,48)
		button.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(button)
		assert(button.caption_label.text==caption,"Paused transition must not show an empty functional button: "+caption+" got "+button.caption_label.text)
		assert(button.caption_label.visible,"First-frame caption must be visible")
		button.free()
	print("CONTROL_FIRST_FRAME_OK: six paused transition controls")
	quit()
