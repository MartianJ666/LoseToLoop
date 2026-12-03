extends RefCounted
## Shared rail, thumb, hit area and value alignment for continuous settings.
static func attach(host: Control, panel: Control, caption: String, value: float, suffix: String="%") -> Dictionary:
	var slider=HSlider.new(); slider.min_value=0; slider.max_value=100; slider.step=1; slider.value=value
	# SettingsScroll arbitrates horizontal edits against vertical page swipes.
	slider.set_meta("setting_role","slider"); slider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	slider.accessibility_name=Localization.tr_text(caption); panel.slot.add_child(slider)
	for key in ["slider","grabber_area","grabber_area_highlight"]:
		var rail=StyleBoxFlat.new(); rail.bg_color=Color("#d3ad73") if key!="slider" else Color("#657572")
		rail.set_corner_radius_all(2); rail.content_margin_top=2; rail.content_margin_bottom=2
		slider.add_theme_stylebox_override(key,rail)
	var amount=host.label(panel.slot,str(roundi(slider.value))+suffix,Vector2.ZERO,64,20,Color("#eee5d2"))
	amount.set_meta("setting_role","value"); amount.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	amount.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	slider.value_changed.connect(func(number): amount.text=str(roundi(number))+suffix)
	return {"slider":slider,"value":amount}
