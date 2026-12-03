extends Control
var host: Control
var buttons: Array[Button]=[]

func setup(owner: Control, captions: Array, actions: Array) -> void:
	host=owner; mouse_filter=Control.MOUSE_FILTER_PASS
	for index in range(captions.size()):
		var item=host.button(self,captions[index],Rect2(),actions[index])
		item.treatment="primary" if index==0 else "glass"; item.add_theme_font_size_override("font_size",21)
		item.mouse_filter=Control.MOUSE_FILTER_PASS
		if index==captions.size()-1: item.accent=Color("#c9957d")
		buttons.append(item)

func relayout(bounds: Rect2) -> void:
	custom_minimum_size=Vector2(0,buttons.size()*76-12); size=Vector2(bounds.size.x,custom_minimum_size.y)
	for index in range(buttons.size()):
		buttons[index].position=Vector2(0,index*76); buttons[index].size=Vector2(size.x,64)
