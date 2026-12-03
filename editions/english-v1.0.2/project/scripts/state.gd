extends RefCounted
# Puzzle rules and save data are independent of presentation and audio.
const SAVE_PATH = "user://chapter_demo.json"
var day: int = 1
var flags: Dictionary = {}
var evidence: Array[String] = []
var rpm: int = 45
var needle: int = 0
var offset: int = 0
var environment: bool = false
var drawer_input: Array[String] = []
var hints_used: int = 0
var muted: bool = false
var finished: bool = false
var save_path: String = SAVE_PATH
var last_room: String = "counter"
var observations: Dictionary={}
var auditions: Dictionary={}

func observe(id: String, title: String, body: String, replay: String="") -> void:
	observations[id]={"title":title,"body":body,"replay":replay}

func puzzle_available(index: int) -> bool:
	match index:
		0: return has("parcel")
		1: return has("puzzle_0")
		2: return has("puzzle_1")
		3: return day==2 and has("aligned") and has("puzzle_2")
		4: return has("puzzle_3") and has("memory_unlocked")
		5: return has("puzzle_4")
	return false

func complete_puzzle(index: int) -> bool:
	if not puzzle_available(index): return false
	mark("puzzle_%d" % index)
	if index==3:
		mark("drawer_open")
		add_evidence("photo")
	return true

func all_puzzles_complete() -> bool:
	for index in range(6):
		if not has("puzzle_%d" % index): return false
	return true

func can_remember() -> bool:
	return has("memory_unlocked") and all_puzzles_complete() and has("core_installed")

func install_core() -> bool:
	if not has("memory_unlocked") or not all_puzzles_complete(): return false
	return mark("core_installed")

func observe_memory(piece: String) -> bool:
	if not can_remember() or piece not in ["keys","stool","hand"]: return false
	return mark("memory_"+piece)

func memory_complete() -> bool:
	return can_remember() and has("memory_keys") and has("memory_stool") and has("memory_hand")

func remember_as(choice: int) -> bool:
	if not memory_complete() or choice not in [0,1] or finished: return false
	flags.erase("memory_name_wait"); flags.erase("memory_name_space")
	mark("memory_name_wait" if choice==0 else "memory_name_space")
	mark("memory_returned")
	return true

func record_name() -> String:
	if has("memory_name_wait"): return "等一等"
	if has("memory_name_space"): return "空拍"
	return "未命名"

func finish_chapter() -> bool:
	if finished or not memory_complete() or not has("memory_returned"): return false
	mark("record_filed")
	finished=true
	return true

func has(key: String) -> bool:
	return bool(flags.get(key, false))

func mark(key: String) -> bool:
	if has(key): return false
	flags[key] = true
	return true

func add_evidence(key: String) -> bool:
	if key in evidence: return false
	evidence.append(key)
	var story=preload("res://scripts/story.gd")
	if story.EVIDENCE.has(key):
		var data=story.EVIDENCE[key]
		observe(key,data[0],data[2],{"pause":"a_clean","musicbox":"memory","knock":"b_rain","response":"combo_1"}.get(key,""))
	return true

func record_a_ready() -> bool:
	return has("parcel") and has("puzzle_2") and has("needle_box") and has("sleeve") and rpm == 33 and needle == 1

func save_fragment(record: String, listened_seconds: float) -> String:
	if listened_seconds < 6.0: return "再听一会儿，这段还没放完"
	if record == "a":
		if not record_a_ready(): return "还是有杂音，看看封套和唱针盒上的提示"
		mark("a_repaired")
		add_evidence("pause")
		return "已记录：第四拍后空了两拍，曲子才继续"
	if record == "b":
		if day<2: return "先把第一张唱片听明白"
		if not environment: return "雨里好像还有别的声音，换成环境声试试"
		mark("knock_found")
		add_evidence("knock")
		return "已记录：两短一长，有人在敲桌沿"
	if record != "compare": return "这张唱片还读不了"
	if day<2 or not has("a_repaired") or not has("knock_found"):
		return "先分别记下两张唱片里的线索，再放在一起听"
	if offset != 1: return "还没对上，挪一拍再听听"
	mark("aligned")
	add_evidence("response")
	return "已记录：这三下刚好接住空拍，像是在回答谁"

func match_musicbox(choice: int) -> bool:
	if not has("a_repaired") or choice != 1: return false
	mark("box_matched")
	add_evidence("musicbox")
	return true

func can_close() -> bool:
	return day == 1 and has("a_repaired") and has("box_matched")

func close_day() -> bool:
	if not can_close(): return false
	day = 2
	mark("day2")
	return true

func try_drawer(sequence: Array[String]) -> bool:
	# The old three-button shortcut no longer grants the photograph.
	return has("puzzle_3") and sequence == ["short", "short", "long"]

func link_evidence(a: String, b: String) -> bool:
	if not has("drawer_open"): return false
	if not ((a == "photo" and b == "musicbox") or (b == "photo" and a == "musicbox")): return false
	mark("memory_unlocked")
	add_evidence("memory")
	return true

func objective() -> String:
	if finished: return "这张唱片先放好，剩下的以后再听"
	if has("memory_returned"): return "回到音乐盒旁，把第一张唱片放回封套"
	if has("memory_started") and can_remember(): return "回到音乐盒旁，看看那段回忆里还剩下什么"
	if has("parcel") and not has("puzzle_0"): return "柜台后的木板有道缝，敲敲看"
	if has("puzzle_0") and not has("puzzle_1"): return "录音里有脚步声，去档案角看看旧地板"
	if has("puzzle_1") and not has("puzzle_2"): return "拿圆片去工作台，试试封套上的锁扣"
	if has("aligned") and not has("puzzle_3"): return "照着录音里的动作，试着打开旧抽屉"
	if has("memory_unlocked") and not has("puzzle_4"): return "去档案角后室，让铃声替你留住门"
	if has("puzzle_4") and not has("puzzle_5"): return "乘后室的升降机，把上层的旧机芯带回来"
	if has("puzzle_5") and not has("core_installed"): return "机芯带回来了，把它装进档案角的音乐盒"
	if can_remember(): return "转动音乐盒的发条，听听接下来的旋律"
	if has("drawer_open"): return "把照片和熟悉的旧物放进证据册比较"
	if has("aligned"): return "照着录音里的动作，试着打开旧抽屉"
	if day == 2:
		if has("knock_found"): return "把两张唱片放在一起，让敲击落进停顿"
		return "第二张唱片里除了雨，还藏着什么"
	if has("box_matched"): return "今天的线索整理好了，可以收店了"
	if has("a_repaired"): return "档案角的音乐盒，会不会也有这个停顿"
	if has("needle_box"): return "看看封套和唱针盒，找出合适的读法"
	if has("parcel"): return "先看看柜台上的委托，找找合适的工具"
	return "包裹没有寄件人，先打开看看"

func save_game(path: String = "") -> bool:
	if path.is_empty(): path = save_path
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify({"version":4,"day":day,"flags":flags,"evidence":evidence,"rpm":rpm,"needle":needle,"offset":offset,"environment":environment,"hints_used":hints_used,"muted":muted,"finished":finished,"room":last_room,"observations":observations,"auditions":auditions}))
	return true

func load_game(path: String = "") -> bool:
	if path.is_empty(): path = save_path
	if not FileAccess.file_exists(path): return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary: return false
	var raw_version=data.get("version",0)
	if not (raw_version is int or raw_version is float) or not is_finite(float(raw_version)) or int(raw_version)!=raw_version: return false
	var version=int(raw_version)
	if version not in [1,2,3,4]: return false
	# Reject malformed saves before changing the live session.
	if not data.get("flags") is Dictionary or not data.get("evidence") is Array: return false
	if data.flags.size()>128 or data.evidence.size()>128: return false
	for key in ["day", "rpm", "needle", "offset", "hints_used"]:
		if data.has(key):
			var number=data[key]
			if not (number is int or number is float) or not is_finite(float(number)) or int(number)!=number: return false
	for key in ["environment", "muted", "finished"]:
		if data.has(key) and not data[key] is bool: return false
	for flag in data.flags:
		if not flag is String or flag.length()>64: return false
		if not data["flags"][flag] is bool: return false
	for item in data.evidence:
		if not item is String or item.length()>64: return false
	if not data.get("observations",{}) is Dictionary or not data.get("auditions",{}) is Dictionary: return false
	if data.get("observations",{}).size()>256 or data.get("auditions",{}).size()>256: return false
	for item in data.get("observations",{}).values():
		if not item is Dictionary: return false
		for field in ["title","body","replay"]:
			if not item.get(field,"") is String or item.get(field,"").length()>2000: return false
	for item in data.get("auditions",{}).values():
		if not item is Dictionary: return false
		for field in ["seconds","position"]:
			var number=item.get(field,0)
			if not (number is float or number is int) or not is_finite(float(number)): return false
	if data.has("room") and not data.room is String: return false
	day = clampi(int(data.get("day", 1)), 1, 2)
	flags = data.get("flags", {}).duplicate()
	evidence.clear()
	for item in data.get("evidence", []): evidence.append(str(item))
	rpm = 33 if int(data.get("rpm",45)) == 33 else 45
	needle = clampi(int(data.get("needle",0)),0,1)
	offset = clampi(int(data.get("offset",0)),-2,2)
	environment = bool(data.get("environment",false))
	hints_used = maxi(0,int(data.get("hints_used",0)))
	muted = bool(data.get("muted",false))
	# Completed older chapters remain complete; unfinished saves require installation.
	if version<3 and data.get("finished",false) and has("memory_unlocked") and all_puzzles_complete(): mark("core_installed")
	if not has("memory_unlocked") or not all_puzzles_complete(): flags.erase("core_installed")
	finished = bool(data.get("finished",false)) and can_remember()
	last_room = str(data.get("room","counter"))
	if last_room not in ["counter","workbench","archive"]: last_room="counter"
	observations=data.get("observations",{}).duplicate(true)
	auditions=data.get("auditions",{}).duplicate(true)
	for key in auditions:
		auditions[key]["seconds"]=clampf(float(auditions[key].get("seconds",0)),0,6)
		auditions[key]["position"]=clampf(float(auditions[key].get("position",0)),0,6)
	# Legacy saves gain already-confirmed findings, never extra puzzle progress.
	var story=preload("res://scripts/story.gd")
	for key in evidence:
		if story.EVIDENCE.has(key) and not observations.has(key):
			var clue=story.EVIDENCE[key]
			observe(key,clue[0],clue[2],{"pause":"a_clean","knock":"b_rain","response":"combo_1"}.get(key,""))
	return true
