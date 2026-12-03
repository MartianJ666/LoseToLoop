extends Button
# Original vector drawings, rendered at UI resolution rather than through the pixel scene.
var symbol: String="auto"
var words: bool=true
var active: bool=false
func _ready() -> void:
	preload("res://scripts/ui/button_skin.gd").apply(self)

func present(caption: String, kind: String, show_words: bool, enabled_state: bool=false) -> void:
	symbol=kind; words=show_words; active=enabled_state
	text=caption if words else ""
	tooltip_text=caption
	queue_redraw()

func _draw() -> void:
	if words: return
	var ink=Color("#cba879") if active else Color("#a8b1b3")
	if not OS.has_feature("mobile") and (is_hovered() or has_focus()) or is_pressed(): ink=Color("#e9e4d8")
	if disabled: ink.a=.45
	preload("res://scripts/ui/icon_atlas.gd").paint(self,size*.5,symbol,ink)
