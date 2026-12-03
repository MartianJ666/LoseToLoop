extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var music=preload("res://scripts/music_director.gd").new(); root.add_child(music)
	var record=AudioEffectRecord.new(); record.format=AudioStreamWAV.FORMAT_16_BITS; AudioServer.add_bus_effect(0,record)
	for seam in [["intro1","intro2","opening"],["intro2","intro2","opening"],["intro2","theme1","a"],["theme1","intro2","a"],["theme1","bridge1","b"]]:
		music.shutdown(); music.region=seam[2]; music.gain=1
		music.start_segment(seam[0],music.duration(seam[0])-2)
		record.set_recording_active(true); await create_timer(8).timeout; record.set_recording_active(false)
		var output=record.get_recording()
		if output==null or output.data.is_empty() or music.current.id!=seam[1]: push_error("Music seam failed "+str(seam)); quit(1); return
		output.save_to_wav("E:/LoseToLoop/playtest/music-revision/seams/"+seam[0]+"-"+seam[1]+".wav")
	music.shutdown(); music.queue_free(); AudioServer.remove_bus_effect(0,0); await create_timer(.3).timeout
	print("REVISION_MUSIC_SEAMS_OK"); quit()
