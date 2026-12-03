extends SceneTree
var players: Array[AudioStreamPlayer]=[]
var elapsed=0.0
var tick=0
var codec="ogg"
var run_for=36.0
var finishing=false

func _initialize() -> void:
	call_deferred("begin")

func begin() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--codec="): codec=arg.trim_prefix("--codec=")
		if arg.begins_with("--seconds="): run_for=float(arg.trim_prefix("--seconds="))
	for group in ["bgm","puzzles"]:
		var names=["intro1","intro2","intro3","theme1","theme2","theme3","bridge1","bridge2"] if group=="bgm" else ["06","08","09","10","11","13","15"]
		for id in names:
			var path="res://assets/audio/%s/%s.ogg"%[group,id] if codec=="ogg" else "res://assets/audio/pcm/%s/%s.wav"%[group,id]
			var stream=load(path).duplicate()
			var p=AudioStreamPlayer.new(); p.volume_db=-70; root.add_child(p)
			if stream is AudioStreamOggVorbis:
				stream.loop=group=="puzzles"
			elif stream is AudioStreamWAV:
				stream.loop_mode=AudioStreamWAV.LOOP_FORWARD if group=="puzzles" else AudioStreamWAV.LOOP_DISABLED
				stream.loop_begin=0; stream.loop_end=int(stream.get_length()*stream.mix_rate)
			p.stream=stream; p.play(); players.append(p)
	print("AUDIO_DECODER_BEGIN codec=",codec," streams=",players.size())

func _process(delta: float) -> bool:
	if finishing or players.is_empty(): return false
	elapsed+=delta
	if int(elapsed*2)>tick:
		tick=int(elapsed*2)
		for i in range(players.size()):
			var p=players[i]; var duration=p.stream.get_length()
			match tick%4:
				0: p.stop(); p.play(maxf(0,duration-.08))
				1: p.stream_paused=true
				2: p.stream_paused=false; p.play(fposmod(tick*.233+i*.11,duration))
				3: p.play(0)
	if elapsed>=run_for:
		finishing=true
		print("AUDIO_DECODER_OK codec=",codec," seconds=",elapsed," transitions=",tick*players.size())
		call_deferred("finish")
	return false

func finish() -> void:
	for p in players:
		p.stop()
		p.stream=null
		p.queue_free()
	players.clear()
	await process_frame
	await process_frame
	quit()
