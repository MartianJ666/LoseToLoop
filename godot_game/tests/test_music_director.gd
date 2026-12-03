extends SceneTree
const Music=preload("res://scripts/music_director.gd")
const Prefs=preload("res://scripts/preferences.gd")
const RainState=preload("res://scripts/rain_state.gd")
class FakeChapter:
	extends RefCounted
	var model=RainState.new()
	var view="room"
	var opening: Control
	var return_view="room"
	var listening=false
	var review_active=false
	var climax_screen: Control
	var overload_screen: Control
class FakeHost:
	extends Node
	var started=false
	var page="title"
	var rain_active=false
	var rain=FakeChapter.new()
	var preferences=Prefs.new()
	var audio: Node
	var music: Node
var failures=0
var checks=0
func check(value: bool, message: String) -> void:
	checks+=1
	if not value: failures+=1; push_error(message)
func _initialize() -> void: call_deferred("run")
func wait(seconds: float) -> void: await create_timer(seconds).timeout
func run() -> void:
	var h=FakeHost.new(); root.add_child(h)
	h.audio=preload("res://scripts/sound.gd").new(); h.add_child(h.audio)
	var m=Music.new(); m.host=h; h.add_child(m)
	await wait(.25)
	check(m.stem_bank.banks.size()==1 and m.stem_bank.banks.has("intro1"),"Title loads only its single intro stem")
	check(m.current.id=="intro1","Title starts intro1")
	for id in Music.IDS:
		check(m.ensure_stream(id),"Every phrase can be loaded on demand")
		check(m.streams[id] is AudioStreamWAV and m.streams[id].loop_mode==AudioStreamWAV.LOOP_DISABLED,"Engine must not loop exported trailing noise")
		check(absf(m.streams[id].get_length()-(68.25 if id in ["theme1","theme3"] else 48.0))<.04,"PCM preserves source duration")
	m.trim_streams()
	check(m.streams.size()==1,"Unused phrases are released after validation")
	check(Music.envelope("theme1",37.9)==1.0,"17th bar stays at full gain")
	check(Music.envelope("theme3",38.25)==1.0,"Fade begins only after authored overlap")
	check(Music.envelope("theme1",45.25)==0.0,"Tail releases after seven seconds")
	check(Music.envelope("intro1",25.0)==0.0,"Eight-bar tail cannot accumulate 30 s noise")
	for id in Music.IDS:
		for region in ["menu","opening","a","b","credits"]:
			for sparse in [true,false]:
				for variation in [true,false]:
					check(Music.next_segment(id,region,sparse,variation) in Music.ALLOWED[id],"No unsupported harmonic edges")
	check(Music.next_segment("theme2","a",false,false)=="theme3","Theme2 resolves even if a return is requested midphrase")
	check(Music.next_segment("theme2","b",true,false)=="intro3","Sparse Bm resolution")
	h.started=true; h.rain_active=true; h.page="rain_room"
	h.rain.view="intro"
	await wait(2.5)
	check(m.current.id=="intro1" and m.menu_exit_at==18.0,"Start preserves all eight intro1 bars")
	m.current.player.seek(17.75); m.current.clock=17.75; m.last_clock=17.75
	await wait(.6)
	check(m.current.id=="intro2" and m.region=="opening","Complete intro1 enters opening intro2")
	m.current.player.seek(17.75); m.current.clock=17.75; m.last_clock=17.75
	await wait(.6)
	check(m.current.id=="intro2","Opening repeats intro2 instead of theme1")
	h.rain.view="room"
	m.current.player.seek(17.75); m.current.clock=17.75; m.last_clock=17.75
	await wait(.6)
	check(m.current.id=="theme1","Actual game enters theme1 at phrase boundary")
	var generation=m.generation
	h.rain.view="photo"; await wait(.1); h.rain.view="room"; await wait(.1)
	check(m.generation==generation,"Inspecting objects does not restart music")
	h.rain.view="box"; await wait(.4)
	check(m.gain==0,"Melody puzzle is free of BGM")
	h.rain.view="room"; await wait(2)
	check(m.gain>0,"Score returns after leaving listening puzzle")
	h.audio.effect("rain_note_0"); await wait(.2)
	check(m.gain==0,"Standalone clue sound ducks BGM")
	m.gain=1.0
	for voice in m.voices: voice.player.volume_db=0.0
	m.request_clue(.9)
	check(m.gain==0 and m.voices.all(func(voice): return voice.player.volume_db<=-80),"Clue request clears BGM before its first audio attack")
	h.audio.fx.stop(); m.cue_hold=0; h.audio.effect("discover"); m.follow_story()
	check(not m.suppressed,"Ordinary discovery feedback does not interrupt music")
	h.rain.model.flags.returned=true; m.follow_story()
	check(m.region=="a","B material remains reserved until narrative placement is approved")
	h.rain.model.flags.filed=true; m.follow_story()
	check(m.region=="b","First archive requests the authored bridge toward B minor")
	h.rain.view="overload"; m.follow_story()
	check(m.region=="b","Mother-box sequence uses the new B-minor progression")
	for stage in ["awakening","surge","threshold","heartbeat","develop","routing","etch"]:
		h.rain.model.overload.stage=stage; m.follow_story()
		check(m.suppressed,"Protect climax sound for "+stage)
	h.rain.model.overload.stage="waiting"; m.follow_story()
	h.audio.fx.stop(); m.cue_hold=0; m.follow_story()
	check(m.region=="b" and not m.suppressed,"Sealed parcel retains B minor before the final return")
	var credits_generation=m.generation
	h.set_meta("credits_active",true); m.follow_story()
	check(m.region=="credits" and not m.suppressed and m.puzzle_muted,"Credits release BGM while keeping puzzle layers muted")
	check(m.generation==credits_generation,"Credits preserve the current phrase instead of restarting it")
	check(Music.next_segment("theme1","credits",false,false)=="theme1","Credits loop the main theme")
	await wait(2)
	check(m.gain>0 and m.current.player.playing,"Credits main score has nonzero audible gain")
	h.set_meta("credits_active",false)
	# Exercise real player scheduling and tails at production boundary positions.
	m.host=null; m.shutdown(); m.region="b"; m.suppressed=false
	m.start_segment("theme1",35.8)
	await wait(.7)
	check(m.current.id=="bridge1" and m.voices.size()==2,"Boundary starts bridge while retaining old 17th bar")
	print("Boundary clock diagnostic: ",m.last_clock," mix quantum: ",AudioServer.get_time_to_next_mix())
	check(m.last_clock<.85,"Frame overshoot is compensated rather than delaying next phrase")
	await wait(9.5)
	check(m.voices.size()==1,"Outgoing tail player is freed")
	m.shutdown(); m.start_segment("theme2",17.8); m.quiet=true
	await wait(.6)
	check(m.current.id=="intro3","Runtime theme2 resolves to sparse Bm")
	m.shutdown(); m.start_segment("theme2",17.8); m.quiet=false
	await wait(.6)
	check(m.current.id=="theme3","Runtime theme2 resolves to melodic Bm")
	m.set_suspended(true); var held=m.age_of(m.current)
	await wait(.3)
	check(absf(m.age_of(m.current)-held)<.01,"Background suspend freezes musical time")
	m.set_suspended(false)
	await wait(.2)
	check(m.age_of(m.current)>held,"Resume continues from held audio position")
	h.preferences.path="user://music-test-preferences.cfg"; h.preferences.music_volume=.23; h.preferences.level_music_volume=.37; h.preferences.level_music_restore_volume=.52; h.preferences.level_sfx_volume=.61; h.preferences.save_settings()
	var restored=Prefs.new(); restored.path=h.preferences.path; restored.load_settings()
	check(is_equal_approx(restored.music_volume,.23),"Independent narrative music setting persists")
	check(is_equal_approx(restored.level_music_volume,.37),"Independent level music setting persists")
	check(is_equal_approx(restored.level_music_restore_volume,.52),"Level music restore point persists")
	check(is_equal_approx(restored.level_sfx_volume,.61),"Independent level effect setting persists")
	var legacy_path="user://legacy-volume-preferences.cfg"
	var legacy_file=ConfigFile.new(); legacy_file.set_value("audio","music_volume",.44); legacy_file.save(legacy_path)
	var legacy=Prefs.new(); legacy.path=legacy_path; legacy.load_settings()
	check(is_equal_approx(legacy.level_music_volume,.44),"Old saves migrate level music from the former music control")
	check(is_equal_approx(legacy.level_sfx_volume,.90),"Old saves receive the new default effect level")
	h.audio.set_mute(true); check(AudioServer.is_bus_mute(0),"Existing global mute covers BGM")
	h.audio.set_mute(false); m.shutdown(); h.queue_free()
	await wait(.3)
	print("MUSIC_TEST: ",checks," checks, ",failures," failures")
	if failures==0: print("MUSIC_TEST_OK")
	quit(1 if failures else 0)
