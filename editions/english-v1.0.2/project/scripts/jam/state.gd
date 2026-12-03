extends RefCounted
const SOURCES=["counter","window","door"]
const ROUNDS=[
	[[["rain","A"],["quiet","B"]],[["rain","B"],["rain","A"]],[["rain","A"],["quiet","A"]]],
	[[["quiet","B"],["quiet","A"]],[["quiet","A"],["rain","A"]],[["rain","A"],["quiet","A"]]]
]
var path="user://jam_closing_track_demo.json"
var phase="intro"
var round_index=0
var selected: Array=[0,0,0]
var kept: Array=[-1,-1,-1]
var focus=0
var intro_step=0
var ending_step=0
var finished=false
var undo_stack: Array=[]
var redo_stack: Array=[]
var journal: Array=[]

func target() -> Array: return ["rain" if round_index==0 else "quiet","A"]
func features(index: int, take: int=-2) -> Array:
	var chosen=int(selected[index]) if take==-2 else take
	return ROUNDS[round_index][index][clampi(chosen,0,1)]
func match_count() -> int:
	var result=0
	for i in range(3):
		if int(kept[i])>=0 and features(i,int(kept[i]))==target(): result+=1
	return result
func complete() -> bool: return match_count()==3
func mismatch(index: int) -> String:
	var value=features(index)
	if value==target(): return "take_kept"
	if value[0]!=target()[0] and value[1]!=target()[1]: return "mismatch_both"
	return "mismatch_env" if value[0]!=target()[0] else "mismatch_rhythm"
func snapshot() -> Dictionary:
	return {"phase":phase,"round":round_index,"selected":selected.duplicate(),"kept":kept.duplicate(),
		"focus":focus,"intro_step":intro_step,"ending_step":ending_step,"finished":finished}
func restore(data: Dictionary) -> void:
	phase=str(data.get("phase","intro"))
	if phase not in ["intro","room","ending","finished"]: phase="intro"
	round_index=clampi(int(data.get("round",0)),0,1)
	selected=valid_array(data.get("selected",[]),0,1,0)
	kept=valid_array(data.get("kept",[]),-1,1,-1)
	focus=clampi(int(data.get("focus",0)),0,2)
	intro_step=clampi(int(data.get("intro_step",0)),0,3)
	ending_step=clampi(int(data.get("ending_step",0)),0,4)
	finished=bool(data.get("finished",false))
func valid_array(value: Variant, low: int, high: int, fallback: int) -> Array:
	var result=[]
	for i in range(3):
		result.append(clampi(int(value[i]),low,high) if value is Array and i<value.size() and (value[i] is int or value[i] is float) else fallback)
	return result
func record(before: Dictionary) -> bool:
	if before==snapshot(): return false
	undo_stack.append(before)
	if undo_stack.size()>64: undo_stack.pop_front()
	redo_stack.clear(); save(); return true
func choose(index: int,take: int) -> bool:
	if phase!="room" or index<0 or index>2 or take<0 or take>1: return false
	var before=snapshot(); focus=index; selected[index]=take; return record(before)
func keep(index: int) -> bool:
	if phase!="room" or index<0 or index>2: return false
	var before=snapshot(); focus=index; kept[index]=selected[index]; return record(before)
func release(index: int) -> bool:
	if phase!="room" or index<0 or index>2: return false
	var before=snapshot(); kept[index]=-1; return record(before)
func advance() -> bool:
	var before=snapshot()
	if phase=="intro":
		if intro_step<3: intro_step+=1
		else: phase="room"
	elif phase=="room" and complete():
		if round_index==0: round_index=1; selected=[0,0,0]; kept=[-1,-1,-1]; focus=0
		else: phase="ending"; ending_step=0
	elif phase=="ending":
		if ending_step<4: ending_step+=1
		else: phase="finished"; finished=true
	return record(before)
func undo() -> bool:
	if undo_stack.is_empty(): return false
	redo_stack.append(snapshot()); restore(undo_stack.pop_back()); save(); return true
func redo() -> bool:
	if redo_stack.is_empty(): return false
	undo_stack.append(snapshot()); restore(redo_stack.pop_back()); save(); return true
func remember(text: String) -> void:
	if text.is_empty() or (not journal.is_empty() and journal.back()==text): return
	journal.append(text)
	if journal.size()>100: journal.pop_front()
func save() -> void:
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return
	var data=snapshot(); data["journal"]=journal; data["undo"]=undo_stack; data["redo"]=redo_stack
	file.store_string(JSON.stringify(data)); file.close()
	DirAccess.rename_absolute(path+".tmp",path)
func load_save() -> bool:
	if not FileAccess.file_exists(path): return false
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary: return false
	restore(data)
	journal=[]
	for item in data.get("journal",[]) if data.get("journal",[]) is Array else []:
		if item is String and item.length()<2000: journal.append(item)
	undo_stack=valid_history(data.get("undo",[])); redo_stack=valid_history(data.get("redo",[]))
	return true
func valid_history(value: Variant) -> Array:
	var result=[]
	if value is Array:
		for item in value.slice(maxi(0,value.size()-64)):
			if item is Dictionary: result.append(item)
	return result
