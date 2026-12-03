extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var translation=Translation.new()
	translation.locale="en"
	translation.add_message("开始游戏","Start Game")
	TranslationServer.add_translation(translation)
	TranslationServer.set_locale("en")
	var label=Label.new()
	label.text="开始游戏"
	label.position=Vector2(100,100)
	label.size=Vector2(400,100)
	label.add_theme_font_size_override("font_size",36)
	root.add_child(label)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/.tmp/auto-translate.png")
	print("AUTO_TRANSLATE_RESULT ",TranslationServer.translate("开始游戏")," mode=",label.auto_translate_mode)
	quit()
