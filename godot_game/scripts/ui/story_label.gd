extends Label
# Keep Label's sizing, plain text, animation and accessibility contract. A native
# rich-text child supplies run-level emphasis; it never receives clicks or focus.
const Type=preload("res://scripts/ui/story_typography.gd")
var semantic_role="body"
var context=""
var ink=Color("#eee5d2")
var reading: RichTextLabel
var cached: Array=[]
var styling=false
var measured_wrap=false

func configure(role: String, scope: String="") -> void:
	semantic_role=role; context=scope
	var font=Type.font_for(role)
	if get_theme_font("font")!=font: add_theme_font_override("font",font)
	if is_inside_tree(): refresh()

func _ready() -> void:
	reading=RichTextLabel.new(); reading.name="FormattedText"
	reading.mouse_filter=Control.MOUSE_FILTER_IGNORE; reading.focus_mode=Control.FOCUS_NONE
	reading.scroll_active=false; reading.selection_enabled=false; reading.threaded=false
	reading.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	reading.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	Type.configure_rich(reading)
	add_child(reading); refresh()

func _process(_delta: float) -> void: refresh()

func text_height() -> float:
	# RichTextLabel counts separation after the last line; native Label does not.
	return maxf(0,reading.get_content_height()-get_theme_constant("line_spacing")) if is_instance_valid(reading) else 0

func _notification(what: int) -> void:
	if what==NOTIFICATION_DRAW and is_instance_valid(reading) and not styling: refresh()

func refresh() -> void:
	if not is_instance_valid(reading) or styling: return
	styling=true
	if text.length()>4: autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var current=get_theme_color("font_color")
	if current.a>0: ink=current
	var display_source=Localization.tr_text(text)
	var state=[text,display_source,Localization.language,size,semantic_role,context,ink,get_theme_font_size("font_size"),get_theme_constant("line_spacing"),horizontal_alignment,vertical_alignment,autowrap_mode,visible_characters,clip_text,measured_wrap]
	if state!=cached:
		cached=state.duplicate(); reading.size=size
		var manual_wrap=measured_wrap or (Localization.language=="en" and semantic_role=="guide")
		reading.autowrap_mode=TextServer.AUTOWRAP_OFF if manual_wrap else autowrap_mode
		var base_font_size=get_theme_font_size("font_size")
		var fitted_size=base_font_size
		var display_text=display_source
		var type_font=Type.font_for(semantic_role)
		var should_fit=clip_text or semantic_role=="guide"
		if not manual_wrap and should_fit: reading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		reading.add_theme_constant_override("line_separation",get_theme_constant("line_spacing"))
		while true:
			display_text=preload("res://scripts/ui/chapter_copy.gd").wrap(display_source,type_font,fitted_size,maxf(1,size.x-2),true) if manual_wrap else display_source
			reading.add_theme_font_size_override("normal_font_size",fitted_size)
			# Measure the actual rich text, including emphasis and line separation.
			# Plain Font metrics alone can accept a last line that the renderer clips.
			Type.populate(reading,display_text,context,ink,semantic_role,horizontal_alignment)
			if not should_fit or fitted_size<=12 or text_height()<=size.y+1: break
			fitted_size-=1
		reading.visible_characters=visible_characters
		var height=text_height()
		reading.position=Vector2(0,maxf(0,(size.y-height)*(.5 if vertical_alignment==VERTICAL_ALIGNMENT_CENTER else 1.0 if vertical_alignment==VERTICAL_ALIGNMENT_BOTTOM else 0)))
		reading.clip_contents=clip_text
	# Hide only the native glyphs, never the parent CanvasItem or its children.
	for key in ["font_color","font_shadow_color","font_outline_color"]:
		if get_theme_color(key).a>0: add_theme_color_override(key,Color.TRANSPARENT)
	styling=false
