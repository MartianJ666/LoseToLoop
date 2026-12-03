extends SceneTree

const RainState=preload("res://scripts/rain_state.gd")
const ClimaxState=preload("res://scripts/climax_state.gd")
const OverloadState=preload("res://scripts/overload_state.gd")
const DoorState=preload("res://scripts/door_state.gd")

var checks=0
var failed=false

func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failed=true
		push_error("FINAL_SAVE_FUZZ: "+message)

func invalid_value_for(original: Variant) -> Variant:
	if original is bool: return 2
	if original is String: return []
	if original is int or original is float: return {}
	if original is Array or original is Dictionary: return null
	return String.chr(0)

func mutate_and_check(validator: Callable, base: Dictionary, label: String) -> void:
	var required=[]
	for key in base:
		var original=base[key]
		if original is Array:
			if original.is_empty(): required.append([key])
			for index in range(original.size()): required.append([key,index])
		elif original is Dictionary:
			if original.is_empty(): required.append([key])
			for child in original:
				required.append([key,child])
		else:
			required.append([key])
	for target in required:
		var data=base.duplicate(true)
		var container=data[target[0]]
		var original=container if target.size()==1 else container[int(target[1])] if container is Array else container[target[1]]
		var replacement=invalid_value_for(original)
		if target.size()==1:
			data[target[0]]=replacement
		elif container is Array:
			container[int(target[1])]=replacement
		else:
			container[target[1]]=replacement
		check(not validator.call(data),label+" accepted malformed "+str(target)+" replacement "+str(replacement))

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var climax=ClimaxState.new()
	mutate_and_check(func(data): return ClimaxState.valid(data),climax.data(),"climax")
	var overload=OverloadState.new()
	overload.stage="waiting"
	overload.beat=0
	overload.knot=3
	overload.photo_seen=true
	overload.rings=[3,6,1]
	overload.needle_taken=true
	overload.routes=[0,0,0,0,0,0]
	overload.pressed_beats=3
	overload.seal_step=4
	mutate_and_check(func(data): return OverloadState.valid(data),overload.data(),"overload")
	var door=DoorState.new()
	door.stage="end"
	mutate_and_check(func(data): return DoorState.valid(data),door.data(),"door")

	var root_state=RainState.new()
	root_state.path="user://final-audit-save-fuzz.json"
	root_state.flags={"filed":true}
	root_state.notes={}
	root_state.climax=ClimaxState.new()
	root_state.overload=OverloadState.new()
	root_state.door=DoorState.new()
	var path=ProjectSettings.globalize_path(root_state.path)
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(root_state.path+suffix): DirAccess.remove_absolute(path+suffix)
	check(root_state.save(),"first atomic save writes")
	var root_data=JSON.parse_string(FileAccess.get_file_as_string(root_state.path))
	check(root_data is Dictionary,"rain fixture serializes")
	mutate_and_check(func(data): return root_state.valid(data),root_data,"rain")

	# Atomic-save recovery: either the current file or its last valid backup must load.
	root_state.view="room"
	root_state.notes["round2"]="recoverable"
	check(root_state.save(),"second atomic save writes and creates backup")
	var broken=FileAccess.open(root_state.path,FileAccess.WRITE)
	broken.store_string("{broken")
	broken.close()
	var recovered=RainState.new()
	recovered.path=root_state.path
	check(recovered.load_save(),"corrupt primary falls back to valid backup")
	check(recovered.flags.has("filed"),"backup contains the last valid checkpoint")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(root_state.path+suffix): DirAccess.remove_absolute(path+suffix)

	print("FINAL_SAVE_FUZZ_OK: ",checks," checks")
	quit(1 if failed else 0)
