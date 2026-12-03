extends "res://scripts/sound.gd"
var sample_folder=""

func effect(name: String, gain_db: float=-5.0) -> void:
	if name.begins_with("rain_note_"):
		fx.set_meta("music_clue",true)
		fx.stream=AudioStreamWAV.load_from_file(sample_folder+"/"+name+".wav")
		fx.volume_db=gain_db; fx.play()
	else: super.effect(name,gain_db)

func play_record(name: String, pitch: float=1.0, loop: bool=true, start: float=0.0) -> void:
	if name!="rain_melody": super.play_record(name,pitch,loop,start); return
	record_player.stop(); record_player.stream_paused=false
	record_player.stream=AudioStreamWAV.load_from_file(sample_folder+"/rain_melody.wav")
	record_player.pitch_scale=pitch; record_player.volume_db=-2; record_player.play(start)
