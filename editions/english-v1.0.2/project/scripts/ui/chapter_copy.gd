extends RefCounted
const CLOSING="，。！？；：、）》】”’…"
const GLUE_PAIRS=["再次","路径","确认","前进","后退","选择","调整","查看","回到","点击","拖动","旋转","提示","录音","照片","声音","接缝","按钮","当前","完成","继续","重新","保留","播放","解开","连接","回忆"]
static func clean(value: String) -> String:
	return value.replace("·","，").strip_edges().trim_suffix("。")

static func wrap(value: String,font: Font,font_size: int,width: float,preserve: bool=false) -> String:
	if _uses_latin_words(value):
		return _wrap_words(value,font,font_size,width)
	var result=PackedStringArray()
	for paragraph in (value if preserve else clean(value)).split("\n"):
		var paragraph_lines=PackedStringArray()
		var line=""
		# Keep the final character and all closing punctuation together. Handling
		# punctuation one character at a time could strand a closing quote/period.
		var units=PackedStringArray()
		for character in paragraph:
			if character in CLOSING and not units.is_empty(): units[-1]+=character
			else: units.append(character)
		# Keep short semantic pairs together when a line ends between them.
		var merged=PackedStringArray()
		var unit_index=0
		while unit_index<units.size():
			var unit=units[unit_index]
			if unit_index+1<units.size() and (unit+units[unit_index+1]) in GLUE_PAIRS:
				unit+=units[unit_index+1]; unit_index+=1
			merged.append(unit); unit_index+=1
		units=merged
		for unit in units:
			if not line.is_empty() and font.get_string_size(line+unit,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
				paragraph_lines.append(line); line=""
			line+=unit
		if line.length()<=2 and not paragraph_lines.is_empty():
			var previous=paragraph_lines[-1]
			if previous.length()>2 and not previous[-1] in CLOSING:
				line=previous[-1]+line
				paragraph_lines[-1]=previous.substr(0,previous.length()-1)
		paragraph_lines.append(line)
		result.append_array(paragraph_lines)
	return "\n".join(result)

static func _uses_latin_words(value: String) -> bool:
	var latin=RegEx.new()
	latin.compile("[A-Za-z]")
	return value.contains(" ") and latin.search(value)!=null

static func _wrap_words(value: String,font: Font,font_size: int,width: float) -> String:
	var result=PackedStringArray()
	for paragraph in value.split("\n"):
		var line=""
		for raw_word in paragraph.split(" "):
			var word=raw_word
			if word.is_empty(): continue
			var candidate=word if line.is_empty() else line+" "+word
			if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>width:
				result.append(line)
				line=word
			else:
				line=candidate
		result.append(line)
	return "\n".join(result)
