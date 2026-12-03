extends SceneTree

const Action = preload("res://scripts/ui/action_button.gd")
const Symbols = preload("res://scripts/ui/control_symbols.gd")
var checks = 0
var failures = 0

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("AUDIT_G3: " + why)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var h = load("res://scenes/main.tscn").instantiate()
	root.add_child(h)
	current_scene = h
	h.test_mode = true
	h.clear(h.overlay)
	h.music.shutdown()
	for language in ["zh", "en"]:
		Localization.set_language(language)
		for caption in ["接好这三段", "放下唱针，合听", "光圈到刻痕时，点一下", "我就是小满", "旋转碎片"]:
			var box = Rect2(200, 200, 192, 44)
			var b = h.button(h.overlay, caption, box, func(): pass)
			check(b.size.is_equal_approx(box.size), language + ": fixed size immediately after ready: " + caption)
			check(b.caption_label.text == Localization.tr_text(caption), language + ": caption exists before processing: " + caption)
			b.set_process(false)
			await process_frame
			check(b.size.is_equal_approx(box.size), language + ": paused first frame keeps size: " + caption)
			check(Rect2(Vector2.ZERO, b.size).grow(1).encloses(b.caption_label.get_rect()), language + ": caption stays inside target: " + caption)
			b.free()
		var icon = h.button(h.overlay, "返回", Rect2(200, 200, 90, 48), func(): pass)
		await process_frame
		check(icon.size == Vector2(48, 48) and not icon.caption_label.visible, language + ": symbol target keeps 48px geometry and hides caption")
		icon.free()
	var hit = h.ObjectHit.new()
	hit.outline = PackedVector2Array([Vector2.ZERO, Vector2(80, 0), Vector2(80, 40), Vector2(0, 40)])
	hit.size = Vector2(80, 40)
	hit.text = "A transparent object hotspot"
	h.overlay.add_child(hit)
	check(not hit is Action and hit._has_point(Vector2(20, 20)), "object hotspots retain their independent hit-test implementation")
	hit.free()
	h.audio.shutdown()
	h.music.shutdown()
	h.free()
	await process_frame
	print("AUDIT_GROUP3_V101 checks=", checks, " failures=", failures)
	quit(1 if failures else 0)
