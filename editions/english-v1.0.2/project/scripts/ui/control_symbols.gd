extends RefCounted
# Shared, native-resolution vectors for navigation rather than font glyphs.
static func kind(caption: String) -> String:
	return {"返回":"back","返回柜台":"back","回到唱片行":"back","回到主界面":"home","选项设置":"settings","调查记录":"notes","开启声音":"muted","关闭声音":"sound","暂停":"pause","继续":"play"}.get(caption,"")

static func paint(canvas: CanvasItem, center: Vector2, symbol: String, ink: Color) -> void:
	preload("res://scripts/ui/icon_atlas.gd").paint(canvas,center,symbol,ink)

static func configure(button: Button, caption: String, box: Rect2, explicit_kind: String="") -> void:
	button.set("symbol",kind(caption) if explicit_kind.is_empty() else explicit_kind)
	button.text=""
	button.set_meta("functional_caption",caption)
	button.accessibility_name=caption; button.tooltip_text=caption
	button.set_meta("cursor_caption",caption)
	button.position=box.position+Vector2((box.size.x-48)*.5,(box.size.y-48)*.5)
	button.size=Vector2(48,48)
	# Text can leave a cached native minimum size until the next UI pass.
	button.set_deferred("size",Vector2(48,48))
