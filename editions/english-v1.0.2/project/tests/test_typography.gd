extends SceneTree
const FACE=preload("res://assets/fonts/HarmonyOS_Sans_SC_Bold.ttf")
var missing: Dictionary={}
var scanned: int=0
func _initialize() -> void:
	assert(FACE.get_font_name().contains("HarmonyOS Sans"))
	assert(not FACE.multichannel_signed_distance_field)
	assert(FACE.antialiasing==TextServer.FONT_ANTIALIASING_GRAY)
	scan("res://scripts")
	assert(missing.is_empty(),"Missing CJK glyphs: "+str(missing.keys()))
	print("TYPOGRAPHY_RULES_OK: HarmonyOS Sans, grayscale raster, ",scanned," source files, no missing CJK glyphs")
	quit()
func scan(path: String) -> void:
	for folder in DirAccess.get_directories_at(path): scan(path+"/"+folder)
	for file in DirAccess.get_files_at(path):
		if not file.ends_with(".gd"): continue
		scanned+=1
		var source=FileAccess.get_file_as_string(path+"/"+file)
		for index in range(source.length()):
			var code=source.unicode_at(index)
			if code>=0x4e00 and code<=0x9fff and not FACE.has_char(code): missing[String.chr(code)]=true
