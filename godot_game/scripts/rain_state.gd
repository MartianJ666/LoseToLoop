extends RefCounted
# A separate chapter schema keeps the shipped chapter_demo.json intact.
const PATH="user://rain_chapter_v1.json"
const Geometry=preload("res://scripts/rain_geometry.gd")
const MELODY=[0,1,0,3,4,3,0]
const BOOK_ORDER=[2,0,4,1,3]
const BOOK_PORTS=[[3,2],[1,4],[0,2],[5,4],[3,1]]
const ROUTE=["grass","wood","threshold"]
const NOTE_NAMES=["Do / 1","Re / 2","Mi / 3","Sol / 5","La / 6","高音 Do / 1↑"]
const NOTE_TITLES={"parcel":"湿纸包裹","letter":"纸条正面","photo_back":"照片背面","photo_hand":"照片，扶门的手","photo_ribbon":"照片，风铃布带","photo_threshold":"照片，孩子脚下","melody":"第一张唱片","box":"木盒底抽屉","score":"旧柜里的谱纸","shelf":"书脊连线","second":"中空书里的唱片","repaired":"唱片修复记录","low":"第二张，深色侧","high":"第二张，浅色侧","joined":"第二张，两侧合听","route_heard":"脚步录音","memory_exchange":"门边的回忆","returned":"回到唱片店","tag":"风铃取件签","ledger":"寄存单","filed":"今天的归档"}
const NOTE_VIEWS={"parcel":"parcel","letter":"letter","photo_back":"photo","photo_hand":"photo","photo_ribbon":"photo","photo_threshold":"photo","melody":"player","box":"box","score":"cabinet","shelf":"shelf","second":"repair","repaired":"repair","low":"player","high":"player","joined":"player","route_heard":"memory","memory_exchange":"memory","returned":"bell","tag":"bell","ledger":"ledger","filed":"ending"}
var path: String="user://rain_rebuild_preview.json" if OS.has_feature("rebuild_preview") else PATH
var flags: Dictionary={}
var knock: Array=[]
var books: Array=[0,1,2,3,4]
var pieces: Array=[-1,-1,-1,-1,-1,-1]
var rotations: Array=[2,4,0,2,4,2]
var route_step: int=0
var speed: float=0
var assist: bool=false
var muted: bool=false
var view: String="room"
var prologue_step: int=0
var opening_beat: int=0
var notes: Dictionary={}
var event_log: Array=[]
var hint_level: int=0
var error: String=""
var completed_at_unix: int=0

static func local_completion_time(stamp: int, offset_minutes: int=99999) -> String:
	var offset=int(Time.get_time_zone_from_system().bias) if offset_minutes==99999 else offset_minutes
	return Time.get_datetime_string_from_unix_time(stamp+offset*60).replace("T"," ")
var parcel_step: int=0
var book_flips: Array=[false,false,false,false,false]
var record_offset: int=0
var npc_trust: int=0
var npc_pressure: int=0
var npc_turns: int=0
var npc_last: String="hold"
var npc_history: Array=[]
var clean_seams: Array=[false,false,false,false,false,false]
var tutorials: Dictionary={}
const Climax=preload("res://scripts/climax_state.gd")
var climax=Climax.new()
const Overload=preload("res://scripts/overload_state.gd")
var overload=Overload.new()
const Door=preload("res://scripts/door_state.gd")
var door=Door.new()

func has(id: String) -> bool:
	return flags.get(id,false)==true

func mark(id: String, note: String="") -> void:
	if id=="story_complete" and completed_at_unix==0: completed_at_unix=int(Time.get_unix_time_from_system())
	flags[id]=true
	if not note.is_empty(): notes[id]=note
	save()

func remember_event(source_view: String, description: String, kind: String="action") -> void:
	if description.is_empty(): return
	var saved_text=description.substr(0,500)
	if kind=="hint":
		for entry in event_log:
			if entry.view==source_view and entry.text==saved_text and entry.kind==kind: return
	event_log.append({"view":source_view,"text":saved_text,"kind":kind})
	if event_log.size()>600:
		var oldest_action=-1
		for i in range(event_log.size()):
			if event_log[i].kind=="action": oldest_action=i; break
		if oldest_action>=0: event_log.remove_at(oldest_action)
		elif event_log.size()>1200: event_log.pop_front()
	save()

func open_parcel() -> bool:
	if not has("lifted") or parcel_step!=3: return false
	mark("parcel","纸包里有一张唱片、一只六面木盒和旧照片，纸条夹在下面")
	return true

func manipulate_parcel(step: int) -> bool:
	if not has("lifted") or has("parcel") or step!=parcel_step or step>2: return false
	parcel_step+=1
	if parcel_step==3: return open_parcel()
	save(); return true

func tap(face: int) -> bool:
	if not has("parcel") or face<0 or face>5 or has("box"): return false
	if knock.size()>=7: error="已记满 7 个音符，可按“试开底扣”验证，或撤销后重新输入"; return false
	knock.append(face); save(); return false

func try_box() -> bool:
	if not has("parcel") or has("box"): return false
	if knock.size()!=7: error="旋律共需 7 个音符，当前只输入了 %d 个" % knock.size(); return false
	if not has("melody"): error="请先在唱机完整听完第一张唱片的旋律"; return false
	if knock!=MELODY: error="旋律顺序不正确，请重新听唱片核对"; return false
	mark("box","整句回应后，底抽屉弹开了，里面是一把常用的柜门钥匙")
	return true

func undo_note(clear_all: bool=false) -> void:
	if has("box"): return
	if clear_all: knock.clear()
	elif not knock.is_empty(): knock.pop_back()
	save()

func unlock() -> bool:
	if not has("box"): return false
	mark("score","暗格里有谱纸，墨痕与书脊上的断线相同。")
	return true

func swap_books(a: int,b: int) -> bool:
	if not has("score") or has("shelf") or a<0 or b<0 or a>4 or b>4: return false
	var old=books[a]; books[a]=books[b]; books[b]=old
	check_shelf()
	save(); return has("shelf")

func book_ports(id: int) -> Array:
	var ports=BOOK_PORTS[id].duplicate()
	if book_flips[id]: ports.reverse()
	return ports

func flip_book(slot: int) -> bool:
	if not has("score") or has("shelf") or slot<0 or slot>4: return false
	var id=int(books[slot]); book_flips[id]=not book_flips[id]
	check_shelf(); save(); return has("shelf")

func connected_books() -> int:
	var current=0; var count=0
	for id in books:
		var ports=book_ports(int(id))
		if ports[0]!=current: break
		current=int(ports[1]); count+=1
	return count

func check_shelf() -> bool:
	if connected_books()==5 and book_ports(int(books[4]))[1]==5:
		mark("shelf","五段线从左端接到了右端，拉动背板时卡扣不再挡住它")
	return has("shelf")

func take_second() -> bool:
	if not has("shelf"): return false
	mark("second","薄背板后的中空书里夹着第二张唱片，深浅碎片被旧胶粘在一起。")
	return true

func loosen() -> bool:
	if not has("second"): return false
	if clean_seams.has(false): return false
	mark("loosened"); return true

func clean_seam(index: int) -> bool:
	if not has("second") or has("loosened") or index<0 or index>5: return false
	clean_seams[index]=true
	loosen(); save(); return true

func rotate_piece(id: int) -> void:
	if not has("loosened") or has("repaired") or id<0 or id>5: return
	# A direct rotate action picks a placed piece up before changing its heading.
	if pieces.has(id): pieces[pieces.find(id)]=-1
	rotations[id]=(int(rotations[id])+1)%6; save()

func piece_fits(id: int,slot: int) -> bool:
	return id>=0 and id<6 and slot>=0 and slot<6 and Geometry.piece_slot(id,int(rotations[id]))==slot

func place_piece(id: int,slot: int) -> bool:
	if not has("loosened") or has("repaired") or id<0 or id>5 or slot<0 or slot>5: return false
	if not piece_fits(id,slot): error="这片朝向和空位不合，先旋转碎片，让外形对上再放"; return false
	if pieces[slot]!=-1 and pieces[slot]!=id: error="该位置已有碎片，点击可拿回或互换"; return false
	if pieces.has(id): pieces[pieces.find(id)]=-1
	pieces[slot]=id
	save(); return true

func remove_piece(slot: int) -> int:
	if has("repaired") or slot<0 or slot>5: return -1
	var id=int(pieces[slot]); pieces[slot]=-1; save(); return id

func exchange_piece(id: int,slot: int) -> int:
	# The displaced piece returns to the tray and can be placed next.
	if not has("loosened") or has("repaired") or id<0 or id>5 or slot<0 or slot>5: return -2
	if not piece_fits(id,slot): error="朝向不合，碎片没有放下；先点“旋转碎片”，让外形对上空位"; return -2
	var displaced=int(pieces[slot])
	if displaced==id: return -1
	if pieces.has(id): pieces[pieces.find(id)]=-1
	pieces[slot]=id
	save(); return displaced

func verify_record() -> bool:
	if not has("loosened") or has("repaired"): return false
	if pieces.has(-1): error="唱片尚未拼满，还有空缺未放置"; return false
	if not groove_connected():
		error="接缝处沟槽未对齐，请检查相邻碎片的角度"; return false
	mark("repaired","六片沟槽接成了闭合的一圈，深浅两种材料仍留在原处")
	return true

func groove_connected() -> bool:
	if pieces.has(-1): return false
	for seam in range(6):
		if not record_seam_matches(seam): return false
	return true

func record_seam_matches(seam: int) -> bool:
	var left=posmod(seam-1,6); var right=posmod(seam,6)
	var a=int(pieces[left]); var b=int(pieces[right])
	if not piece_fits(a,left) or not piece_fits(b,right): return false
	var angle=Geometry.seam_angle(seam)
	for groove in range(4):
		var one=Geometry.piece_radius(165,groove,angle,int(rotations[a]))
		var two=Geometry.piece_radius(165,groove,angle,int(rotations[b]))
		if absf(one-two)>.25: return false
	return true

func first_record_gap() -> int:
	if pieces.has(-1): return pieces.find(-1)
	for seam in range(6):
		if not record_seam_matches(seam): return seam
	return -1

func hear(mode: String) -> bool:
	if mode=="first" and has("parcel"):
		mark("melody","唱片里是一句七音旋律，某些音会再次出现，最后还有一段留白")
		return true
	if mode=="route" and has("joined"):
		mark("route_heard","录音里依次是摩擦声、短敲声、带余响的敲声，最后是半声铃响")
		return true
	if not has("repaired"): return false
	if mode in ["low","high"]: mark(mode,"深色侧留下脚步与三下敲击" if mode=="low" else "浅色侧留下门铃与三下敲击，起点不同")
	if mode=="middle" and has("low") and has("high") and aligned(): mark("joined","两侧的三下敲击终于重合，脚步与半声铃响落在了同一段路上")
	return mode in ["low","high","middle"]

func entered_notes() -> Array:
	var entries=[]
	var titles={"door":"回忆，门前","memory_hand":"回忆，扶门的手","memory_gap":"回忆，留出的门缝","memory_step":"回忆，门槛","memory_bell":"回忆，半声风铃","next_hint":"取件签背面，三号柜"}
	for id in notes:
		var target="ending" if id=="next_hint" else "memory" if id=="door" or str(id).begins_with("memory_") else NOTE_VIEWS.get(id,"room")
		if id=="kept_memory": target="climax"; titles[id]="放进封套的记忆"
		if id=="overload_recorded": target="overload"; titles[id]="母盒里的新唱片，过载"
		if id=="door_opened": target="door"; titles[id]="门开了"
		if id=="story_complete": target="room"; titles[id]="离店后的记录"
		entries.append({"id":id,"title":titles.get(id,NOTE_TITLES.get(id,"店内记录，"+str(id))),"text":notes[id],"view":target})
	return entries

func recorded_phrase() -> String:
	var sequence=PackedStringArray()
	for note in knock: sequence.append(NOTE_NAMES[int(note)].split(" / ")[0])
	return " → ".join(sequence) if not sequence.is_empty() else "还没有敲入声音"

func sync_feedback() -> String:
	if not has("low") or not has("high"): return "请先分别完整试听深色侧和浅色侧的录音"
	var interval=(65-roundf(speed/5)*5)*.32
	var offset=(record_offset-2)*16
	if absf(interval)>.8: return "敲击间隔不一致：浅色侧节奏偏慢，间隔偏长，需要加速" if interval>0 else "敲击间隔不一致：浅色侧节奏偏快，间隔偏短，需要减速"
	if offset!=0: return "敲击节奏已一致，但浅色侧提前开始了，需要向后调整起点" if offset<0 else "敲击节奏已一致，但浅色侧开始偏晚，需要向前调整起点"
	return "敲击节奏与起点已都合上，可以合起来听完整段了！"

func aligned() -> bool:
	return roundi(speed/5)==13 and record_offset==2

func recording_pulses(light: bool=false) -> Array:
	var speed_step=clampf(roundf(speed/5)*5,0,100)
	var start=3.0+(record_offset-2)*.12 if light else 3.0
	var interval=.43+(65-speed_step)*.0024 if light else .43
	return [start,start+interval,start+2*interval]

func set_offset(value: int) -> void:
	record_offset=posmod(value,4); save()

func walk(material: String) -> bool:
	if not has("joined") or route_step>=3: return false
	if material!=ROUTE[route_step]: error="脚步声与录音不符，已退回当前路口"; return false
	route_step+=1
	if route_step==3: mark("door","记忆的尽头是一扇打开的门。")
	save(); return true

func inspect_memory(id: String) -> bool:
	if not has("door") or id not in ["hand","gap","step","bell"]: return false
	var observations={"hand":"他扶着门沿，手指还扣着，门的重量没有放下","gap":"门缝留着能让一个孩子通过的位置，雨没有落进来","step":"照片里的孩子需要抬很高的脚，才能跨过这道门槛","bell":"铃舌被浅色布带裹住，录音里只响了半声"}
	mark("memory_"+id,observations[id]); return true

func return_shop() -> bool:
	if not has("door") or not has("memory_exchange"): return false
	mark("returned","有人扶住门，等我迈过很高的门槛。那只风铃就在店里。")
	return true

func untie() -> bool:
	if not has("returned"): return false
	mark("tag","布带里夹着写有小满的旧取件签：下雨就晚一点，东西给你留着。背后还夹着三格胶片。")
	return true

func finish() -> bool:
	if not has("tag") or has("filed"): return false
	if climax.stage!="resolved": error="先把听见的记忆整理好，再把唱片放回封套"; return false
	mark("filed","唱片与一张记忆收进封套："+Climax.MEMORIES[climax.choice])
	return true

func objective() -> String:
	if has("filed"):
		if door.stage=="end": return "故事已结束，可以回看已经找到的线索"
		if overload.stage=="waiting": return "门旁有人回来了，去看看唱片行的门"
		if overload.stage!="arrival": return "新的母盒还在柜台，回到后段继续整理记忆"
		return "唱片已归档，柜台上又来了一个没有署名的包裹"
	if has("tag"):
		if climax.stage=="resolved": return "把唱片和选中的记忆放回封套"
		return "回到柜台，把取件签旁的声音与照片接起来"
	if has("returned"): return "调查门边风铃上系的布带"
	if has("door"): return "门边站着人，观察对方并尝试互动"
	if has("joined"): return "根据脚步录音的声音类型，选择对应路面前进"
	if has("repaired"): return "前往唱机，调整两段录音的转速与起点使其重合"
	if has("second"):
		if not has("loosened"): return "使用工具刮除接缝处的 6 条旧胶"
		return "旋转并拼合碎片，使表面沟槽完整对齐"
	if has("shelf"): return "书脊线条已贯通，拉开书架背板"
	if has("score"): return "对照谱纸的端点，调整书架上书本的顺序与朝向"
	if has("box"): return "使用木盒里的钥匙打开右侧旧柜"
	if has("parcel"): return "对照第一张唱片的旋律，在木盒上敲出相同音符"
	if has("lifted"): return ["拉开包裹右侧露出的短绳头","向下拉下右侧松开的绳圈","向上掀开顶层的包装纸"][mini(parcel_step,2)]
	return "柜台下方有一个浸湿的包裹，点击拿取"

func save() -> bool:
	var data={"version":2,"flags":flags,"knock":knock,"books":books,"pieces":pieces,"rotations":rotations,"route_step":route_step,"speed":speed,"assist":assist,"muted":muted,"view":view,"prologue_step":prologue_step,"opening_beat":opening_beat,"notes":notes,"event_log":event_log,"hint_level":hint_level,"parcel_step":parcel_step,"book_flips":book_flips,"record_offset":record_offset,"npc_trust":npc_trust,"npc_pressure":npc_pressure,"npc_turns":npc_turns,"npc_last":npc_last,"npc_history":npc_history,"clean_seams":clean_seams}
	data["tutorials"]=tutorials
	data["completed_at_unix"]=completed_at_unix
	data["record_layout_version"]=3
	data["climax"]=climax.data()
	data["overload"]=overload.data()
	data["door"]=door.data()
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null: return false
	f.store_string(JSON.stringify(data)); f.close()
	if FileAccess.file_exists(path):
		var previous=JSON.new()
		if previous.parse(FileAccess.get_file_as_string(path))==OK and valid(previous.data):
			if DirAccess.copy_absolute(path,path+".bak")!=OK: return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func load_save() -> bool:
	for candidate in [path,path+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var parser=JSON.new()
		if parser.parse(FileAccess.get_file_as_string(candidate))!=OK: continue
		var d=parser.data
		if not valid(d): continue
		flags=d.flags.duplicate(); knock=d.knock.duplicate(); books=d.books.duplicate(); pieces=d.pieces.duplicate(); rotations=d.rotations.duplicate()
		completed_at_unix=int(d.get("completed_at_unix",0))
		# Older completed saves have no first-completion field; retain the best
		# available timestamp once loaded rather than changing it on every replay.
		if completed_at_unix==0 and (has("story_complete") or d.get("door",{}).get("stage","")=="end"):
			completed_at_unix=int(FileAccess.get_modified_time(candidate))
		for values in [knock,books,pieces,rotations]:
			for i in range(values.size()): values[i]=int(values[i])
		if int(d.get("record_layout_version",1))<3:
			for id in range(6): rotations[id]*=2
		if int(d.get("record_layout_version",1))<2:
			if has("repaired"):
				# Keep completed checkpoints playable, without showing obsolete forced-fit geometry.
				pieces=[0,1,2,3,4,5]; rotations=[0,0,0,0,0,0]
			else:
				for slot in range(6):
					if pieces[slot]>=0 and not piece_fits(int(pieces[slot]),slot): pieces[slot]=-1
		route_step=int(d.route_step); speed=float(d.speed); assist=d.assist; muted=d.muted; view=d.view; prologue_step=int(d.get("prologue_step",0)); notes=d.notes.duplicate(); event_log=d.get("event_log",[]).duplicate(true); hint_level=int(d.hint_level)
		var unique_hints={}
		var migrated=[]
		for entry in event_log:
			var key=entry.view+"\n"+entry.text
			if entry.kind=="hint" and unique_hints.has(key): continue
			if entry.kind=="hint": unique_hints[key]=true
			migrated.append(entry)
		event_log=migrated
		opening_beat=int(d.get("opening_beat",[0,3,4,4][prologue_step]))
		tutorials=d.get("tutorials",{}).duplicate()
		for id in tutorials: tutorials[id]=int(tutorials[id])
		parcel_step=int(d.get("parcel_step",3 if has("parcel") else 0)); book_flips=d.get("book_flips",[true,false,false,true,false] if has("shelf") else [false,false,false,false,false]).duplicate()
		record_offset=int(d.get("record_offset",2 if has("joined") else 0))
		npc_trust=int(d.get("npc_trust",0)); npc_pressure=int(d.get("npc_pressure",0)); npc_turns=int(d.get("npc_turns",0)); npc_last=d.get("npc_last","hold"); npc_history=d.get("npc_history",[]).duplicate()
		clean_seams=d.get("clean_seams",[true,true,true,true,true,true] if has("loosened") else [false,false,false,false,false,false]).duplicate()
		climax=Climax.new()
		if d.has("climax"): climax.restore(d.climax)
		overload=Overload.new()
		if d.has("overload"): overload.restore(d.overload)
		door=Door.new()
		if d.has("door"): door.restore(d.door)
		if has("returned"): flags["memory_exchange"]=true
		# Recover a save made between committing a beat and changing its scene.
		if view=="intro" and prologue_step==3: view="room"
		if view=="file" and has("filed"): view="ending"
		if has("melody"): notes["melody"]="唱片里是一句七音旋律，某些音再次出现，最后还有一段留白"
		return true
	return false

func valid(d: Variant) -> bool:
	if not d is Dictionary: return false
	var completion=d.get("completed_at_unix",0)
	if not (completion is int or completion is float) or not is_finite(float(completion)) or int(completion)!=completion or completion<0 or completion>253402300799: return false
	if d.has("climax") and not Climax.valid(d.climax): return false
	if d.has("overload") and not Overload.valid(d.overload): return false
	if d.has("door") and not Door.valid(d.door): return false
	var opening=d.get("opening_beat",0)
	if not (opening is int or opening is float) or not is_finite(float(opening)) or int(opening)!=opening or opening<0 or opening>4: return false
	var teaching=d.get("tutorials",{})
	if not teaching is Dictionary or teaching.size()>32: return false
	for id in teaching:
		if not id is String or id.length()>32: return false
		var n=teaching[id]
		if not (n is int or n is float) or not is_finite(float(n)) or int(n)!=n or n<0 or n>99: return false
	var schema=d.get("version",0)
	if not (schema is int or schema is float) or not is_finite(float(schema)) or schema!=int(schema): return false
	if int(schema) not in [1,2]: return false
	if not d.get("flags") is Dictionary or not d.get("notes") is Dictionary: return false
	var events=d.get("event_log",[])
	if not events is Array or events.size()>1200: return false
	for entry in events:
		if not entry is Dictionary: return false
		if not entry.get("view") is String or not entry.get("text") is String or not entry.get("kind") is String: return false
		if entry.view.length()>32 or entry.text.length()>500 or entry.kind not in ["action","hint"]: return false
	for v in d.flags.values():
		if not v is bool: return false
	for v in d.notes.values():
		if not v is String: return false
	for k in ["knock","books","pieces","rotations"]:
		if not d.get(k) is Array: return false
		for v in d[k]:
			if not (v is float or v is int) or int(v)!=v: return false
	if d.knock.size()>7 or d.books.size()!=5 or d.pieces.size()!=6 or d.rotations.size()!=6: return false
	var sorted=[]
	for number in d.books: sorted.append(int(number))
	sorted.sort()
	if sorted!=[0,1,2,3,4]: return false
	for v in d.knock:
		if v<0 or v>5: return false
	var layout_version=d.get("record_layout_version",1)
	if not (layout_version is int or layout_version is float) or not is_finite(float(layout_version)) or int(layout_version)!=layout_version or layout_version<1 or layout_version>3: return false
	var placed=[]
	for i in range(6):
		if d.pieces[i]<-1 or d.pieces[i]>5 or d.rotations[i]<0 or d.rotations[i]>(5 if int(layout_version)>=3 else 2): return false
		if d.pieces[i]!=-1:
			if placed.has(int(d.pieces[i])): return false
			placed.append(int(d.pieces[i]))
	for k in ["route_step","speed","hint_level"]:
		if not (d.get(k) is float or d.get(k) is int) or not is_finite(float(d[k])): return false
	if d.route_step<0 or d.route_step>3 or int(d.route_step)!=d.route_step or d.speed<0 or d.speed>100 or d.hint_level<0 or d.hint_level>3: return false
	if not d.get("assist") is bool or not d.get("muted") is bool: return false
	if d.get("view") not in ["intro","room","parcel","box","cabinet","shelf","repair","player","memory","bell","file","ending","photo","letter","ledger","notes","climax","overload","door"]: return false
	var prologue=d.get("prologue_step",0)
	if not (prologue is int or prologue is float) or not is_finite(float(prologue)) or int(prologue)!=prologue or prologue<0 or prologue>3: return false
	if d.get("version")==2:
		for spec in [["parcel_step",0,3],["record_offset",0,3],["npc_trust",0,8],["npc_pressure",0,8],["npc_turns",0,9999]]:
			var value=d.get(spec[0]); if not (value is int or value is float): return false
			if not is_finite(value) or int(value)!=value or value<spec[1] or value>spec[2]: return false
		if not d.get("book_flips") is Array or d.book_flips.size()!=5: return false
		for value in d.book_flips:
			if not value is bool: return false
		var cleaned=d.get("clean_seams",[false,false,false,false,false,false])
		if not cleaned is Array or cleaned.size()!=6: return false
		for value in cleaned:
			if not value is bool: return false
		if d.get("npc_last") not in ["hold","guard","invite","yield"] or not d.get("npc_history") is Array or d.npc_history.size()>20: return false
		for value in d.npc_history:
			if value not in ["wait","back","support","step"]: return false
	return true
