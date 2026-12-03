extends SceneTree
# Diagnostic only: same strings and transforms, original MSDF versus Harmony raster.
class Sample extends Control:
	var f: Font
	func _draw() -> void:
		draw_string(f,Vector2(0,32),"游戏选项　唱片修复　重叠圆片　全屏",HORIZONTAL_ALIGNMENT_LEFT,-1,28,Color.WHITE)
		draw_string(f,Vector2(0,62),"3840×2160　Lose To Loop　声音的路线",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color.WHITE)
		draw_string(f,Vector2(0,86),"听脚步录音　留下来的，不一定是声音",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size=Vector2i(1920,1200)
	root.content_scale_size=Vector2i.ZERO
	root.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	for i in range(3):
		var f: Font
		if i==0:
			var old=FontVariation.new()
			old.base_font=load("res://assets/fonts/text.ttf")
			old.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):500.0}
			f=old
		else:
			var file=FontFile.new()
			file.load_dynamic_font("res://assets/fonts/HarmonyOS_Sans_SC_Medium.ttf")
			file.multichannel_signed_distance_field=i==1
			file.msdf_size=128
			file.oversampling=3.0
			file.hinting=TextServer.HINTING_LIGHT
			f=file
		var sample=Sample.new(); sample.f=f
		sample.scale=Vector2(3,3); sample.position=Vector2(60,50+i*380)
		root.add_child(sample)
	await create_timer(1).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("E:/LoseToLoop/.tools/font-comparison.png")
	print("FONT_COMPARISON_OK: old MSDF, Harmony MSDF, Harmony raster 3x")
	quit()
