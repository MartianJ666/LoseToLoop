extends SceneTree

func _initialize() -> void:
	Localization.set_language("en")
	var cases={"门外\n偏移 0 拍":"outside the door\nOffset: 0 beats", "偏移 0 拍":"Offset: 0 beats", "短  ↻":"Short  ↻", "01 雨里的孩子":"01 The Child in the Rain", "○  走廊里的孩子":"○  The Child in the Corridor"}
	for source in cases:
		var rendered=Localization.tr_text(source)
		assert(rendered==cases[source],"Dynamic translation mismatch: "+rendered)
	assert(Localization.missing.is_empty(),"Dynamic translations left Chinese fragments")
	Localization.set_language("zh")
	for source in cases: assert(Localization.tr_text(source)==source,"Chinese source was modified")
	print("LOCALIZATION_FRAGMENTS_OK: numeric rules, numbered labels, multiline fragments and Chinese identity")
	quit()
