class_name Localization
extends RefCounted

const MAP_PATH="res://assets/locales/en.json"
const FORMAT_TOKEN="%[+0-9.\\-]*[dsf]"

static var language: String="en"
static var messages: Dictionary={}
static var dynamic_rules: Array[Dictionary]=[]
static var translation: Translation
static var chinese_translation: Translation
static var missing: Dictionary={}
static var cjk: RegEx
static var decorated: RegEx
static var initialized=false

static func ensure_initialized() -> void:
	if initialized: return
	initialized=true
	cjk=RegEx.new(); cjk.compile("[\\x{3400}-\\x{9fff}]")
	decorated=RegEx.new(); decorated.compile("^([0-9]{1,2}\\s+|[●○]\\s+)(.+)$")
	_load_messages()
	translation=Translation.new()
	translation.locale="en"
	for source in messages:
		translation.add_message(source,messages[source])
	TranslationServer.add_translation(translation)
	# Godot falls back to the English translation table when no zh_CN entry
	# exists. Registering identity translations prevents native Buttons and
	# RichTextLabels from reverting to English while the rest of the screen is
	# already drawing Chinese through this helper.
	chinese_translation=Translation.new()
	chinese_translation.locale="zh_CN"
	for source in messages:
		chinese_translation.add_message(source,source)
	TranslationServer.add_translation(chinese_translation)
	language=_preferred_language()
	_apply_locale()

static func _load_messages() -> void:
	messages={}
	dynamic_rules.clear()
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	if not parsed is Dictionary: return
	for source in parsed:
		var translated=str(parsed[source])
		messages[str(source)]=translated
		if str(source).contains("%"):
			dynamic_rules.append(_build_rule(str(source),translated))

static func _build_rule(source: String, translated: String) -> Dictionary:
	var token=RegEx.new(); token.compile(FORMAT_TOKEN)
	var pattern="^"; var cursor=0; var count=0
	for hit in token.search_all(source):
		pattern+=_escape_regex(source.substr(cursor,hit.get_start()-cursor).replace("%%","%"))
		var specifier=hit.get_string().right(1)
		# Numeric placeholders must not swallow authored Chinese prefixes. A broad
		# '%d 拍' rule used to consume '偏移 0 拍' before the proper offset rule.
		pattern+="([+-]?[0-9]+)" if specifier=="d" else "([+-]?[0-9]+(?:\\.[0-9]+)?)" if specifier=="f" else "(.+?)"
		cursor=hit.get_end(); count+=1
	pattern+=_escape_regex(source.substr(cursor).replace("%%","%"))+"$"
	var regex=RegEx.new(); regex.compile(pattern)
	return {"regex":regex,"translation":translated,"count":count}

static func _escape_regex(value: String) -> String:
	var output=""
	var special="\\^$.|?*+()[]{}"
	for character in value:
		output+=("\\"+character) if character in special else character
	return output

static func _preferred_language() -> String:
	return "en"

static func system_language() -> String:
	return "en"

static func set_language(_value: String) -> void:
	ensure_initialized()
	language="en"
	missing.clear()
	_apply_locale()

static func _apply_locale() -> void:
	TranslationServer.set_locale("en" if language=="en" else "zh_CN")

static func tr_text(value: String) -> String:
	ensure_initialized()
	if language!="en" or value.is_empty(): return value
	var exact=_lookup_exact(value)
	if not exact.is_empty(): return exact
	var dynamic=_lookup_dynamic(value)
	if not dynamic.is_empty(): return dynamic
	var numbered=decorated.search(value)
	if numbered:
		var caption=_lookup_exact(numbered.get_string(2))
		if not caption.is_empty(): return numbered.get_string(1)+caption
	# Several legacy screens wrap Chinese before handing it to a label. Translate
	# individual authored lines so those paths still switch languages cleanly.
	if value.contains("\n"):
		var translated_lines: PackedStringArray=[]
		for line in value.split("\n",true):
			if line.is_empty():
				translated_lines.append("")
				continue
			var translated_line=_lookup_exact(line)
			if translated_line.is_empty():
				translated_line=_lookup_dynamic(line)
			translated_lines.append(translated_line if not translated_line.is_empty() else line)
		var translated_text="\n".join(translated_lines)
		if translated_text!=value and not cjk.search(translated_text): return translated_text
	if cjk.search(value): missing[value]=true
	return value

static func _lookup_exact(value: String) -> String:
	var translated=str(messages.get(value,""))
	if not translated.is_empty() and translated!=value: return translated
	# Some older pages remove a final Chinese full stop or insert display-only
	# line breaks before calling the translator. Recover the authored sentence.
	if cjk.search(value):
		var unwrapped=value.replace("\n","").strip_edges()
		for candidate in [unwrapped,unwrapped+"。",unwrapped.trim_suffix("。")]:
			translated=str(messages.get(candidate,""))
			if not translated.is_empty() and translated!=candidate: return translated
	return ""

static func _lookup_dynamic(value: String) -> String:
	for rule in dynamic_rules:
		var hit=(rule.regex as RegEx).search(value)
		if not hit or hit.get_start()!=0 or hit.get_end()!=value.length(): continue
		var output=str(rule.translation)
		var token=RegEx.new(); token.compile(FORMAT_TOKEN)
		for index in range(hit.get_group_count()):
			var found=token.search(output)
			if not found: break
			var replacement=hit.get_string(index+1)
			var translated_replacement=_lookup_exact(replacement)
			if not translated_replacement.is_empty(): replacement=translated_replacement
			output=output.substr(0,found.get_start())+replacement+output.substr(found.get_end())
		return output.replace("%%","%")
	return ""

static func t(value: String) -> String:
	return tr_text(value)
