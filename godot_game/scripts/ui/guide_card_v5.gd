extends Control
const Design=preload("res://scripts/ui/chapter_design.gd")
var chapter: RefCounted
var motion: Tween
const HOME=Vector2(854,46)
const Copy=preload("res://scripts/ui/chapter_copy.gd")
func prepare_text(item: Label) -> void:
	if item.get_meta("source_copy","").is_empty() or item.text!=item.get_meta("wrapped_copy",""):
		item.set_meta("source_copy",Copy.clean(item.text))
	var source: String=item.get_meta("source_copy","")
	source=Localization.tr_text(source)
	item.autowrap_mode=TextServer.AUTOWRAP_OFF
	item.text=Copy.wrap(source,item.get_theme_font("font"),item.get_theme_font_size("font_size"),312)
	item.set_meta("wrapped_copy",item.text)
	item.set_meta("display_language",Localization.language)
func setup(owner: RefCounted) -> void:
	chapter=owner; mouse_filter=Control.MOUSE_FILTER_IGNORE
	chapter.guide.configure("guide",chapter.view)
	chapter.guide.add_theme_font_size_override("font_size",19)
	chapter.guide.add_theme_color_override("font_color",Design.TEXT)
	chapter.feedback.configure("meta",chapter.view)
	chapter.feedback.add_theme_font_size_override("font_size",16)
	chapter.feedback.add_theme_color_override("font_color",Color("#9aaba5"))
	chapter.guide.reparent(self,false); chapter.feedback.reparent(self,false)
	chapter.guide.position=Vector2(18,4); chapter.feedback.position=Vector2(18,50)
	relayout()
	set_meta("layout_base",Rect2(HOME,size)); position=HOME+Vector2(28,0)
	motion=create_tween()
	motion.tween_property(self,"position",HOME,.01 if chapter.host.preferences.reduced_motion else Design.ENTER).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
func relayout() -> void:
	prepare_text(chapter.guide); prepare_text(chapter.feedback)
	var has_feedback=not chapter.feedback.get_meta("source_copy", "").is_empty() and chapter.guide.get_meta("source_copy", "")!=chapter.feedback.get_meta("source_copy", "")
	chapter.feedback.visible=has_feedback
	# All header copy stays within the same 46..138 reading band as the title.
	# Reserve separate rows so a long objective cannot displace feedback into art.
	chapter.guide.size=Vector2(316,50 if has_feedback else 76)
	chapter.guide.measured_wrap=true
	chapter.guide.clip_text=true
	chapter.guide.refresh()
	var guide_height=minf(chapter.guide.size.y,chapter.guide.text_height())
	chapter.guide.size.y=maxf(24,guide_height)
	chapter.feedback.position=Vector2(18,guide_height+10)
	chapter.feedback.size=Vector2(316,maxf(24,80-guide_height-10))
	chapter.feedback.measured_wrap=true
	chapter.feedback.clip_text=true
	size=Vector2(348,88)
func _process(_dt: float) -> void:
	if is_instance_valid(chapter.guide): relayout(); queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(Design.INK,.98))
	draw_line(Vector2(0,8),Vector2(0,size.y-8),Design.ACCENT,2,true)
