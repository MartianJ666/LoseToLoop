extends "res://scripts/ui/settings_choice.gd"
var host: Control
var choices: Array=[]
var current_value: Variant
var on_change: Callable

func _ready() -> void:
	super._ready(); kind="dropdown"; mouse_filter=Control.MOUSE_FILTER_PASS
	pressed.connect(open_choices)

func open_choices() -> void:
	var manager=host.display_settings
	if manager.trigger==self and is_instance_valid(manager.dropdown): manager.close_dropdown(); return
	var list=manager.prepare_popup(self,choices.size())
	for entry in choices:
		manager.item(list,str(entry.caption),entry.value==current_value,func(): choose(entry))

func choose(entry: Dictionary) -> void:
	current_value=entry.value; text=str(entry.caption)
	host.display_settings.close_dropdown(false)
	if on_change.is_valid(): on_change.call(current_value)

static func percentages(current: int, suffix: String="%") -> Array:
	var result=[]
	for value in range(101): result.append({"caption":str(value)+suffix,"value":value})
	return result
