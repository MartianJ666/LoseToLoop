extends RefCounted
# These lessons teach verbs, never the authored puzzle solutions.
static func key(c: RefCounted) -> String:
	var m=c.model
	match c.view:
		"room": return "explore" if not m.has("lifted") else ""
		"parcel": return "parcel" if not m.has("parcel") else ""
		"photo": return "photo"
		"box": return "melody" if m.has("parcel") and not m.has("box") else ""
		"cabinet": return "cabinet" if m.has("box") and not m.has("score") else ""
		"shelf": return "books" if m.has("score") and not m.has("shelf") else ""
		"repair":
			if not m.has("second") or m.has("repaired"): return ""
			return "clean" if not m.has("loosened") else "assemble"
		"player":
			if not m.has("parcel"): return ""
			if c.selected_record==1: return "listen"
			return "sync" if m.has("repaired") and not m.has("joined") else ""
		"memory":
			if not m.has("joined") or m.has("memory_exchange"): return ""
			return "door" if m.has("door") else "steps"
		"bell": return "bell" if m.has("returned") and not m.has("tag") else ""
		"file": return "archive" if m.has("tag") and not m.has("filed") else ""
		"ending": return "tag"
	return ""

static func step(title: String, copy: String, event: String, boxes: Array, icon: String="tap", aside: String="") -> Dictionary:
	return {"title":title,"copy":copy,"event":event,"boxes":boxes,"icon":icon,"aside":aside}

static func lessons(id: String, c: RefCounted) -> Array:
	match id:
		"explore": return [step("调查包裹","柜台下方有一个浸湿的包裹，点击拾取", "lift",[Rect2(572,579,195,57)],"tap","点击底部“物件高亮”或“关闭高亮”，可开关物品轮廓")]
		"parcel": return [
			step("拉开绳头","按住右侧露出的绳头向右拖动，松手即可拉出","cord0",[Rect2(565,299,197,104)],"right","短按不会拆开，不便拖动时可使用分步操作"),
			step("解下绳圈","绳头拉开后，按住右侧绳圈向下拉出取下","cord1",[Rect2(553,280,113,191)],"down"),
			step("打开包装","按住顶部的包装纸向上掀开，查看里面的物品","cord2",[Rect2(269,215,686,91)],"up")]
		"photo": return [
			step("调查细节","点击照片中的关键位置（门边、风铃、门槛）查看细节","inspect_photo",[Rect2(190,202,474,343)],"inspect"),
			step("查看背面","点击“翻面”，查看照片背面的文字线索","flip_photo",target_boxes(c,"flip_photo"),"flip")]
		"melody": return [
			step("旋转木盒","左右滑动木盒或点击切换按钮，查看不同侧面","turn",[Rect2(285,216,400,358)],"right","每面发出不同的音，先对照第一张唱片的旋律"),
			step("敲击发音","点击正面的木片敲击发音，记录的音符会排在右侧","tap_note",[Rect2(326,310,249,188)],"tap","这里只记录音符先后顺序，不要求卡节拍"),
			step("撤销修改","点击撤销可删除最后一个音符，敲错可重新输入","undo_note",target_boxes(c,"undo_note"),"undo","敲完完整的7个音符后再按底扣验证")]
		"cabinet": return [step("使用钥匙","点击锁孔，会自动使用刚才获得的钥匙开锁","unlock",[Rect2(569,354,87,117)],"tap")]
		"books": return [
			step("选中书本","点击任意一本书即可选中，可调整位置或翻面","select_book",[Rect2(484,247,554,274)],"tap"),
			step("互换位置","点击另一本书互换位置，也可以直接拖动排序","swap_books",[Rect2(484,247,554,274)],"swap","对照谱纸端点，使书脊线条连成完整通路"),
			step("书本翻面","选中书本后点击翻面，两端的线条高度会颠倒","flip_book",[Rect2(484,247,554,274)]+target_boxes(c,"flip_book"),"flip","位置和朝向均可随意反复调整")]
		"clean":
			var seam=c.model.clean_seams.find(false)
			var d=Vector2.from_angle(-PI/2+maxi(seam,0)*TAU/6)
			var center=Vector2(420,389)+d*104
			return [step("拿取工具","点击右侧的清理工具，准备刮除接缝旧胶","tool",[Rect2(816,413,205,117)],"tap"),
				step("刮除封胶","沿接缝来回划动，刮除缝隙里的残留旧胶","scrape",[Rect2(243,211,355,355)],"scrape","划短了可以接着划，清理过的缝隙不会复原").merged({"arrow_from":center-d*52,"arrow_to":center+d*52})]
		"assemble": return [
			step("选择碎片","点击右侧托盘里的唱片碎片拿起","select_piece",[Rect2(702,162,412,425)],"tap", "放错也可以随时拿回，不会损坏唱片"),
			step("先对外形","点击旋转按钮，让碎片的外形与空位方向一致","rotate_piece",target_boxes(c,"rotate_piece")+[Rect2(702,162,412,393)],"rotate","朝向不合时不会放下，碎片会留在手里"),
			step("再接纹路","点击外形吻合的空位放下，再比较相邻边缘的四条纹路","place_piece",[Rect2(243,211,355,355),Rect2(702,162,412,393)],"swap","颜色不必相同；试转会指出没接上的缝，点那片可拿起重排")]
		"listen": return [step("播放唱片","点击唱臂放下唱针开始播放，再次点击可暂停","listen_first",[Rect2(642,232,109,235)],"tap","完整听完会自动记录旋律，随时可停止或重听")]
		"sync": return [
			step("试听深色侧","点击深色侧，试听第一段录音，注意敲击声的节奏","heard_low",target_boxes(c,"heard_low"),"listen","两段录音里共有的三次敲击，是关键对齐标记"),
			step("试听浅色侧","点击浅色侧，比较两段录音敲击声的间隔与起点","heard_high",target_boxes(c,"heard_high"),"listen"),
			step("调节转速","拖动拨杆或点击加减速，使两侧敲击的节奏间隔一致","speed",target_boxes(c,"speed"),"right","转速会改变敲击间隔，先调间隔，再调起点"),
			step("调整起点","点击切换浅色起点偏移，使两组敲击声完全重合","offset",target_boxes(c,"offset"),"shift","让敲击声完全重合后，点击“合起来试听”即可完成")]
		"steps": return [
			step("试探路面","点击地面不同位置，先试听脚下的声音","preview_step",[Rect2(289,407,628,168)],"listen","上方可随时重听录音，对照声音类型"),
			step("确认前进","声音与录音对应时，再次点击该位置确认前进","walk",[Rect2(289,407,628,168)],"tap","选错会停在当前路口，已走过的路线不会丢失")]
		"door": return [
			step("观察动作","点击门边的人、门缝或风铃，观察细节记录线索","observe",[Rect2(486,165,294,253)],"inspect"),
			step("采取行动","根据对方反应选择行动，尝试配合进门","npc_action",target_boxes(c,"npc_action"),"tap","这不是固定密码，留意对方的动作和防备心理")]
		"bell": return [step("取下布带","点击风铃下方的布带，将其解下调查","untie",[Rect2(486,318,145,190)],"tap")]
		"archive": return [step("归档唱片","点击或拖动唱片放入封套，完成本章归档","archive",[Rect2(340,180,284,229),Rect2(230,341,444,234)],"down","归档前仍可随时返回查看已发现的线索")]
		"tag": return [step("查看背面","点击“翻面”，查看取件签背面的文字","tag_flip",target_boxes(c,"tag_flip"),"flip")]
	return []

static func target_boxes(c: RefCounted, id: String) -> Array:
	# Resolve the actual action, including layout transforms, instead of leaving
	# an obsolete tutorial rectangle behind after the footer has been rearranged.
	var boxes: Array=[]
	for control in c.host.overlay.get_children():
		if control is Control and control.get_meta("tutorial_target","")==id and control.is_visible_in_tree():
			var transform=c.host.root.get_global_transform_with_canvas().affine_inverse()*control.get_global_transform_with_canvas()
			boxes.append(transform*Rect2(Vector2.ZERO,control.size))
	return boxes

static func reconcile(c: RefCounted, id: String) -> void:
	if id.is_empty(): return
	var index=int(c.model.tutorials.get(id,0))
	if index==99: return
	# A migrated save or a replay must never ask for an irreversible past action.
	if id=="parcel": index=maxi(index,c.model.parcel_step)
	if id=="clean":
		if c.cleaning: index=maxi(index,1)
		if c.model.clean_seams.has(true): index=2
	if id=="sync":
		if c.model.has("low"): index=maxi(index,1)
		if c.model.has("low") and c.model.has("high"): index=maxi(index,2)
	if id=="tag" and c.model.has("next_hint"): index=1
	if id=="listen" and c.model.has("melody"): index=1
	c.model.tutorials[id]=index

static func event(c: RefCounted, value: String) -> void:
	if is_instance_valid(c.tutorial) and c.tutorial.review_index>=0: return
	var id=key(c)
	if id.is_empty(): return
	var steps=lessons(id,c)
	var index=int(c.model.tutorials.get(id,0))
	if index>=steps.size() or steps[index].event!=value: return
	c.model.tutorials[id]=index+1
	c.model.save()
	if is_instance_valid(c.tutorial): c.tutorial.call_deferred("refresh")
